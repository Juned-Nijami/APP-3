# FitStart — project brief

Status: **awaiting approval**. No app code has been written.

Working values taken from the examples in the request (confirm or change, see Decisions):
name **FitStart**, audience **beginners over 40 who want short home workouts**, languages **English + Arabic (RTL)**.

Core promise: a 10 to 20 minute no-equipment workout every day, with a clear plan and streaks.

---

## 1. Screens

### Onboarding (shown once, NavigationStack)
| # | Screen | Notes |
|---|---|---|
| L1 | Launch intro | About 3 seconds: a man or woman exercising (looping clip or image sequence), app name fades in. Shown on every cold start, tap to skip, replaced by a still image when Reduce Motion is on |
| O1 | Welcome | Promise, "Get started" |
| O2 | Goal | Single choice: build strength / move more / mobility and balance / general fitness |
| O3 | Fitness level | New to exercise / getting back into it / already active |
| O4 | Days per week | 3 to 7 |
| O5 | Reminder time | Time picker; the system notification prompt appears only after the user taps "Remind me" |
| O6 | Disclaimer | "Consult your doctor" text, must be acknowledged to continue |
| O7 | Plan ready | Summary of the generated 4-week plan, "Start week 1" |

### Main app (TabView, 4 tabs)
| # | Screen | Notes |
|---|---|---|
| T1 | **Today** tab | Today's workout card (title, minutes, exercise count), streak, Start button. States: workout due, done today, rest day, locked (paywall), plan finished |
| P1 | **Plan** tab | List with one section per week; each row is a session with done / next / locked state |
| P2 | Session detail | Exercise list with durations, Start button |
| P3 | Exercise detail (sheet) | Looping cross-fade of start/end images, instructions |
| W1 | Player: get ready | 5 second countdown (full-screen cover) |
| W2 | Player: exercise | Cross-fade animation, timer or rep count, pause, skip, previous, progress bar |
| W3 | Player: rest | Countdown, "next up" preview, +15 s, skip rest |
| W4 | Player: pause / quit | Confirmation dialog before discarding a session |
| W5 | Player: summary | Minutes, exercises done, new streak, Done |
| G1 | **Progress** tab | Streak (current and best), month calendar, total minutes and workouts |
| G2 | Weight log | Optional. Chart (Swift Charts, first-party) + list, "Add entry" sheet |
| S1 | **Settings** tab | Form: language, reminders, units, subscription, plan answers, legal, credits, version |
| S2 | Reminders | Toggle + time; shows a "turn on in Settings" row if permission was denied |
| S3 | Edit plan answers | Same questions as onboarding; regenerates the plan after confirmation |
| S4 | Privacy policy / Terms / Disclaimer | Bundled text, readable offline |
| S5 | Credits | Image attribution, built from the `attribution` fields in `exercises.json` |
| X1 | Paywall (sheet) | Monthly + yearly, trial terms, Restore purchases, links to terms and privacy |

### Widget (WidgetKit)
| # | Screen | Notes |
|---|---|---|
| H1 | Small | Today's workout title + minutes, streak count |
| H2 | Medium | Same plus done / rest-day state and week progress |

---

## 2. Data model (platform-neutral)

Conventions, chosen so a Kotlin / Jetpack Compose app can reuse the same files and rules:

- All ids are strings. Enums are lowercase strings.
- Durations are whole seconds. Weight is stored in kilograms; units are display-only.
- Calendar days are local-date strings `yyyy-MM-dd`. Instants are ISO-8601 UTC. Clock times are `HH:mm`.
- Exercise text lives in `exercises.json` as `{ "en": …, "ar": … }` maps, so both platforms read the same content. UI text lives in the String Catalog (iOS) and later `strings.xml` (Android).
- Business rules (plan generation, streaks, entitlement, reminders) are pure functions with no Apple frameworks, verified against JSON fixtures in `Shared/fixtures/`. An Android port passes when it produces the same output for the same fixtures.

### 2.1 Bundled content: `exercises.json`

