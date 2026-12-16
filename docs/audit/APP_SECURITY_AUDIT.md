# App security audit

Audit date: 2026-12-16. Scope: commit `3a17421` on `main`. Method: read-only source review against OWASP MASVS
categories. No dynamic testing, no device testing and no release build were performed; see TESTING_REPORT.md.

Architecture facts that shape this audit: no backend, no accounts, no network requests in app code, no third-party
runtime code, no URL schemes or deep links, one permission (notifications). MASVS-AUTH and most of MASVS-NETWORK
therefore have no attack surface today.

No app can be guaranteed impossible to attack. This report lists what was found, not a guarantee.

| ID | Category | Description | Severity | Evidence | Potential impact | Recommended correction | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| SEC-01 | Payments | Saved debug switch could unlock paid weeks in any build | High | `RootView.debugUnlock`, `DebugKeys.unlockAll` | Paid content free by editing preferences | Ignore the switch outside `DEBUG` | Fixed in `36d4745`; release build step added to CI (`app` job), not yet run |
| SEC-02 | Payments | Entitlement is decided only on the device from StoreKit 2 verified transactions | Informational | `SubscriptionStore.refresh` | A jailbroken device can bypass any on-device check | Accept for an offline app; revisit only if a backend is added | Open (accepted risk for an offline app; owner to confirm) |
| SEC-03 | Payments | Expiry, refund, revocation and grace-period paths never exercised | Medium | `SubscriptionStore.refresh`, `Products.storekit` | Access could stay on or off wrongly after a refund or billing retry | Run each path with the StoreKit test file in Xcode and record results | Fixed in code: rule extracted and unit-tested (refund, upgrade, other products). Expiry and grace period follow StoreKit `currentEntitlements`. Manual StoreKit test still to run |
| SEC-04 | Storage | File protection is set on the storage folder at launch, before the database exists; inheritance by the database files is assumed, not verified | Medium | `DataProtection.apply`, `FitStartApp.init` | Weight log and history may have weaker protection than intended while locked | Verify protection class of the store files on a device; if not inherited, set it on the store files after the container opens | Fixed in code: protection applied again after the store is created. Device check still to run |
| SEC-05 | Storage | App data is included in iCloud and computer backups | Low | SwiftData default store location | Weight log leaves the device inside the user's own backup | Decide: keep (users keep data across phones) or exclude; document in the privacy policy | Decided: keep in backups so data moves to a new phone; stated in the privacy policy |
| SEC-06 | Storage | Exported JSON is plain text once shared | Informational | `YourDataScreen.exportData`, `ExportFile` | User may send their weight log to an unintended recipient | Footer already explains; no change needed | Open (accepted) |
| SEC-07 | Platform | App-switcher snapshot can show weight and progress | Low | `ProgressScreen` | Shoulder-surfing level exposure | Optional privacy cover when inactive; low value for this data | Open (accepted, low) |
| SEC-08 | Code | Debug section and debug switches exist in source | Low | `SettingsScreen` `#if DEBUG`, `WorkoutPlayerScreen.speed` | None in release if compiled out as written | Confirm absence in an archived release build | Fixed in code; CI release build will confirm once macOS runners start |
| SEC-09 | Supply chain | CI uses floating tags (`actions/checkout@v4`, `swift:6.2-noble`) | Low | `.github/workflows/ci.yml` | A changed upstream tag runs in CI; CI holds no secrets | Pin by commit SHA and image digest | Fixed: no third-party actions, Swift image pinned by digest, read-only token |
| SEC-10 | Secrets | No keys, tokens, passwords, certificates or profiles in the repository | Informational | grep of sources and tracked files | None | Keep signing material out of Git | Verified by search on audit date |
| SEC-11 | Logging | No logging calls in app or core code | Informational | grep for `print`, `NSLog`, `Logger` | None | Keep personal data out of any future logs | Verified by search on audit date |
| SEC-12 | Input | External input is limited to the weight field, date pickers and bundled JSON | Informational | `AddWeightSheet.isValid`, `ExerciseCatalog.validate` | None found | Keep validation when adding features | Reviewed |
| SEC-13 | Process | No structured MASVS/MASTG test pass has been run | Medium | This document | Unknown issues may remain | Run MASTG storage, platform and resilience checks on a device build before release | Open: needs a device build |

Not applicable today: authentication, sessions, password reset, account enumeration, server authorization, cross-user
access, rate limiting, API input validation, TLS configuration, certificate pinning, deep links.
