# Workout Daily: 20 Min Home

Workout Daily (App Store name "Workout Daily: 20 Min Home"). The Xcode project and folders keep the internal name FitStart.

A native iPhone and iPad app: a 10 to 20 minute no-equipment workout every day, a clear 4-week plan, streaks.
English and Arabic. Fully offline: no account, no server, no analytics.

## Build and run

1. Open `FitStart.xcodeproj` in Xcode 26 or later.
2. Choose an iPhone simulator and press Cmd+R. Purchases use `Products.storekit` (no real money).
3. Cmd+U runs the app tests and the UI tests.

Debug builds have a Debug section in Settings: unlock all weeks, timers 10x faster, pretend it is N days later.
None of it exists in Release builds.

## Layout

| Path | What |
| --- | --- |
| `FitStart/` | The app (SwiftUI, SwiftData, StoreKit 2, UserNotifications) |
| `Packages/FitStartCore/` | Plan generator, schedule, streaks, workout timer and other rules. Foundation only, fully unit-tested, reusable as a spec for Android |
| `Shared/content/` | `exercises.json` and the exercise drawings, bundled into the app |
| `FitStartTests/`, `FitStartUITests/` | App tests and end-to-end UI tests |
| `tools/strings.py` | Source of truth for English and Arabic text; regenerates the string catalog |
| `docs/audit/` | Security, quality, privacy, dependency, testing and readiness reports |
| `ARCHITECTURE.md`, `SECURITY.md`, `brief.md` | Design notes, security notes, product brief |
| `prototype/` | Clickable web prototype used for design review; not part of the app |

## Tests

- Core: `cd Packages/FitStartCore && swift test` (runs on macOS or Linux; CI runs it on Linux).
- App and UI tests: Cmd+U in Xcode.
- Strings: `python3 tools/strings.py` must report nothing missing; CI checks the catalog is up to date.
