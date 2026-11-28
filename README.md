# Self Service OS — V10.10 app-first preview

Windows, macOS, iPhone, iPad and Android use the same authenticated cloud workspace. V10.10 brings the full V10 module navigation into every staff client. The desktop and mobile apps are native shells rendering shared hosted business screens; no duplicate customer data or AI provider credentials are bundled. Native device pairing and separate reception apps remain restricted.

See [native parity and release gates](docs/native-parity.md).

## Previous preview notes


Native Windows shell for the existing HTTPS workspace. The local five-second splash leads to authentication or workspace, never the marketing page. macOS has a dedicated application menu, Edit commands, menu-bar controls and native build jobs for Apple Silicon and Intel.

## Windows controls
- Workspace menu: dashboard, Employee Studio, Operations, Voice, Reception management.
- Application menu: opt-in launch at Windows sign-in, reconnect dashboard (Ctrl+Shift+R), hide to tray, exit.
- Tray menu restores or navigates to the workspace. Closing the app normally exits; hiding is explicit.
- Open separate reception terminal launches the same installed executable with --reception, a distinct WebView2 data directory and a restricted navigation allowlist. It starts full-screen with its own pairing flow. Alt+F4 closes it. It is not an OS-enforced kiosk or security boundary against a local Windows administrator; use a dedicated restricted Windows user for unattended deployments. A Windows device still needs a manager-generated pairing code.

## Development
Install Node.js 22, stable Rust, and platform prerequisites from https://v2.tauri.app/start/prerequisites/. On Windows install MSVC C++ Build Tools and WebView2.

```sh
npm install
npm test
npm run dev
npm run build
```

The cloud workspace retains HttpOnly session cookies; no provider secrets are bundled. Native commands are not exposed to remote pages. Recovery currently consists of explicit reconnect, not offline synchronization. OS notification delivery, push routing, single-instance enforcement, microphone testing, automatic signed updates, signing and actual profile-isolation testing remain pending. No automatic startup is enabled by default. Disable launch at sign-in before uninstalling a preview if it was enabled. Unsigned development builds are not for general customer distribution.

The repository is public; no backend credentials or customer data should be committed. GitHub Actions builds unsigned NSIS/MSI and Apple Silicon and Intel macOS DMG artifacts. Check build results before distributing.

## macOS development preview
The native GitHub-hosted macOS runners build separate arm64 and x86_64 installers and validate the app bundle and ad-hoc signature. Minimum macOS target: 12.0 (compatibility is not yet device-tested). Microphone permission description is included; actual capture requires testing. Mac reception mode is intentionally unavailable until separate WebKit data-store isolation is implemented. Builds use ad-hoc signing for development, not Developer ID or notarization. Do not disable Gatekeeper to distribute a development build. Before release obtain a Developer ID Application certificate and notarize; test both architectures on actual Macs, including startup, login, editing, microphone and menu-bar behavior.

## V9.4 iPadOS
See [ipad/README.md](ipad/README.md) for the staff and reception targets, cloud Xcode builds and signing limitations. Desktop source remains at V9.3.

## V9.5 Android
See [android/README.md](android/README.md) for the native staff and reception APKs, preview build and security model. Desktop and iPad projects are unchanged.
