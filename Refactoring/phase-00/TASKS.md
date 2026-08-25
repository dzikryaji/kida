# Phase 0 — Stabilize and capture the baseline

Goal: make the current iOS and server state reproducible before changing architecture.

## Phase status

- [ ] Not started
- [ ] In progress
- [x] Validation in progress
- [ ] Complete
- [ ] Blocked (reason recorded)

## Inputs and preflight

- [x] Read `REFACTORING_TDD_PLAN.md`, including global rules, templates, and Phase 0.
- [x] Create and validate `Refactoring/STATE.md`.
- [x] Confirm exactly one active phase and no task from another phase is active.
- [x] Confirm no previous phase is required for Phase 0.
- [x] Inspect branch, clean working tree, worktree count, baseline SHA, and recent commits.
- [x] Confirm no unknown/unrelated changes will be overwritten.
- [x] Verify the candidate human-created baseline commit and intended scope.
- [x] Run and record the required baseline checks and unsigned build.
- [x] Inspect actual Phase 0 files, dependencies, risks, contracts, persistence, and device-only behavior.

## Ordered task index

| Order | Task | Outcome | Status |
|---:|---|---|---|
| 1 | P0-T01 | Establish execution records and the single-task lock | Complete |
| 2 | P0-T02 | Verify the accepted baseline commit and working-tree scope | Complete |
| 3 | P0-T03 | Capture toolchain versions, server baseline, and unsigned iOS build | Complete |
| 4 | P0-T04 | Audit secret tracking and canonical Xcode project identity | Complete |
| 5 | P0-T05 | Record a read-only dead-code/resource/config/script/dependency inventory | Complete |
| 6 | P0-T06 | Validate exit criteria, write summary/gap review, and recommend checkpoint | Complete |

Tasks must execute in this order. Only the row matching `STATE.md` may be `In progress`.

## P0-T01 — Establish execution records and lock

Status: Complete

### Objective

Create the mandatory Phase 0 control documents and establish one authoritative phase/task lock.

### Scope and invariants

- Allowed: `Refactoring/README.md`, `STATE.md`, `DECISIONS.md`, and `phase-00/*` execution records.
- Out of scope: production/test code, build configuration, dependencies, assets, cleanup, staging, and commits.
- Preserve all app/server behavior and public/persistence contracts.

### Verification checklist

- [x] Starting Git status is clean and SHA is recorded.
- [x] Exactly one worktree and no competing active task were found.
- [x] Phase 0 was expanded into bounded, ordered tasks.
- [x] No production or test file changed.
- [x] `git diff --check` passes after record creation.
- [x] State transitions to P0-T02 only after this task is complete.

### Completion evidence

- Evidence: `phase-00/EVIDENCE.md#p0-t01--establish-execution-records-and-lock`
- Commit checkpoint: Not yet; include records in the Phase 0 documentation checkpoint.
- Clarifications/pauses: None.
- Rollback: remove only the new `Refactoring/` records before another task starts.

## P0-T02 — Verify accepted baseline commit and scope

Status: Complete

### Objective

Prove that the current user-created commit is a reproducible, intentional Phase 0 baseline and that no unknown changes are mixed into it.

### Dependencies and scope

- Depends on: P0-T01.
- Allowed: read-only Git inspection and Phase 0 records.
- Out of scope: history rewriting, staging, commits, or altering baseline source.

### Checklist

- [x] Activate only after P0-T01 completes and re-check branch/worktrees/status.
- [x] Inspect author, committer, subject, parent, changed paths, and diff summary.
- [x] Verify `APP_ARCHITECTURE.md` and `REFACTORING_TDD_PLAN.md` are present in the commit.
- [x] Confirm current tree is clean except intentional Phase 0 records.
- [x] Record whether the candidate satisfies the required human-created Phase 0 baseline commit.
- [x] Record exact SHA/subject and update `STATE.md`.

### Acceptance and rollback

- Acceptance: baseline scope is documented, authored by the human maintainer, and no unknown app changes are present.
- Verification: Git plumbing/log commands plus status; no runtime test required.
- Commit checkpoint: candidate commit is verified, never created by the executor.
- Rollback: documentation-only record edits can be reverted without changing Git history.

## P0-T03 — Capture toolchain and executable baseline

Status: Complete

### Objective

Record tool versions, run the existing server safety baseline, and prove the current iOS app can complete an unsigned generic-device build.

### Dependencies and scope

- Depends on: P0-T02.
- Allowed: read-only tool discovery, existing tests, Xcode build outputs outside tracked source, and Phase 0 evidence.
- Out of scope: installing packages, changing schemes/settings/dependencies, fixing failures, or production edits.

### Checklist

- [x] Re-check state/Git/worktrees and activate only this task.
- [x] Record Xcode, Swift, macOS, and Python versions.
- [x] Discover the canonical Xcode scheme and available destinations.
- [x] Run `Server/test_safety_policy.py` using the available system interpreter without live services.
- [x] Run the documented unsigned generic iOS device build with a derived-data path outside the repository.
- [x] Record exact commands, exit codes, warnings/failures, SDK, and environment constraints.
- [x] Classify missing tools/dependencies as Phase 1 tooling gaps instead of installing them silently.

### Acceptance and rollback

