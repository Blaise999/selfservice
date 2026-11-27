import Foundation
@main struct PolicyTests {
    static func main() {
        let staff = AppMode.staff, desk = AppMode.desk, origin = RoutePolicy.origin
        func expect(_ ok: @autoclosure () -> Bool, _ message: String) { precondition(ok(), message) }
        for route in ["/dashboard", "/login", "/onboarding", "/auth/confirm", "/ai?studio=1", "/voice", "/operations", "/desk/manage"] {
            let u = URL(string: origin + route)!
            expect(RoutePolicy.allows(u, mode: staff), "staff route denied: " + route)
            expect(!RoutePolicy.allows(u, mode: desk), "desk opened staff route: " + route)
        }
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
