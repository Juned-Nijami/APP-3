# Dependency audit

Audit date: 2026-12-16. Scope: commit `3a17421`.

## Runtime code

| Component | Source | Version | Licence | Notes |
| --- | --- | --- | --- | --- |
| FitStartCore | This repository, `Packages/FitStartCore` | n/a | Project's own | Foundation only |
| Apple frameworks | SwiftUI, SwiftData, StoreKit, Charts, UserNotifications, AudioToolbox | SDK | Apple | No third-party packages |

There are no third-party runtime libraries, so there is nothing to check against vulnerability databases today.

## Bundled content

| Content | Source | Licence | Obligations | Status |
| --- | --- | --- | --- | --- |
| 12 exercise drawings (`Shared/content/art`) | Workout Guide by Bryl Lim, based on Everkinetic, taken from the GymMane repository | CC BY-SA 4.0 | Credit the author, link the licence, state changes, and share adapted drawings under the same licence | Credits screen and `Shared/CREDITS.md` present |
| Exercise names and instructions | Written for this project | Project's own | None | |

## Build and CI tools

| Tool | Use | Pinning |
| --- | --- | --- |
| `swift:6.2-noble` container | Core tests on Linux | Tag, not digest |
| `actions/checkout@v4` | CI checkout | Tag, not commit |

| ID | Category | Description | Severity | Evidence | Potential impact | Recommended correction | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| DEP-01 | Licence | CC BY-SA share-alike applies to the adapted drawings | Medium | `Shared/content/art`, `Shared/CREDITS.md` | If the repository becomes private, the adapted drawings must still be offered under CC BY-SA; commercial use is allowed | Keep the art files publicly available or publish them separately; have the owner confirm they accept share-alike | Open (owner decision) |
| DEP-02 | Licence | Chain of title for the drawings rests on the GymMane and Workout Guide statements | Low | `Shared/CREDITS.md` | A wrong upstream licence claim would pass to this app | Keep source links; replace with owned or directly licensed art before large-scale release if possible | Open |
| DEP-03 | Planned | MuscleMap (MIT) is proposed for the body map but not added | Informational | `brief.md` | None yet | Review version, maintenance and privacy manifest when added | Added: MuscleMap pinned to commit d53ddf4 (no releases are tagged). MIT licence text shown in Credits |
| DEP-04 | CI | Floating tags in CI | Low | `.github/workflows/ci.yml` | See SEC-09 | Pin | Fixed (see SEC-09) |
| DEP-05 | Repository hygiene | `prototype/` web prototype sits in the app repository | Informational | `prototype/` | None; not bundled in the app | Keep or move out | Open |