- Acceptance: unsigned build succeeds; server baseline result and tool constraints are reproducibly documented.
- Device/network note: camera, AR, ASR, TTS, models, and external providers are explicitly not exercised.
- Commit checkpoint: Not yet unless a standalone build/tooling record becomes useful.
- Rollback: remove generated derived data and Phase 0 record changes only; production is untouched.

## P0-T04 — Audit secret tracking and canonical project identity

Status: Complete

### Objective

Prove local secrets are ignored/untracked and identify the single canonical Xcode project without deleting local state.

### Dependencies and scope

- Depends on: P0-T03.
- Allowed: `.gitignore`, Git index/history checks, project metadata comparison, and Phase 0 records.
- Out of scope: reading secret values, printing `.env` contents, deleting `Kida 2.xcodeproj`, or editing project files.

### Checklist

- [x] Re-check state/Git/worktrees and activate only this task.
- [x] Verify `Supporting/Secrets.xcconfig`, `Server/.env*`, and `Server/secrets.env` are ignored and untracked.
- [x] Search Git paths/history for prohibited secret filenames without displaying values.
- [x] Verify the safe example configurations are tracked.
- [x] Confirm the tracked canonical project path and compare any ignored case/copy variant structurally.
- [x] Classify `Kida 2.xcodeproj` as disposable local state; do not remove it in Phase 0.

### Acceptance and rollback

- Acceptance: no local secret file is tracked/introduced, and canonical project identity is evidenced.
- Commit checkpoint: Not yet; documentation-only evidence.
- Rollback: revert only Phase 0 records.

## P0-T05 — Create read-only dead-code and repository inventory

Status: Complete

### Objective

Create the initial candidate inventory needed for later characterization and dead-code work without deleting or modifying candidates.

### Dependencies and scope

- Depends on: P0-T04.
- Allowed: read-only source/project/reference searches, file metrics, target/resource/config/script/dependency inventory, and Phase 0 records.
- Out of scope: analyzer installation, code/resource/config/dependency deletion, allowlisting without evidence, or behavior changes.

### Checklist

- [x] Re-check state/Git/worktrees and activate only this task.
- [x] Inventory Swift and Python source files, scripts, dependency manifests, resources/models/assets, plist/xcconfig key classes, routes, and tests.
- [x] Record duplicate/legacy implementation candidates and large multi-responsibility hotspots.
- [x] Check production/test/project/script/document references for each initial candidate.
- [x] Mark dynamic-use and device-only uncertainty explicitly.
- [x] Classify every finding as candidate only; defer removal until tests and multiple evidence sources exist.
- [x] Record analyzer/tooling recommendations for the later dead-code phase.

### Acceptance and rollback

- Acceptance: the initial inventory covers all required artifact categories and contains no deletion claims based on one search.
- Commit checkpoint: Recommended with the final Phase 0 records.
- Rollback: revert only Phase 0 records; no candidate is modified.

## P0-T06 — Validate and close Phase 0

Status: Complete

### Objective

Validate the Phase 0 exit gate, create the mandatory summary and plan-gap review, and prepare human review without starting Phase 1.

### Dependencies and scope

- Depends on: P0-T01 through P0-T05 complete.
- Allowed: Phase 0 records and evidence-based documentation corrections if required.
- Out of scope: Phase 1 task expansion, test infrastructure changes, refactoring, staging, and commits.

### Checklist

- [x] Re-check state/Git/worktrees and activate only this task.
- [x] Verify every prior Phase 0 task and evidence link.
- [x] Run final Git/status/diff/secret/build gate checks required by Phase 0.
- [x] Write `phase-00/SUMMARY.md` using the mandatory template.
- [x] Record gaps and recommendations for Phase 1 without creating Phase 1 tasks.
- [x] Record score movement only when supported by evidence.
- [x] Recommend exact human commit scope/message; do not stage or commit.
- [x] Leave Phase 0 in Validation until required human review/sign-off conditions are satisfied.

### Acceptance and rollback

- Acceptance: exit-gate evidence is complete, summary exists, commit requirement is evidenced, and Phase 1 remains inactive.
- Recommended message: `chore: record phase 0 baseline verification`.
- Rollback: revert Phase 0 execution records; baseline commit remains untouched.

## Phase validation and closeout

- [x] P0-T01 through P0-T06 meet their executor-owned completion criteria.
- [x] Working tree is intentionally documented and contains no production/test changes.
- [x] Human-created baseline `ba775da` is reproducible and recorded.
- [x] Unsigned generic-device build succeeds using canonical `kida.xcodeproj`.
- [x] Prohibited local secret filenames are ignored and untracked.
- [x] Initial dead-code/resource/config/script/dependency inventory exists; nothing was deleted.
- [x] Gaps have evidence, dispositions, and Phase 1 recommendations.
- [x] Summary and plan-versus-reality review exist.
- [x] No task or phase ran in parallel.
- [x] Executor did not stage or commit.
- [ ] Human reviews/signs off the Phase 0 evidence and summary.
- [ ] User creates the recommended durable Phase 0 execution-record commit and its actual scope/SHA is verified, or explicitly decides how the intentional uncommitted records will be preserved.
- [ ] Phase 0 is marked Complete and inactive. Phase 1 must not start before these remaining items pass.
