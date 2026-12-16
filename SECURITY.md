# Security notes

The app is local-first: no backend, no accounts, no network requests, no analytics or advertising SDKs.
No app can be guaranteed impossible to attack; these notes record what is done and what is still open.

## In place

- **Data stays on the device.** Plan, workout history and weight entries are stored with SwiftData in the app's sandbox.
  The storage folder is marked `completeUnlessOpen`, so files are encrypted while the device is locked.
- **No secrets in the app.** There are no API keys, tokens or passwords in the code or the bundle.
- **Subscriptions.** Access is decided from StoreKit 2 verified entitlements read at launch and on every change.
  The app does not keep its own "is premium" flag on disk.
- **Debug switches** ("Unlock all weeks", fast timers, date offset) are compiled out of release builds, and release builds
  ignore any saved value for them.
- **User control.** Settings → Your data exports everything as a JSON file and can erase everything.
- **Notifications** carry fixed text only; no personal data.
- **Privacy manifest** declares no tracking and no collected data; UserDefaults use is declared (CA92.1).
- **Stored data is versioned**; a store that cannot be opened is reported, never deleted.
- **CI** uses no third-party actions, a digest-pinned image and a read-only token.

## Open items

| Severity | Item |
| --- | --- |
| Medium | No structured review against OWASP MASVS has been done yet. |
| Low | Subscription grace-period and refund paths are unit-tested as rules but not yet exercised with the StoreKit test file. |
| Low | File protection on the database files is applied in code but not yet checked on a device. |
| Info | Without a backend, entitlement checks run on the device. A jailbroken device could bypass them; this is accepted for an offline app. |
