import Foundation
@main struct PolicyTests {
    static func main() {
        let staff = AppMode.staff, desk = AppMode.desk, origin = RoutePolicy.origin
        func expect(_ ok: @autoclosure () -> Bool, _ message: String) { precondition(ok(), message) }
        for route in ["/dashboard", "/login", "/onboarding", "/auth/confirm", "/ai", "/ai?learning=1", "/ai?actions=1", "/voice", "/voice?regional=1", "/voice?phone=1", "/operations", "/operations?communications=1", "/connect", "/memory", "/performance", "/desk/manage", "/desk/manage?devices=1", "/desk/manage?hardware=1"] {
            let u = URL(string: origin + route)!
            expect(RoutePolicy.allows(u, mode: staff), "staff route denied: " + route)
            expect(!RoutePolicy.allows(u, mode: desk), "desk opened staff route: " + route)
        }
        let report = URL(string: origin + "/performance")!
        let blob = URL(string: "blob:" + origin + "/11111111-1111-4111-8111-111111111111")!
        expect(RoutePolicy.permitsReportExport(page: report, blob: blob, mode: staff), "staff CSV denied")
        expect(!RoutePolicy.permitsReportExport(page: report, blob: blob, mode: desk), "desk CSV allowed")
        expect(!RoutePolicy.permitsReportExport(page: URL(string: origin + "/memory")!, blob: blob, mode: staff), "wrong page CSV allowed")
        expect(!RoutePolicy.permitsReportExport(page: report, blob: URL(string: "blob:https://example.com/11111111-1111-4111-8111-111111111111")!, mode: staff), "external blob allowed")
        expect(RoutePolicy.reconnectPath(URL(string: origin + "/ai?actions=1")!) == "/ai?actions=1", "reconnect lost module")
        expect(RoutePolicy.reconnectPath(URL(string: origin + "/auth/confirm?token=fixture")!) == "/dashboard", "replayed auth confirmation")
        expect(RoutePolicy.reconnectPath(URL(string: "https://example.com/memory")!) == "/dashboard", "unsafe reconnect")
        expect(RoutePolicy.url("/desk", mode: desk) != nil, "desk home denied")
        expect(RoutePolicy.url("/desk", mode: staff) == nil, "staff opened public terminal")
        for bad in [origin, origin + "/", origin + "/api/v4/workspace", origin + "/%64esk", "http://selfservice-nine.vercel.app/desk", "https://selfservice-nine.vercel.app.evil.test/desk", "https://selfservice-nine.vercel.app:444/desk", "https://user@selfservice-nine.vercel.app/desk", "file:///desk"] {
            let u = URL(string: bad)!
            expect(!RoutePolicy.allows(u, mode: desk), "unsafe desk URL allowed: " + bad)
            expect(!RoutePolicy.allows(u, mode: staff), "unsafe staff URL allowed: " + bad)
        }
        expect(RoutePolicy.permitsMicrophone(mode: staff, scheme: "https", host: RoutePolicy.host, port: 443, mainFrame: true), "staff mic denied")
        expect(!RoutePolicy.permitsMicrophone(mode: desk, scheme: "https", host: RoutePolicy.host, port: 443, mainFrame: true), "desk mic permitted")
        expect(!RoutePolicy.permitsMicrophone(mode: staff, scheme: "https", host: RoutePolicy.host, port: 443, mainFrame: false), "subframe mic permitted")
        expect(!RoutePolicy.permitsMicrophone(mode: staff, scheme: "https", host: "example.com", port: 443, mainFrame: true), "third-party mic permitted")
        print("iPad route and microphone policy tests passed.")
    }
}
