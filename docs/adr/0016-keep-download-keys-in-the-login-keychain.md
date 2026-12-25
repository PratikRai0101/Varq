# Keep the download's private-book keys in the login keychain

**Status:** Accepted (2026-12-25). The owner chose this so that version 1.1 could be downloaded without an Apple Developer Program membership.

## Context

`docs/adr/0006-encrypt-private-books-before-marking-them-private.md` protects each key with keychain access control, so macOS itself asks for Touch ID. That needs the `keychain-access-groups` entitlement, and macOS stops an app that has the entitlement without a matching provisioning profile. A profile that works on every Mac comes only with Developer ID or the App Store. The version 1.0 download had the entitlement and no profile, so macOS closed it at launch.

## Decision

The Mac download is signed with `Varq/Varq-Download.entitlements`, which leaves the keychain entitlement out. `PrivateBookKeychain` looks for the entitlement at runtime:

- **With it** (App Store, TestFlight, iPad, and builds from Xcode): `SystemKeychainItemAccess`, unchanged.
- **Without it** (the download): `LoginKeychainItemAccess` keeps the key in the login keychain, and Varq asks for Touch ID or the password before each read.

A build with the entitlement never falls back to the login keychain when a request fails.

Everything else in ADR 0006 is the same: AES-256-GCM on disk, one key per book, the recovery journal, and the App Sandbox.

## Consequences

- In the download, Varq enforces Touch ID, not macOS. The login keychain is encrypted with the Mac's login password, and macOS asks before it gives the item to another app. Someone who knows that password can read the keys, and so can software able to run as Varq.
- Adding or removing a fingerprint doesn't make the download's keys unusable, as it does with `.biometryCurrentSet`.
- A build with the entitlement can read keys the download stored, so moving to an App Store or Developer ID version keeps private books readable. That version should store those keys again with access control.
- The download can't read keys stored by a build with the entitlement. Don't replace such a build with the download while it has private books.
- The download isn't notarized, so the first launch needs System Settings › Privacy & Security › Open Anyway.

## Considered options

- Leave the private shelf out of the download: rejected because it is one of Varq's main features.
- Keep the keys in a file in the app's container: rejected because any program running as the user could read it without being asked.
