# Testing report

Report date: 2026-12-16. Scope: commit `3a17421`. Only tests that were actually run are listed as run.

## Run

| Test | Where | Result |
| --- | --- | --- |
| Core package unit tests (Swift Testing): catalogue loading and validation, plan generator, local dates, schedule, streaks, week-1 entitlement rule, muscle summary, workout player, SVG path parser on all 12 drawings, data export, coach tips | Linux, Swift 6.2 container, locally and in CI job "Core tests (Linux)" | 70 tests in 11 suites passed |
| `exercises.json` against `Shared/exercises.schema.json` | Local, JSON Schema validator | Valid (run when the catalogue was created; catalogue unchanged since) |
| Swift syntax parse of every app source file | Linux `swiftc -parse` | No syntax errors |
| String coverage: every key used in code has English and Arabic text | Local script | No missing keys |
| App build and launch in the simulator | Owner's Mac, Xcode, commit `db3051f` | Reported by owner as "running, no error" |

## Not run

| Test | Why | Risk |
| --- | --- | --- |
| Compile of commits after `db3051f` (paywall, security and data, coach, charts, history) | No Xcode in the audit environment; owner result not yet reported | Compile errors possible |
| CI jobs "Core tests (Swift package)" and "App build and tests (iOS Simulator)" | Stay queued; no macOS runner has ever picked them up | No automated build of the app |
| App unit tests | One trivial test exists | None of the app layer is tested |
| UI tests for onboarding, workout, paywall, export, erase | Not written | Critical journeys unverified |
| Subscription purchase, restore, expiry, refund in the StoreKit test environment | Not run | See SEC-03 |
| Release (archive) build | Not run; no signing team set | Debug code removal unverified |
| Arabic and right-to-left pass, VoiceOver, Dynamic Type, dark mode, iPad, small iPhone | Not run | Layout and accessibility defects possible |
| Data persistence across relaunch, upgrade migration | Not run | See QLT-02, QLT-03 |
| Security dynamic testing (MASTG) | Not run | See SEC-13 |
| Performance: launch time, memory, battery, older devices | Not measured | Unknown |

## Manual checklist for the owner (simulator)

1. Fresh install, complete onboarding with two goals; plan preview shows week 1.
2. Start a workout with "Timers 10x faster"; pause, skip, previous, +15 s; finish; summary shows; Today shows done.
3. Quit and reopen the app; streak, history and plan position are kept.
4. Use "Pretend it is N days later" to reach a rest day, a missed day and the end of week 1; locked card appears.
5. Open the paywall; both SAR plans show; buy; weeks unlock; delete the transaction in Xcode's transaction manager; weeks lock again.
6. Add, chart and delete weight entries in both units.
7. Export data and open the file; erase data; app returns to onboarding.
8. Switch the simulator to Arabic; repeat steps 1, 2 and 5.

## Update 2026-12-16 (after fixes)

Run:

| Test | Where | Result |
| --- | --- | --- |
| Core package unit tests, now including plans in a row, start rule, reminder days, entitlement rule and player save/restore | Linux container locally and CI job "Core tests (Linux)" | 81 tests in 12 suites passed |
| String catalog regeneration and coverage | Local and CI job "String catalog is up to date" | Passed |
| Swift syntax parse of every app, app-test and UI-test source file | Linux `swiftc -parse` | No syntax errors |
| Project file structure (targets, packages, synchronized groups) | `xcodeproj` Ruby library | Three targets and both packages read correctly |

Written but not yet run (need Xcode on the owner's Mac, Cmd+U):

- App tests (`FitStartTests`): bundled catalogue and drawings, sounds, privacy manifest, Arabic bundle, plan cache,
  helpers, workout resume store, stored-data history and migration container.
- UI tests (`FitStartUITests`): onboarding to finished workout, erase back to onboarding, four-week plan list.

Still not run: app compile after commit `db3051f`, StoreKit purchase/refund/expiry, release build, device checks,
accessibility and Arabic passes, performance.
