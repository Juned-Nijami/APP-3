# Production readiness

Assessment date: 2026-12-16. Scope: commit `3a17421`.

**Verdict: not ready for release.** The gate below is not met.

| Gate | Met? | Blocking items |
| --- | --- | --- |
| No unresolved Critical or High security findings | Not yet | SEC-01 is fixed in code but unverified in a release build |
| Critical workflows tested | No | QLT-17; see TESTING_REPORT.md "Not run" |
| No known data-loss issue | No | QLT-02, QLT-03 |
| No broken or non-functional visible controls | Unknown | Later commits not yet confirmed to compile and run |
| Privacy and permissions reviewed | Partly | PRV-01, PRV-02, PRV-03 |
| Release configuration checked | No | REL-01 to REL-05 |
| Automated tests and production-build checks passed | No | macOS CI has never run; no archive build |
| Remaining risks documented | Yes | These audit documents |

| ID | Category | Description | Severity | Evidence | Potential impact | Recommended correction | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| REL-01 | Branding | App name not chosen; "FitStart" is taken on the App Store | High | `INFOPLIST_KEY_CFBundleDisplayName` | Cannot submit | Owner chooses a name; rename display name | Fixed: home-screen name "Workout Daily"; App Store name "Workout Daily: 20 Min Home" to be reserved in App Store Connect |
| REL-02 | Configuration | Bundle identifier is a placeholder and no development team is set | High | `PRODUCT_BUNDLE_IDENTIFIER = com.example.fitstart`, `DEVELOPMENT_TEAM = ""` | Cannot sign or submit | Set the real identifier and team | Open |
| REL-03 | Branding | App icon set is empty | High | `Assets.xcassets/AppIcon.appiconset` | Cannot submit | Design and add the icon | Open |
| REL-04 | Store | Subscriptions exist only in the local test file; nothing in App Store Connect | High | `Products.storekit` | No real purchases | Create the group and both products (SAR 14.99, SAR 99.99, 7-day trial) with IDs `pro.monthly`, `pro.yearly` | Open |
| REL-05 | Store | No support contact, store description, keywords or screenshots | Medium | Not present | Cannot submit | Prepare listing in English and Arabic | Open |
| REL-06 | Content | Placeholder legal text is visible in Settings | High | See PRV-02 | Unfinished content in production | Final texts | Fixed (see PRV-02) |
| REL-07 | Content | Catalogue holds 12 placeholder exercises; the licensed dataset has not been supplied | Medium | `Shared/content/exercises.json` | Thin, repetitive plans | Owner supplies dataset, or expand from the same licensed source | Open |
| REL-08 | Diagnostics | No crash reporting beyond Apple's built-in reports | Informational | No SDKs | Slower diagnosis | Use Xcode Organizer reports; avoid third-party SDKs | Open (accepted) |
| REL-09 | Version | Version is 0.1 (1) | Informational | `MARKETING_VERSION = 0.1` | None | Set 1.0 at release | Open |

## Update 2026-12-16

Code findings from the audit have been fixed or partly fixed (see each report's Status column).
**Verdict is unchanged: not ready for release.** Still blocking:

- Owner decisions and accounts: REL-01 name, REL-02 bundle id and team, REL-03 icon, REL-04 App Store Connect
  products, REL-05 listing and support URL, DEP-01 share-alike acceptance.
- Evidence: the app has not been compiled since `db3051f` by anyone; app tests, UI tests, a release build and
  device checks have not run.
- Widget (QLT-11) waits for REL-02.
