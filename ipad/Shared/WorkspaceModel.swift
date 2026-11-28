import SwiftUI
import WebKit
import UIKit

@MainActor
final class WorkspaceModel: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    enum State: Equatable { case idle, loading, ready, failed(String) }
    let mode: AppMode
    let webView: WKWebView
    @Published private(set) var state: State = .idle
    @Published private(set) var currentURL: URL?
    private var timeout: Task<Void, Never>?
    private var urlObserver: NSKeyValueObservation?
    private var lastSafeURL: URL?
    private var active = true
    private var reportDownloads: [ObjectIdentifier: URL] = [:]

    init(mode: AppMode) {
        self.mode = mode
        let config = WKWebViewConfiguration()
        // The default store is persistent inside this app's own iOS sandbox.
        // The two targets have different bundle identifiers and no shared app group.
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = .all
        // No injected scripts, message handlers, native credential bridge or custom URL scheme.
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = mode == .staff
        webView.allowsLinkPreview = false
        webView.scrollView.keyboardDismissMode = .interactive
        webView.backgroundColor = .white
        webView.isOpaque = true
        urlObserver = webView.observe(\.url, options: [.new]) { [weak self] view, _ in
            let observed = view.url
            Task { @MainActor [weak self] in
                guard let self, let u = observed, self.webView.url == u else { return }
                // Observe same-document navigation as well as full page navigation.
                // Backend authentication and device scoping remain the real access controls.
                if RoutePolicy.allows(u, mode: self.mode) {
                    self.currentURL = u
                    self.lastSafeURL = u
                } else if u.scheme != "about" {
                    self.fail("This page is not available in this app.")
                    self.webView.stopLoading()
                }
            }
        }
    }

    func open(_ path: String) {
        guard let url = RoutePolicy.url(path, mode: mode) else {
            fail("This page is not available in this app.")
            return
        }
        load(url)
    }
    func openHome() { open(mode.home) }
    func reconnect() {
        // Always issue a fresh GET; never automatically replay a form submission.
        if let u = lastSafeURL, RoutePolicy.allows(u, mode: mode), u.path != "/auth/confirm" { load(u) }
        else { openHome() }
    }
    private func load(_ url: URL) {
        timeout?.cancel()
        webView.stopLoading()
        state = .loading
        lastSafeURL = url
        webView.load(URLRequest(url: url, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 30))
        armTimeout()
    }
    private func armTimeout() {
        timeout?.cancel()
        timeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 30_000_000_000) } catch { return }
            guard let self, self.state == .loading else { return }
            self.webView.stopLoading()
            self.fail("The workspace did not respond. Check your internet connection and try again.")
        }
    }
    private func fail(_ message: String) {
        timeout?.cancel()
        state = .failed(message)
    }
    func setActive(_ value: Bool) { active = value }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.shouldPerformDownload {
            let allowed = active && navigationAction.sourceFrame.isMainFrame &&
                navigationAction.request.url.map { RoutePolicy.permitsReportExport(page: webView.url, blob: $0, mode: mode) } == true
            decisionHandler(allowed ? .download : .cancel)
            return
        }
        guard let url = navigationAction.request.url,
              navigationAction.targetFrame?.isMainFrame == true,
              RoutePolicy.allows(url, mode: mode) else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard navigationResponse.isForMainFrame,
              let url = navigationResponse.response.url, RoutePolicy.allows(url, mode: mode),
              navigationResponse.canShowMIMEType else {
            decisionHandler(.cancel)
            fail("This page cannot be opened in Self Service.")
            return
        }
        if let http = navigationResponse.response as? HTTPURLResponse, http.statusCode >= 400 {
            decisionHandler(.cancel)
            fail("The workspace is temporarily unavailable. Please reconnect.")
            return
        }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        guard active, mode == .staff, webView.url?.path == "/performance",
              suggestedFilename.lowercased().hasSuffix(".csv"),
              reportDownloads.isEmpty else { completionHandler(nil); return }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            let destination = folder.appendingPathComponent("SelfService-performance.csv")
            reportDownloads[ObjectIdentifier(download)] = destination
            completionHandler(destination)
        } catch { completionHandler(nil) }
    }
    func downloadDidFinish(_ download: WKDownload) {
        guard let file = reportDownloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        let folder = file.deletingLastPathComponent()
        guard active, mode == .staff, webView.url?.path == "/performance",
              let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
              let size = attributes[.size] as? NSNumber, size.intValue <= 1_048_576,
              let root = webView.window?.rootViewController else {
            try? FileManager.default.removeItem(at: folder)
            return
        }
        var presenter = root
        while let next = presenter.presentedViewController { presenter = next }
        guard presenter.view.window != nil, !(presenter is UIAlertController) else {
            try? FileManager.default.removeItem(at: folder)
            return
        }
        let share = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        share.popoverPresentationController?.sourceView = webView
        share.popoverPresentationController?.sourceRect = CGRect(x: webView.bounds.midX, y: webView.bounds.midY, width: 1, height: 1)
        share.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: folder) }
        presenter.present(share, animated: true)
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        if let file = reportDownloads.removeValue(forKey: ObjectIdentifier(download)) {
            try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
        }
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        state = .loading
        armTimeout()
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let u = webView.url, RoutePolicy.allows(u, mode: mode) else {
            fail("This page is not available in this app."); return
        }
        timeout?.cancel()
        state = .ready
        currentURL = u
        lastSafeURL = u
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { navigationFailed(error) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { navigationFailed(error) }
    private func navigationFailed(_ error: Error) {
        let e = error as NSError
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
        fail("Unable to connect. Check your internet connection and reconnect.")
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        fail("The workspace was interrupted. Reconnect to continue.")
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        let permitted = active && type == .microphone &&
            RoutePolicy.permitsMicrophone(mode: mode, scheme: origin.protocol, host: origin.host, port: origin.port, mainFrame: frame.isMainFrame)
        decisionHandler(permitted ? .prompt : .deny)
    }
    private func trustedDialog(_ frame: WKFrameInfo) -> UIViewController? {
        guard active, frame.isMainFrame, let u = frame.request.url,
              RoutePolicy.allows(u, mode: mode), let root = webView.window?.rootViewController else { return nil }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        guard !(top is UIAlertController), top.view.window != nil else { return nil }
        return top
    }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        guard let presenter = trustedDialog(frame) else { completionHandler(); return }
        let alert = UIAlertController(title: mode.product, message: String(message.prefix(500)), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        presenter.present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        guard let presenter = trustedDialog(frame) else { completionHandler(false); return }
        let alert = UIAlertController(title: mode.product, message: String(message.prefix(500)), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "Continue", style: .default) { _ in completionHandler(true) })
        presenter.present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        // No web-initiated native text/credential prompt.
        completionHandler(nil)
    }
}