```json
{
  "schemaVersion": 1,
  "exercises": [
    {
      "id": "chair_squat",
      "name": { "en": "Chair Squat", "ar": "قرفصاء الكرسي" },
      "instructions": {
        "en": ["Stand in front of a chair, feet hip-width apart.", "Sit back until you touch the seat, then stand."],
        "ar": ["…", "…"]
      },
      "category": "lower",
      "level": 1,
      "impact": "low",
      "mode": "timed",
      "defaultDurationSec": 30,
      "defaultReps": null,
      "perSide": false,
      "roles": ["work"],
      "images": { "start": "chair_squat_start", "end": "chair_squat_end" },
      "attribution": { "author": "Placeholder", "license": "Placeholder", "sourceUrl": null }
    }
  ]
}
```

| Field | Type | Values |
|---|---|---|
| `category` | enum | `lower`, `upper`, `core`, `cardio`, `mobility` |
| `level` | int | 1 (easiest) to 3; minimum level the exercise is suitable for |
| `impact` | enum | `low`, `medium` |
| `mode` | enum | `timed` (uses `defaultDurationSec`), `reps` (uses `defaultReps`) |
| `perSide` | bool | Repeat for left and right |
| `roles` | enum[] | `warmup`, `work`, `cooldown` |
| `images.start` / `images.end` | string | Image names without extension; same names on both platforms |
| `attribution` | object | Drives the Credits screen |

A JSON Schema file (`Shared/exercises.schema.json`) documents and validates this.
The 12 placeholders: 2 warm-up, 2 lower, 2 upper, 2 core, 2 cardio (low impact), 2 mobility/cool-down.

### 2.2 User data (SwiftData on iOS, Room later on Android)

**UserProfile** (one row)
`goal` (`strength` | `move_more` | `mobility` | `general`), `level` (1–3), `daysPerWeek` (3–7), `reminderEnabled`, `reminderTime` (`HH:mm`), `units` (`metric` | `imperial`), `disclaimerAcceptedAt`, `onboardingCompletedAt`

**Plan**
`id`, `createdAt`, `generatorVersion`, `blockIndex` (1 for the first 4 weeks, 2 for the next…), inputs snapshot (`goal`, `level`, `daysPerWeek`), `sessions[]`

**PlanSession**
`id`, `week` (1–4), `indexInWeek`, `order` (position in the whole plan), `focus` (`full_body` | `lower` | `upper_core` | `cardio_mobility`), `estimatedSec`, `items[]`

**SessionItem**
`order`, `exerciseId`, `role` (`warmup` | `work` | `cooldown`), `workSec` or `reps`, `restSec`, `round`

**WorkoutLog**
`id`, `sessionId`, `localDate`, `startedAt`, `completedAt`, `activeSec`, `itemsCompleted`, `itemsSkipped`

**WeightEntry**
`id`, `localDate`, `weightKg`

**WidgetSnapshot** (small JSON written to the App Group, not SwiftData)
`localDate`, `state` (`due` | `done` | `rest` | `locked` | `finished`), `sessionTitle`, `minutes`, `streak`

Subscription state is never stored: StoreKit 2 `Transaction.currentEntitlements` is the source of truth.

### 2.3 Rules (all unit tested)

- **Plan generator**: deterministic, no randomness. Inputs: goal, level, days per week, exercise catalog. Output: 4 weeks × `daysPerWeek` sessions. Level sets session length (about 10, 15, 20 minutes) and work/rest ratio; goal weights the category mix; each week progresses slightly (more work time or one extra round); every session is warm-up → work rounds → cool-down; total always within 10–20 minutes; level-1 plans use only `impact: low`.
- **Schedule**: the plan is an ordered list. "Today's workout" is the next incomplete session; training days are spread evenly over the week. A missed day does not skip content.
- **Streak**: consecutive scheduled training days completed. Rest days do not break the streak; a missed training day does.
- **Entitlement**: week 1 sessions are always free. Weeks 2–4 and later blocks need an active subscription or trial.
- **Reminders**: one notification per upcoming training day at the chosen time, scheduled 7 days ahead; today's is cancelled once the workout is done.

---

## 3. Folder structure

