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

## Update, 17 December 2026: step count from Apple Health

- The home screen can show today's steps as one of four rings. It is off until the user turns it on (home screen or Settings).
- The app requests read-only access to step count (`NSHealthShareUsageDescription`, HealthKit entitlement). It writes nothing to Health.
- The number is held in memory for display only. It is not stored, exported or sent anywhere.
- The in-app privacy policy describes this. The App Store privacy answers stay "data not collected", because the value never leaves the device.
- Not yet verified on a device: the permission sheet and the reading itself. The HealthKit entitlement needs a developer team to run on a real iPhone.

## Update, 17 December 2026: heart rate, reports and the spoken coach

- Heart rate: off until the user turns it on (Progress screen or Settings). The app requests read-only access to heart rate and resting heart rate. Readings are held in memory for display and are not stored or exported with "Export my data".
- Progress reports: built on the device as a picture, a one-page PDF or plain text. A report holds workout totals, streaks, badges, workout types, muscles, and weight and heart rate if they exist. Heart rate has its own "Include heart rate" switch. A report leaves the device only through the system share sheet, when the user chooses to share it. The PDF is written to the app's temporary folder.
- The report and the heart rate screen state that the numbers are for information and that the app is not a medical device. No heart rate zones, targets or advice are given.
- Spoken coach: uses the device's built-in voice (AVSpeechSynthesizer). No audio is recorded and nothing is sent anywhere.
- Favourite exercises and the chosen graph type are stored in the app's settings on the device, and are removed by "Erase all data".
- The in-app privacy policy describes heart rate and report sharing. The App Store privacy answers are expected to stay "data not collected"; confirm this at submission, because Apple asks about Health data separately.
- Not yet verified on a device: the Health permission sheet, the heart rate reading, the report picture and PDF, and the share sheet.

## Update, 18 December 2026: saving workouts to Health, shortcuts, challenges

- Save workouts to Health: off until the user turns it on in Settings. The app then requests write access for workouts only and writes each finished workout's type, start and end time. No calories or other estimates are written. This is the only thing the app writes to Health; the in-app policy says so.
- Siri and Shortcuts: three shortcuts that only open the app on a tab. They take no input and send nothing.
- Weekly challenges and the square share card use the workout history already on the device. The card leaves the device only through the share sheet.
- The Health permission texts now have Arabic versions (`InfoPlist.xcstrings`).
- Not yet verified on a device: the Health write permission and the saved workout, the shortcuts, and the share card picture.

## Update, 18 December 2026: Home Screen widget and Lock Screen activity

- A widget extension (`FitStartWidgets`) is added. The app writes a small summary for it (today's status, the week's count and minutes, the streak, the next workout's name) into the app's own App Group container on the device. The widget only reads it. Nothing leaves the device, and "Erase all data" removes the summary.
- The Lock Screen activity shows the exercise name, the phase and the time left while a workout is open. It is local (no push updates) and ends when the workout ends or is closed.
- Both privacy manifests declare the App Group settings reason (1C8F.1).
- The App Group id is one build setting, `APP_GROUP_ID`. It has to change together with the bundle id before release.
- Not yet verified on a device: the widget target has not been compiled, and the App Group has not been tried with a real signing team.
