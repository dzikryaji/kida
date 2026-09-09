# Phase 15 Tasks — Entry, onboarding and supported-device policy

## Phase status

- Status: Pending; planning only.
- Closes: Gap E and Gap F.
- Goal: make initial navigation, onboarding persistence, device-family support and orientation intentional and testable.
- Prerequisites: verified Phase 14 checkpoint and explicit `STATE.md` authorization.

## Phase checklist

- Quality dimensions affected: product architecture, MVVM, readability and prototype practicality.
- [ ] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [ ] Record focused and full pre-change behavior evidence.
- [ ] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [ ] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [ ] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [ ] Reach zero unexplained new analyzer or unused-artifact finding.
- [ ] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- `RootView`, `OnBoarding`, app entry/composition, persisted onboarding flag if approved, target device-family/orientation configuration and adaptive layouts.
- Explicitly out of scope: unrelated navigation redesign, account/profile system and unsupported-device promises.

## Ordered tasks

### P15-T01 — Record blocking product decisions

- Status: Pending.
- Required decisions: first main destination (Scan or Collection), whether onboarding repeats or persists, reset behavior, iPad support, supported orientations per device and minimum-device matrix.
- Red: none; no production edit before decisions.
- Acceptance: decisions entered in `DECISIONS.md` with compatibility and migration consequences.
- Stop: missing or contradictory decision blocks P15-T02.

### P15-T02 — Test and implement entry/onboarding behavior

- Status: Pending.
- Red: first launch, returning launch, completion, reset and interrupted onboarding tests.
- Green: smallest state/persistence implementation matching decision.
- Refactor: keep launch policy outside view rendering.
- Acceptance: deterministic UI tests and no accidental user-data coupling.

### P15-T03 — Set supported device family intentionally

- Status: Pending.
- Red: project/configuration check fails when actual device family differs from approved policy.
- Green: update target settings and documentation.
- Refactor: remove contradictory plist/project declarations only with build evidence.
- Acceptance: unsupported devices are not advertised; supported destinations build.

### P15-T04 — Resolve orientation and full-screen deprecation

- Status: Pending.
- Red: configuration/UI tests represent approved orientation behavior.
- Green: remove reliance on `UIRequiresFullScreen` only after replacement behavior passes.
- Refactor: one source of orientation truth.
- Acceptance: no new deprecation and no accidental rotation regression.

### P15-T05 — Verify adaptive layouts

- Status: Pending.
- Red: screenshot/layout tests cover selected compact/regular size classes, keyboard, safe areas and rotation.
- Green: smallest adaptive changes.
- Refactor: shared layout rules only where actual duplication exists.
- Acceptance: scan, overlays, chat and collection remain usable on every supported class.

### P15-T06 — Regression, device matrix and checkpoint request

- Status: Pending.
- Acceptance: project checks, full iOS/UI suite, Debug/Release builds and selected physical/simulator matrix pass.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, support matrix, migration/rollback notes.
- Recommended human commit: `feat: finalize entry and device support policy`.

## Rollback

Revert configuration and UI checkpoint together. Preserve onboarding data compatibility; never erase user data to reverse launch behavior.
