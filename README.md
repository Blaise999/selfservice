# Self Service OS — V9.2 Windows preview

Native Windows shell for the existing HTTPS workspace. The local five-second splash leads to authentication or workspace, never the marketing page. macOS compilation remains a separate milestone.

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

The repository is public; no backend credentials or customer data should be committed. GitHub Actions builds unsigned NSIS/MSI and manual macOS DMG artifacts. Check build results before distributing.
