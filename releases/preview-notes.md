# Self Service V9.8 — internal development preview

This draft bundles previously successful CI artifacts; it is not a signed commercial release.

- Windows and macOS: native client 0.9.3. Windows unsigned; macOS ad-hoc signed.
- iPadOS: 0.9.4, separate Staff and Desk applications. Simulator and unsigned hardware builds; device builds require Apple signing and provisioning.
- Android: 0.9.5, separate Staff and Desk debug APKs. Debug signing may differ between builds. Do not distribute to general customers.
- Cloud features through V9.7 are served by the existing workspace; this milestone adds distribution preparation, not new native binaries.

All selected CI runs concluded successfully. Android and iPad emulator/simulator smoke checks passed. Physical device, authenticated workflow, printer and scanner testing are still required. SHA256SUMS covers the exact outer ZIP archives. Do not disable operating-system security protections to install a preview.

Production prerequisites: review source and dependency audit, establish protected signing environments and stable package identities, sign Windows installers, obtain Developer ID and notarize macOS apps, provision iPad and test via TestFlight, sign Android releases with a protected stable key, validate update signatures and rollback. No auto-update channel is enabled for unsigned previews.
