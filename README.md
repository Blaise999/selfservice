# Self Service OS — V9.1

Native desktop foundation. Launches a bundled splash screen, then opens the authenticated Self Service workspace at the existing production origin. No marketing landing page in the startup flow.

## Development
Install Node.js 22, stable Rust, and platform prerequisites from https://v2.tauri.app/start/prerequisites/.
On Windows install MSVC C++ Build Tools and WebView2. On macOS install Xcode command-line tools.

```sh
npm install
npm test
npm run dev
npm run build
```

The native shell is a deliberately thin online client: the existing React/Next.js workspace and its HTTP-only session cookies remain on the HTTPS backend. No Supabase service keys, AI keys, or provider secrets belong in the app. Native IPC is not granted to remote pages; top-level navigation is restricted to the bundled splash and approved application routes. Restart the app to retry a failed connection. The public marketing site remains unchanged. The initial native shell has a reconstructed local brand mark; the hosted workspace uses the existing brand assets.

V9.1 is a source milestone. Windows installer/SmartScreen, macOS signing/notarization, native credential storage, tablet/device profile isolation, offline, and physical hardware testing are later milestones. Never use a staff-authenticated app as an unattended kiosk. Existing provider and account limitations from V8 remain. Do not distribute unsigned test builds to customers.

## CI
The desktop build workflow, if enabled in GitHub Actions, validates the shell and produces unsigned Windows NSIS/MSI and macOS DMG artifacts. Build results must be checked before claiming installers are available. The repository is currently public: never put proprietary backend credentials or production data here.
