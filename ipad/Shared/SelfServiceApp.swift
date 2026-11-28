import SwiftUI
import UIKit
import WebKit

private let purple = Color(red: 98/255, green: 0, blue: 238/255)
private let clientVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.13.10"
private let ink = Color(red: 23/255, green: 19/255, blue: 29/255)

@main
struct SelfServicePadApp: App {
    var body: some Scene {
        WindowGroup {
            RootView(mode: .current)
                .preferredColorScheme(.light)
        }
    }
}
struct BrandMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11).fill(ink).frame(width: 43, height: 50)
                .rotationEffect(.degrees(-12)).offset(x: -10, y: 9)
            RoundedRectangle(cornerRadius: 11).fill(purple).frame(width: 44, height: 50)
                .rotationEffect(.degrees(9)).offset(x: 9, y: -5)
            Image(systemName: "ellipsis.bubble.fill").font(.system(size: 32, weight: .medium))
                .foregroundStyle(.white).offset(x: 9, y: -5)
        }.frame(width: 78, height: 78).accessibilityHidden(true)
    }
}
struct Brand: View {
    var body: some View {
        HStack(spacing: 4) {
            BrandMark()
            (Text("selfservice").foregroundColor(ink) + Text(".").foregroundColor(purple))
                .font(.system(size: 46, weight: .bold)).tracking(-3)
                .minimumScaleFactor(0.55).lineLimit(1)
        }.accessibilityLabel("Self Service")
    }
}
struct SplashView: View {
    let mode: AppMode
    let phase: Int
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.white.ignoresSafeArea()
                VStack(spacing: 12) {
                    Brand().opacity(phase >= 1 ? 1 : 0)
                    Text("The autonomous front office.").font(.system(size: 19))
                        .foregroundStyle(Color(red: 0.32, green: 0.29, blue: 0.38))
                        .opacity(phase >= 2 ? 1 : 0)
                }.padding(22)
                VStack {
                    Spacer()
                    VStack(spacing: 12) {
                        ProgressView().tint(purple)
                        Text(mode == .desk ? "Connecting reception terminal…" : "Opening your workspace…")
                            .font(.footnote).foregroundStyle(.secondary)
                    }.opacity(phase >= 3 ? 1 : 0)
                    Spacer().frame(height: max(22, geo.size.height * 0.1))
                    Text((mode == .desk ? "SELF SERVICE DESK" : "SELF SERVICE OS") + "   ·   " + clientVersion)
                        .font(.system(size: 11, weight: .medium)).tracking(1.6).foregroundStyle(.secondary)
                }.padding(.bottom, 24)
            }
        }.accessibilityIdentifier("startupSplash")
    }
}
struct WorkspaceWeb: UIViewRepresentable {
    @ObservedObject var model: WorkspaceModel
    func makeUIView(context: Context) -> WKWebView { model.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
struct RootView: View {
    let mode: AppMode
    @StateObject private var model: WorkspaceModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = 0
    @State private var started = false
    @State private var hideSplash = false
    @State private var didBackground = false
    @State private var pendingPath: String?

    init(mode: AppMode) {
        self.mode = mode
        _model = StateObject(wrappedValue: WorkspaceModel(mode: mode))
    }
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            if started {
                VStack(spacing: 0) {
                    if mode == .staff { staffToolbar; Divider() }
                    ZStack {
                        WorkspaceWeb(model: model)
                        if case .failed(let reason) = model.state {
                            failure(reason)
                        } else if model.state == .loading {
                            VStack { ProgressView().tint(purple).padding(12).background(.regularMaterial, in: Capsule()); Spacer() }
                                .padding(.top, 8).allowsHitTesting(false)
                        }
                    }
                }
            } else {
                SplashView(mode: mode, phase: stage).opacity(hideSplash ? 0 : 1)
            }
            if scenePhase != .active && started {
                // Protect app switcher previews; do not show a visitor form or staff dashboard.
                Color.white.ignoresSafeArea().overlay(Brand()).accessibilityHidden(true)
            }
        }
        .task {
            guard !started else { return }
            await startup()
        }
        .onAppear { applyActive(scenePhase) }
        .onChange(of: scenePhase) { phase in applyActive(phase) }
        .onDisappear { if mode == .desk { UIApplication.shared.isIdleTimerDisabled = false } }
        .confirmationDialog("Open another workspace page?", isPresented: Binding(get: { pendingPath != nil }, set: { if !$0 { pendingPath = nil } }), titleVisibility: .visible) {
            Button("Open page") { if let path = pendingPath { model.open(path) }; pendingPath = nil }
            Button("Cancel", role: .cancel) { pendingPath = nil }
        } message: { Text("Unsaved changes on the current page may be lost.") }
    }
    private func startup() async {
        do {
            try await Task.sleep(nanoseconds: 80_000_000)
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.65)) { stage = 1 }
            try await Task.sleep(nanoseconds: 120_000_000)
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.65)) { stage = 2 }
            try await Task.sleep(nanoseconds: 150_000_000)
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) { stage = 3 }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { hideSplash = true }
            if !reduceMotion { try await Task.sleep(nanoseconds: 150_000_000) }
            guard !Task.isCancelled else { return }
            started = true
            model.openHome()
        } catch { return }
    }
    private func applyActive(_ phase: ScenePhase) {
        model.setActive(phase == .active)
        if mode == .desk {
            UIApplication.shared.isIdleTimerDisabled = phase == .active
            if phase == .background { didBackground = true }
            if phase == .active && didBackground {
                didBackground = false
                // Clear the visible visitor form after backgrounding, without replaying submissions.
                if started { model.openHome() }
            }
        }
    }
    private var staffToolbar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 2) {
                BrandMark().scaleEffect(0.5).frame(width: 42, height: 42)
                if horizontalSizeClass != .compact { Text("selfservice.").font(.system(size: 20, weight: .bold)).tracking(-0.9).foregroundStyle(ink) } else { Text("selfservice.").font(.system(size: 17, weight: .bold)).tracking(-0.8).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.7) }
            }.accessibilityIdentifier("staffToolbar")
            Spacer()
            Menu {
                Button("Home", systemImage: "house") { pendingPath = "/dashboard" }
                Button("Talk to Ada", systemImage: "sparkles") { pendingPath = "/dashboard?view=ada" }
                Button("Activity", systemImage: "clock") { pendingPath = "/dashboard?view=activity" }
                Button("Discover", systemImage: "square.grid.2x2") { pendingPath = "/dashboard?view=discover" }
                Button("Settings", systemImage: "gearshape") { pendingPath = "/dashboard?view=settings" }
                Section("Digital Workforce") {
                    Button("AI Employee Studio", systemImage: "person.2") { pendingPath = "/ai" }
                    Button("Company Knowledge", systemImage: "book") { pendingPath = "/ai?learning=1" }
                    Button("Employee Actions", systemImage: "checkmark.circle") { pendingPath = "/ai?actions=1" }
                    Button("Voice Practice", systemImage: "waveform") { pendingPath = "/voice" }
                    Button("Voice & Personality", systemImage: "waveform.path") { pendingPath = "/voice?regional=1" }
                    Button("Telephone Centre", systemImage: "phone") { pendingPath = "/voice?phone=1" }
                }
                Section("Business Operations") {
                    Button("Operations", systemImage: "tray") { pendingPath = "/operations" }
                    Button("Unified Communications", systemImage: "bubble.left.and.bubble.right") { pendingPath = "/operations?communications=1" }
                    Button("Business Integrations", systemImage: "link") { pendingPath = "/connect" }
                    Button("Customer Memory", systemImage: "person.crop.circle") { pendingPath = "/memory" }
                    Button("Performance & Analytics", systemImage: "chart.bar") { pendingPath = "/performance" }
                }
                Section("Reception & Devices") {
                    Button("Reception Management", systemImage: "person.crop.rectangle") { pendingPath = "/desk/manage" }
                    Button("Device Centre", systemImage: "ipad.and.iphone") { pendingPath = "/desk/manage?devices=1" }
                    Button("Badges & Scan Codes", systemImage: "qrcode") { pendingPath = "/desk/manage?hardware=1" }
                }
                Button("Sign in", systemImage: "person.circle") { pendingPath = "/login" }
            } label: {
                if horizontalSizeClass == .compact { Image(systemName: "square.grid.2x2").font(.system(size: 20, weight: .semibold)).frame(width: 44, height: 44).accessibilityLabel("Workspace navigation") } else { Label("Workspace", systemImage: "square.grid.2x2").font(.subheadline.weight(.semibold)).padding(9) }
            }.accessibilityIdentifier("workspaceMenu")
            Button { pendingPath = RoutePolicy.reconnectPath(model.currentURL) } label: {
                Image(systemName: "arrow.clockwise").font(.system(size: 20, weight: .medium)).frame(width: 44, height: 44)
            }.accessibilityLabel("Reconnect workspace")
        }.padding(.horizontal, 14).padding(.vertical, 6).foregroundStyle(purple).background(.white)
    }
    private func failure(_ reason: String) -> some View {
        ZStack {
            Color.white.ignoresSafeArea()
            VStack(spacing: 16) {
                BrandMark()
                Text("Connection interrupted").font(.title2.weight(.semibold)).foregroundStyle(ink)
                Text(reason).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Button("Reconnect") { model.reconnect() }.buttonStyle(.borderedProminent).tint(purple)
                    .controlSize(.large).accessibilityIdentifier("reconnectButton")
            }.padding(30).frame(maxWidth: 420)
        }
    }
}
