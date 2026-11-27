# Self Service Android — V9.5
Two native Java Android application flavors with Android WebView and independent package identities / app sandboxes. This deliberately replaces the originally planned Capacitor wrapper with a minimal native shell, mirroring the iPad separation. Both connect to the existing HTTPS cloud workspace and retain the five-second branded splash. No native JS bridge, shared credentials, arbitrary external navigation, HTTP, file access, downloads, or camera access.

| Flavor | Application ID | Initial page |
| --- | --- | --- |
| staff | com.selfservice.os.android | /dashboard |
| desk | com.selfservice.desk.android | /desk |

Android 8+ (API 26), target API 35, phone and tablet layouts, portrait/landscape. Staff has native navigation and explicit microphone prompts restricted to the trusted origin on Voice and AI pages (WebView permission request does not identify individual frames). Desk does not declare microphone permission; it stays awake while active and hides system bars. It reloads its entry page after returning from background. Release builds use FLAG_SECURE; debug screenshots are enabled for CI. The native splash and shell are not a replacement for backend authorization. No offline syncing or native notifications. Immersive mode is not kiosk lockdown: managed Android lock-task/device-owner provisioning is a later Device Centre milestone.

## Build
JDK 17, Gradle 8.11.1, Android SDK platform 35/build tools 35.0.0:
```sh
cd android
gradle :app:assembleStaffDebug :app:assembleDeskDebug
```
GitHub Actions produces two debug-signed APKs, verifies identity and permissions, and attempts emulator smoke tests. Debug signing is for internal development only; fresh runners may produce different signing keys, so updating an old preview may require uninstalling it (which clears local sessions and pairing). No permanent signing secrets are committed. Release signing, Play Store policy/target SDK checks, and physical device testing remain necessary.

## Test
Use a test organization, not actual visitor/customer information. Validate login and registration email, pairing/revocation, reception check-in, queue management, microphone permission and real audio capture, rotation, background/resume, offline recovery, and physical-device isolation. Emulator startup/screenshots and UID checks do not prove complete authenticated workflows. Use a dedicated tablet and managed lock-task policies for unattended reception.
