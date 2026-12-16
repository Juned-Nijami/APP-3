# App privacy audit

Audit date: 2026-12-16. Scope: commit `3a17421`. Method: source review.

## Data inventory

| Data | Where stored | Leaves the device? |
| --- | --- | --- |
| Goals, level, days per week, reminder time, units | SwiftData, app sandbox | Only in the user's own device backup, or if they share an export |
| Generated plan, finished workouts (date, duration, counts) | SwiftData | Same |
| Weight entries (optional) | SwiftData | Same |
| Sound and debug preferences | UserDefaults | Same |
| Purchases | Held by Apple StoreKit; the app stores nothing | No |

No name, email, account, location, contacts, photos, health records, advertising identifier or analytics. No network
requests in app code. No third-party SDKs.

| ID | Category | Description | Severity | Evidence | Potential impact | Recommended correction | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| PRV-01 | Disclosure | No privacy manifest; the app uses UserDefaults, which needs a declared reason | High | No `PrivacyInfo.xcprivacy`; `@AppStorage` in several screens | App Store rejection | Add the manifest with the UserDefaults reason and "no tracking, no collected data" | Fixed: `FitStart/PrivacyInfo.xcprivacy` (no tracking, no collected data, UserDefaults CA92.1) |
| PRV-02 | Disclosure | Privacy policy and terms are placeholder text shown in the app | High | `legal.privacy.body`, `legal.terms.body` | Rejection; users see unfinished text | Write the final texts; bundle them; host a public copy for the store listing | Fixed: final privacy policy and terms in English and Arabic. Public web copy and native Arabic review still needed |
| PRV-03 | Disclosure | Paywall has no links to the terms and privacy policy | High | `PaywallScreen` | Subscription apps must show both | Add policy destinations to the subscription view | Fixed in code: terms and privacy links on the paywall |
| PRV-04 | Retention | Data is kept until the user erases it; backups include it | Low | `YourDataScreen`, SwiftData defaults | None beyond user's own backup | State this in the policy; see SEC-05 | Decided: kept until erased; stated in the policy |
| PRV-05 | User rights | Export and erase exist; neither has been run end to end by the auditor | Medium | `YourDataScreen` | A broken export or erase would breach the stated promise | Test both on a device and record results | Partly: export encoding unit-tested; erase covered by a UI test (not yet run) |
| PRV-06 | Permissions | Notification permission is requested in context and denial is handled | Informational | `OnboardingFlow.continueFromReminder`, `SettingsScreen.remindersToggled` | None | None | Reviewed |
| PRV-07 | Health wording | Disclaimer shown in onboarding and Settings; no medical claims found in strings | Informational | `disclaimer.body`, string catalog review | None | Re-check after every copy change | Reviewed |
| PRV-08 | Content | Coach tips use only the user's plan and history, no health inference | Informational | `Coach.tips` | None | Keep tips factual | Reviewed |

Expected App Store privacy label, to be confirmed at submission: "Data Not Collected".
