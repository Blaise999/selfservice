# Self Service iPadOS — V9.4 development preview

Two native SwiftUI / WebKit targets share the existing cloud workspace. We intentionally use native SwiftUI for iPad rather than the initially planned Capacitor wrapper to support distinct app sandboxes, native tablet controls and an explicit microphone permission policy. The business features are still provided by the hosted HTTPS workspace (not independent offline apps).

| Target | Bundle identifier | Startup route |
| --- | --- | --- |
| SelfService | com.selfservice.os.ipad | /dashboard |
| SelfServiceDesk | com.selfservice.desk.ipad | /desk |

Both target iPadOS 17+, portrait and landscape. No app group, shared credentials, native bridge, marketing homepage, arbitrary web navigation or external popup is included. Each app has its own persistent cookie store within its iOS sandbox. Staff can manage employees, operations, voice and reception from a native menu. Desk offers a public pairing/check-in surface with no staff menu, stays awake while active, and clears the displayed form on returning from the background. It never automatically replays a form submission. Guided Access or managed Single App Mode is necessary for an unattended installation; this app does not enforce OS lockdown. Desk denies microphone permissions; staff permits system prompts only for the trusted main frame.

## Build
On a Mac with Xcode, iPad simulator runtime and XcodeGen:
```sh
cd ipad
swift scripts/icons.swift Shared
xcodegen generate --spec project.yml
open SelfServicePad.xcodeproj
```
Use the SelfService or SelfServiceDesk scheme. For device installs, configure your own Apple signing team and provisioning profiles for both bundle IDs. The automated workflow compiles and uploads simulator applications and unsigned arm64 device builds separately. These unsigned archives are not installable IPAs; TestFlight or managed deployment requires signing and provisioning. No Apple account credentials are stored in this repository.

## Validation
CI executes route and microphone policy tests, builds both targets for simulator and hardware, checks their Info.plist, installs and launches both on an iPad simulator, saves screenshots and checks the data-container paths differ. The smoke check does not verify every authenticated business feature or prove actual cookie isolation on a physical device. Device sandboxing complements backend authentication and device-scoped authorization; the URL allowlist alone is not an access-control boundary.

## Before distribution
Test real company registration/email verification, staff session persistence, device pairing and revocation, check-in and management queue, portrait/landscape/Split View, microphone capture, sleep/resume, offline interruption, keyboard and VoiceOver. Verify the data stores on physical devices. Test pairing with a dedicated device; the OS-level restrictions must be configured by the business. Do not enter production customer data in CI. Verify provider licensing, privacy declarations and App Review requirements for the hosted workspace. Native push, fully offline operations, production Apple signing, TestFlight, and App Store review remain future work.

## V9.9 iPhone staff preview
The SelfServicePhone scheme targets iPhone (iOS 17+) with a compact native toolbar and the shared staff security policy. It is intentionally a separate staff-only bundle, com.selfservice.os.iphone, version 0.9.9. CI builds and launches the simulator app and compiles an unsigned hardware bundle. The unsigned bundle is not installable on an iPhone without Apple signing and provisioning. For immediate device viewing, use the hosted /mobile home-screen preview. No offline features, TestFlight or public App Store release yet.
