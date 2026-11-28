import Foundation

enum AppMode: String {
    case staff, desk
    static var current: AppMode {
        #if DESK_APP
        return .desk
        #else
        return .staff
        #endif
    }
    var home: String { self == .desk ? "/desk" : "/dashboard" }
    var product: String { self == .desk ? "Self Service Desk" : "Self Service" }
    var permitsMicrophone: Bool { self == .staff }
}

enum RoutePolicy {
    static let host = "selfservice-nine.vercel.app"
    static let origin = "https://" + host
    static let staffPaths: Set<String> = [
        "/dashboard", "/login", "/onboarding", "/auth/confirm", "/admin",
        "/ai", "/voice", "/desk/manage", "/operations", "/connect", "/memory", "/performance"
    ]
    static func allows(_ url: URL, mode: AppMode) -> Bool {
        guard let c = URLComponents(url: url, resolvingAgainstBaseURL: false),
              c.scheme == "https", c.host == host, (c.port == nil || c.port == 443),
              c.user == nil, c.password == nil else { return false }
        // Exact, unencoded route paths only. Avoid alternate encoded path interpretations.
        guard c.percentEncodedPath == c.path else { return false }
        return mode == .desk ? c.path == "/desk" : staffPaths.contains(c.path)
    }
    static func url(_ path: String, mode: AppMode) -> URL? {
        guard path.hasPrefix("/"), let u = URL(string: origin + path), allows(u, mode: mode) else { return nil }
        return u
    }
    static func permitsReportExport(page: URL?, blob: URL, mode: AppMode) -> Bool {
        guard mode == .staff, let page, allows(page, mode: .staff),
              page.path == "/performance",
              blob.scheme == "blob",
              let c = URLComponents(string: String(blob.absoluteString.dropFirst(5))),
              c.scheme == "https", c.host == host, (c.port == nil || c.port == 443),
              c.user == nil, c.password == nil, c.query == nil, c.fragment == nil,
              c.path.hasPrefix("/"), c.percentEncodedPath == c.path,
              UUID(uuidString: String(c.path.dropFirst())) != nil else { return false }
        return true
    }
    static func reconnectPath(_ url: URL?) -> String {
        guard let url, allows(url, mode: .staff), url.path != "/auth/confirm",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return "/dashboard" }
        return components.percentEncodedPath + (components.percentEncodedQuery.map { "?" + $0 } ?? "")
    }
    static func permitsMicrophone(mode: AppMode, scheme: String, host: String, port: Int, mainFrame: Bool) -> Bool {
        mode.permitsMicrophone && scheme == "https" && host == self.host &&
        (port == 0 || port == 443) && mainFrame
    }
}
