# Self Service V13.10 — application parity
Version: 0.13.10. Priority: Windows, macOS, iPhone, then iPad and Android. All staff clients target the same existing HTTPS workspace. The website is a secondary entry point. The shared shell architecture keeps authoritative business data, AI routing, permissions, booking logic and integration credentials on the backend. The client is not a standalone offline AI runtime.

## Module navigation contract
- AI Employee Studio: /ai
- Company Knowledge: /ai?learning=1
- Employee Actions: /ai?actions=1
- Voice Practice: /voice
- Voice & Personality: /voice?regional=1
- Telephone Centre: /voice?phone=1
- Operations: /operations
- Unified Communications: /operations?communications=1
- Business Integrations: /connect
- Customer Memory: /memory
- Performance & Analytics: /performance
- Reception Management: /desk/manage
- Device Centre: /desk/manage?devices=1
- Badges & Scan Codes: /desk/manage?hardware=1
These are entry points into existing V10 modules, not a claim that external provider features are activated. Permissions, consent and quotas are enforced on the server. Reception-only clients do not receive staff shortcuts, permissions or API credentials; the Windows terminal has a separate data directory, and mobile terminals retain separate app identifiers/sandboxes. Mac reception terminal remains unavailable. No unrestricted remote navigation, native credential bridge, public API pages or third-party popup is added.

## Build and verification
The commit triggers Windows NSIS/MSI, Intel/Apple Silicon macOS DMG, iPhone simulator/unsigned device, iPad staff/reception simulator/unsigned device and Android staff/reception debug APK workflows. Parity checks compare the module manifest with native menus and policies and check production route reachability. A successful build is not proof of signed distribution or authenticated feature parity. Verify every module while signed in on actual devices, including session expiry, sign-out, workspace switching, query-preserving reconnect, error handling, booking approvals, file imports, microphone permission, audio playback, CSV export, keyboard/accessibility, and narrow screen layouts. Verify no customer data crosses workspaces, no staff pages can open in reception mode, and no duplicate actions after reconnect.

## Release gates
- V13.10 adds staff navigation and version alignment; it does not implement OS push notifications, reliable offline synchronization, signed automatic updates, native file picker/download handling on every OS, or device-level authenticated end-to-end testing.
- Existing browser-backed file input/audio behavior must be checked on Windows, macOS and iOS. Android now has a single-document Storage Access Framework chooser limited to Company Knowledge and supported files up to 2 MB; actual WebView upload and Android export still need device testing. iOS/iPadOS implement a same-origin report CSV download/share path restricted to /performance; actual blob handling and share-sheet behavior need device testing. Desktop builds package a validated ad-hoc signed app ZIP and use noninteractive hdiutil for DMG creation instead of the earlier GUI-dependent bundle script.
- Telephone, WhatsApp, SMS, email, regional voices and external business integrations remain subject to earlier account, authorization and activation gates. A shortcut does not turn them on.
- Do not install unsigned previews by bypassing OS security. iPhone/iPad device bundles need Apple Developer signing and provisioning or TestFlight. Mac requires Developer ID signing and notarization. Windows needs code signing for commercial distribution. Android debug APKs are not production releases. Do not publish builds until workflow and physical-device tests pass.
- Native push requires APNs and desktop notification setup, scoped token registration, privacy-safe notifications, revocation and delivery verification. Add an authenticated event feed rather than copying confidential customer records into notifications.
- Next release work: complete device verification of file selection/export, Android report export, notification delivery, signed updates, session and offline resilience, and real-device acceptance before billing/commercial launch.

## V13.10 rollout
Native version 0.13.10 adds direct Ada, Activity, Discover and Settings shortcuts, shorter launch delays and the existing production origin. Existing staff/reception restrictions remain unchanged. Build artifacts are development/unsigned unless verified otherwise.
