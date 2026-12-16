# Remediation roadmap

Date: 2026-12-16. Order is by risk to users and to release, then by effort. Each step ends with a build by the owner
in Xcode, the core test suite, and an update to these documents.

## Step 1: confirm the current state (owner, no code)

- Build and run the latest `main`; report compile errors. Covers the "not run" compile item in TESTING_REPORT.md.
- Walk through the manual checklist in TESTING_REPORT.md.
- Look at the repository's Actions tab to see why macOS jobs never start (QLT-17).

## Step 2: correctness and honesty

- QLT-01: build the next 4-week block after a plan is finished, or remove the claim from the paywall.
- QLT-02, QLT-03: versioned SwiftData schema, migration plan, and plan recovery instead of silent re-onboarding.
- SEC-03: exercise expiry, refund and restore with the StoreKit test file.
- SEC-04: verify file protection on the database files; fix if not inherited.

## Step 3: release blockers that need the owner

- REL-01 name, REL-02 bundle identifier and team, REL-03 icon, REL-04 App Store Connect products.
- PRV-02 privacy policy and terms; REL-05 support contact and listing.
- DEP-01 confirm acceptance of the CC BY-SA share-alike terms. SEC-05 decide on backups.

## Step 4: compliance in code

- PRV-01 privacy manifest. PRV-03 terms and privacy links on the paywall.
- SEC-08 confirm debug code is absent from an archived build. SEC-09 pin CI.

## Step 5: quality

- QLT-17: UI tests for onboarding, workout, paywall, export and erase; app-level tests.
- QLT-07 Arabic plurals and native review. QLT-08 VoiceOver announcements and an accessibility pass.
- QLT-04 resume an interrupted workout. QLT-05 and QLT-06 rule clean-ups. QLT-15 commit the strings script.

## Step 6: remaining product work

- QLT-11 widget, launch intro, body map. QLT-10 iPad and foldable layouts. QLT-09 design tokens. QLT-12 bundled sounds.
- REL-07 full exercise catalogue.

## Step 7: final gate

- Release build on a device, MASTG storage and platform checks (SEC-13), full regression, then re-issue
  PRODUCTION_READINESS.md.
