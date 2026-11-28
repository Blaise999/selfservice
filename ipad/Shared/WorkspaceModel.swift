import SwiftUI
import WebKit
import UIKit

@MainActor
final class WorkspaceModel: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    enum State: Equatable { case idle, loading, ready, failed(String) }
    let mode: AppMode
    let webView: WKWebView
    @Published private(set) var state: State = .idle
    @Published private(set) var currentURL: URL?
    private var timeout: Task<Void, Never>?
    private var urlObserver: NSKeyValueObservation?
    private var lastSafeURL: URL?
    private var active = true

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