```
APP-3/
├── brief.md
├── FitStart.xcodeproj
├── Shared/                          # platform-neutral, reused by Android later
│   ├── exercises.json
│   ├── exercises.schema.json
│   └── fixtures/                    # golden inputs/outputs for plan, streak, entitlement
├── Packages/
│   └── FitStartCore/                # local Swift package, Foundation only, no UI
│       ├── Sources/FitStartCore/
│       │   ├── Models/              # Codable structs from section 2
│       │   ├── Catalog/             # exercises.json loading + validation
│       │   ├── Plan/                # PlanGenerator, schedule
│       │   ├── Player/              # workout state machine (phases, timer, skip)
│       │   ├── Progress/            # StreakCalculator, stats, unit conversion
│       │   ├── Entitlement/         # EntitlementPolicy
│       │   └── Reminders/           # ReminderPlanner
│       └── Tests/FitStartCoreTests/ # Swift Testing
├── FitStart/                        # app target
│   ├── App/                         # FitStartApp, root view, app state
│   ├── Features/
│   │   ├── Onboarding/
│   │   ├── Today/
│   │   ├── Plan/
│   │   ├── Player/
│   │   ├── Progress/
│   │   ├── Paywall/
│   │   ├── Settings/
│   │   └── Credits/
│   ├── Components/                  # CrossFadeImage, shared rows and cards
│   ├── Persistence/                 # SwiftData @Model types, container, mapping to Core structs
│   ├── Services/                    # StoreService, NotificationScheduler, Haptics, SoundCues, WidgetSnapshotWriter
│   └── Resources/
│       ├── Assets.xcassets          # exercise images, app icon, colors
│       ├── Localizable.xcstrings    # en + ar
│       ├── Sounds/
│       ├── Legal/                   # privacy, terms, disclaimer text
│       ├── PrivacyInfo.xcprivacy
│       └── FitStart.storekit
├── FitStartWidget/                  # WidgetKit extension
└── FitStartTests/                   # Swift Testing: SwiftData mapping, snapshot writer
```

`FitStartCore` is a first-party local package, not a third-party dependency. It keeps business logic free of SwiftUI/SwiftData so tests run in seconds and the rules port cleanly to Kotlin.

---

## 4. Task list

Each task is under 2 hours and ends with: build, run tests, commit, 3-line summary with simulator test steps.

**Foundation**
1. Project skeleton: Xcode project (iOS 17), app target with an empty 4-tab `TabView`, `FitStartCore` package, test targets, `.gitignore`.
1a. Launch intro (L1): 3-second animated intro with placeholder media, tap to skip, Reduce Motion fallback.
2. `exercises.schema.json`, `exercises.json` with 12 placeholders, Core models + catalog loader, validation tests.
3. 24 placeholder images (start/end per exercise) in the asset catalog; test that every image name in the JSON exists.
4. String Catalog with English + Arabic, helper for the JSON `{en, ar}` text maps, RTL preview setup.
5. Core domain types (profile, plan, session, item, logs) with JSON round-trip tests.

**Plan**
6. `PlanGenerator`: session structure and category mix per goal and level, with tests.
7. `PlanGenerator`: weekly progression, 10–20 minute bound, low-impact rule, golden fixtures.
8. SwiftData models, container, mapping to Core types, in-memory store tests.
9. `StreakCalculator`, schedule ("today's session") and progress stats, with tests.

**Onboarding and browsing**
10. Onboarding flow O1–O7 including disclaimer; saves profile and generates the plan.
11. Today tab with all five states.
12. Plan tab and session detail.
13. `CrossFadeImage` component and exercise detail sheet (honours Reduce Motion).

**Workout player**
14. Player state machine in Core (get ready, work, rest, pause, skip, previous, finish), with tests.
15. Player UI: exercise and rest screens, controls, screen kept awake, VoiceOver announcements.
16. Haptics and sound cues (countdown ticks, start, rest, finish); audio mixes with the user's music.
17. Summary screen; writes `WorkoutLog`, updates streak, handles quit mid-session.

**Progress**
18. Progress tab: streak, month calendar, totals.
19. Weight log: add/delete entries, chart, kg/lb conversion with tests.

**Reminders and settings**
20. `ReminderPlanner` (Core, tests) and `NotificationScheduler`; permission flow; reschedule after each workout.
21. Settings form: reminders, units, language row, edit plan answers.
22. Legal screens (privacy, terms, disclaimer) and Credits screen.

