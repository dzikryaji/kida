# Phase 14 Tasks — Collection discovery

## Phase status

- Status: Pending; planning only.
- Closes: Gap D.
- Goal: add deterministic collection search and approved filtering without changing persistence ownership or deleting user data.
- Prerequisites: verified Phase 13 checkpoint and explicit `STATE.md` authorization.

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

- Collection view model/state, search UI, approved sort/filter controls, SwiftData query behavior and presentation tests.
- Explicitly out of scope: schema migration unless separately approved, cloud search, AI-generated filtering and redesign of saved-item details.

## Ordered tasks

### P14-T01 — Characterize collection state

- Status: Pending.
- Objective: freeze loading, empty, ordering, deletion, image lookup and restart behavior.
- Red: none until existing public behavior has coverage.
- Acceptance: tests use temporary stores/files and prove cleanup.

### P14-T02 — Define search/filter policy

- Status: Pending.
- Objective: record case, diacritic, whitespace, name/description matching, default sort and filter-persistence decisions.
- Red: policy tests encode approved examples and edge cases.
- Stop: maintainer decision required if filter categories or persistence materially change product behavior.

### P14-T03 — Implement search state and filtering

- Status: Pending.
- Green: smallest view-model/domain filtering change.
- Refactor: keep SwiftData and UI concerns separate; avoid duplicated normalization.
- Acceptance: query filters name/description, clear restores all items, empty result is distinct from empty collection.

### P14-T04 — Add collection controls and accessibility hooks

- Status: Pending.
- Red: presentation tests fail for opening search, entering/clearing query and selected sort/filter state.
- Green: add controls using existing design language.
- Refactor: declarative view composition; no persistence effects in view.
- Acceptance: keyboard, focus and VoiceOver identifiers support later accessibility phase.

### P14-T05 — Preserve persistence and deletion behavior

- Status: Pending.
- Red: restart, deletion while filtered, missing image, duplicate metadata and large collection tests.
- Green: smallest repository/query correction.
- Acceptance: no orphan image file, deleted item resurrection or schema incompatibility.

### P14-T06 — Regression, device proof and checkpoint request

- Status: Pending.
- Acceptance: focused collection/persistence tests, full iOS suite/builds and physical collection journey pass.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, approved search/filter decisions and rollback notes.
- Recommended human commit: `feat: add collection search and filtering`.

## Rollback

Revert presentation/filter checkpoint without altering SwiftData schema or deleting stored images. If migration becomes necessary, stop and create separately approved migration/backup plan.
