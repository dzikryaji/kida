# Phase 9 Tasks — Local safety and segmentation reliability

## Phase status

- Status: Technical work complete; awaiting human checkpoint.
- Closes: Gap A and Gap J.
- Goal: fix the known question-policy mismatch and activate the existing SAM-to-Vision fallback without changing public payloads or scan orchestration.
- Prerequisites: verified human Phase 8 checkpoint, recorded first hosted CI result, clean sequential lock, and `STATE.md` authorization for P9-T01.
- Dependency: none of Phases 10–17 may start until this phase has a verified checkpoint.

## Phase checklist

- Quality dimensions affected: product architecture, SOLID, readability and prototype practicality.
- [x] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [x] Record focused and full pre-change behavior evidence.
- [x] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [x] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [x] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [x] Reach zero unexplained new analyzer or unused-artifact finding.
- [x] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- Server question safety policy, `QuestionRetrievalService`, composition, API/contract tests and compatibility exports.
- iOS segmentation composition, `SAM2ObjectSegmenter`, `VisionObjectSegmenter`, scan-frame behavior and focused tests.
- Explicitly out of scope: Cloudflare, model/provider migration, voice, stickers, collection UI, device-family policy and localization.

## Ordered tasks

### P9-T01 — Unlock, inventory and baseline

- Status: Complete.
- Objective: prove Phase 8 closure and capture current behavior before gap work.
- Evidence: inspect `Refactoring/STATE.md`, Git status/worktrees, Phase 8 summary/checkpoint, hosted CI result, relevant symbols and tests.
- Red: none; this is a gate.
- Acceptance: one worktree, no competing task, clean accepted baseline, exact test/device commands recorded.
- Stop: any unverified Phase 8 checkpoint, unexplained change or parallel stream.

### P9-T02 — Separate question safety policy

- Status: Complete.
- Objective: allow safe short questions without weakening fact-snippet sanitation.
- Red: tests reject current behavior for `What can it hold?`; retain unsafe short/long rejection, cleanup, precedence and 160-character boundary.
- Green: add a question-specific domain policy and inject it into `QuestionRetrievalService`.
- Refactor: keep fact and question policies independently named and compatibility exports narrow.
- Acceptance: focused domain/service tests pass; no retrieval transport runs for unsafe input.

### P9-T03 — Prove retrieval API and fixture parity

- Status: Complete.
- Objective: preserve request/response contracts across compatibility and package entry points.
- Red: add API and shared-fixture round-trip coverage for accepted short questions and rejected unsafe questions.
- Green: make smallest composition/export changes required.
- Refactor: remove no compatibility path without two-source evidence.
- Acceptance: server contract, routing, policy parity and complete server suites pass.

### P9-T04 — Characterize segmentation cascade

- Status: Complete.
- Objective: freeze SAM success, failure, cancellation, target-point and center-fallback behavior.
- Red: add tests showing production composition still selects SAM alone and missing Vision invocation fails expected contract.
- Green: none until failure reason is recorded.
- Acceptance: failures prove missing production cascade, not fixture or target-membership errors.

### P9-T05 — Activate SAM-to-Vision composition

- Status: Complete.
- Objective: compose existing segmenters behind the current port.
- Green: inject `CascadingObjectSegmenter` or current hybrid in `AppDependencies`; do not move policy into `ScanViewModel`.
- Refactor: keep one fallback owner and preserve image-coordinate conventions.
- Acceptance: SAM success skips Vision; SAM failure calls Vision once with same target point; dual failure retains center placement.

### P9-T06 — Cancellation, performance and device proof

- Status: Complete.
- Objective: prevent stale fallback work and prove practical latency.
- Red: cancellation/stale-session tests fail before fallback cancellation is correct.
- Green: smallest cancellation propagation change.
- Refactor: retain actor/main-thread boundaries and no new warnings.
- Acceptance: focused tests, unsigned builds and physical-device SAM/Vision checks pass. Warm tap-to-placement budget: SAM path at most 3 seconds, Vision fallback at most 5 seconds, and cancellation visibly settles within 1 second; record three runs per path and use the slowest run.

### P9-T07 — Regression, gap review and checkpoint request

- Status: Complete; checkpoint pending.
- Objective: close Gap A/J with durable evidence.
- Acceptance: canonical server, repository-tool, iOS, build and relevant physical gates pass; summary records behavior, deviations, risks, rollback and next-phase recommendation.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, updated gap statuses and decision entries.
- Recommended human commit: `fix: close safety and segmentation fallback gaps`.

## Common validation

Run and record canonical commands from `TESTING.md`: repository tools/secret scan, server pytest with branch coverage, correctness Ruff, complete iOS scheme, unsigned Debug/Release builds, and physical checks for changed segmentation behavior.

## Rollback and closeout

Revert Phase 9 checkpoint as one unit. Do not hand-edit policy or composition backward. No Phase 10 authorization until human checkpoint verification.