**Subscriptions**
23. `.storekit` configuration (Saudi Arabia storefront, monthly SAR 14.99, yearly SAR 99.99, 7-day free trial) and `StoreService`: load products, purchase, transaction updates, restore.
24. `EntitlementPolicy` (Core, tests) and lock states in Today and Plan.
25. Paywall sheet: plan picker, trial terms, restore, legal links, manage subscription.

**Widget**
26. App Group, `WidgetSnapshot` builder (tests) and writer; refresh on workout completion and day change.
27. Widget extension: small and medium, all states, localized.

**Polish**
28. Arabic translation pass and RTL audit of every screen.
29. Accessibility pass: Dynamic Type up to accessibility sizes, VoiceOver labels and order, contrast in dark mode.
30. Plan completion → next 4-week block; edge cases (midnight rollover, time-zone change, clock set back).
31. Release prep: privacy manifest, placeholder app icon, README with test steps, checklist of App Store Connect work only you can do.

---

## 5. Decisions needed from you

Each has a recommended default. "Approve with defaults" accepts all of them.

**Blocking**

1. **Where builds and tests run.** This cloud session is Linux and has no Xcode, simulator or Swift toolchain, so I cannot build or test here. Options:
   - **(a) Recommended:** connect your Mac through Remote Control (Claude desktop app → Settings → Claude Code → Remote Control, share the project folder). I build and test with your Xcode before each commit, and you already have the simulator for checking.
   - (b) GitHub Actions macOS runner on every push. Works without your Mac, but private-repo macOS minutes bill at 10× and each build/test cycle is slower.
   - (c) I write code unbuilt and you build locally and paste errors back. Slowest; breaks the "build before every commit" rule on my side.
2. **Xcode version.** Swift Testing needs Xcode 16 or later. Default: Xcode 16+, project uses folder-synchronized groups so the project file stays small and merge-friendly.
3. **App name, bundle id, team.** Default: `FitStart`, `com.example.fitstart` (placeholder), no team set. The widget's App Group works in the simulator without a team; a device build needs your Apple Developer team id.

**Product**

4. **Audience and languages.** Default: as in the examples (beginners over 40; English + Arabic).
5. **What "week 1 free" means.** Default: the *content* of plan week 1 is free forever, weeks 2+ need a subscription. Alternative: 7 calendar days of full access from install (can be bypassed by changing the device clock in an offline app).
6. **Subscription details.** Prices decided: **SAR 14.99 monthly, SAR 99.99 yearly**, with Saudi Arabia as the base storefront; Apple converts to other countries' currencies unless you set them by hand. Still default: product ids `fitstart.pro.monthly` and `fitstart.pro.yearly`, 7-day free trial on both plans.
7. **Goal options.** Default: build strength / move more / mobility and balance / general fitness. I left out "lose weight" to stay clear of health claims; say so if you want it with neutral wording.
8. **Days per week.** Default: user picks a number (3–7) and the app spreads training days evenly. Alternative: user picks exact weekdays.
9. **Streak rule.** Default: counts consecutive *scheduled* training days; rest days do not break it.
10. **After week 4.** Default: the app generates the next 4-week block, slightly harder. Alternative: repeat, or stop with a "plan complete" screen.

**Content and legal**

11. **Exercise text location.** Your rule says all text goes in a String Catalog. Default: UI text in the String Catalog; exercise names and instructions in `exercises.json` as `{en, ar}` maps, because that content ships with your dataset and Android must read the same file. Say if you want exercise text in the catalog too.
12. **Arabic translations.** Default: I write them; they should be reviewed by a native speaker before release.
13. **Language setting.** Default: the Settings row opens the app's page in iOS Settings (Apple's per-app language switch). No custom in-app language switcher.
14. **Privacy policy and terms.** Default: placeholder text bundled in the app so it reads offline. App Store Connect also needs a public privacy policy URL from you before submission.
15. **Sounds.** Default: short generated tones I create (no licensing), bundled in the app.
16. **Dataset format.** When you supply the licensed dataset, tell me the image format and size and the attribution wording the licence requires. Default until then: PNG placeholders, 1024×1024.
17. **Launch intro media.** The 3-second intro needs a licensed video clip or image sequence of a person exercising. Default: a placeholder animation until you supply it.
18. **Apple Health.** Default: not in the MVP (keeps the app out of health-data review and matches "no medical claims").
