# Refactoring decisions

Record decisions that change direction, scope, contracts, persistence, supported behavior, or execution rules. Phase evidence may record observations that do not require a decision.

## D-0001 — Accept the current human-created documentation commit as the Phase 0 baseline

- Date: 2026-08-25
- Status: Accepted from repository evidence and the user's instruction to run Phase 0 on `current-main`
- Decision: Use `ba775da78666f2a188afe15837d7bd2d67b43cb9` (`docs: add architecture and sequential TDD refactoring plan`) as the reproducible Phase 0 baseline.
- Evidence: the commit author and committer are Dzikry Aji Santoso; the commit adds only `APP_ARCHITECTURE.md` and `REFACTORING_TDD_PLAN.md`; the starting tree was clean.
- Consequence: production source at the accepted baseline matches parent `ecd14bc1d1ba487acd361cbd82a2952e648b10d9`. Earlier audit observations from uncommitted app changes require revalidation and are not treated as committed behavior.
- Authorization boundary: this records an existing user-created commit. The executor did not create, amend, stage, or rewrite it.

## D-0002 — Accept Phase 0 sign-off and authorize Phase 1 preparation

- Date: 2026-08-25
- Status: Accepted
- Decision: Treat the user's instruction to run the next phase as review/sign-off of the Phase 0 summary, after verifying the requested human checkpoint.
- Evidence: commit `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49` has subject `chore: record phase 0 baseline verification`, is authored/committed by Dzikry Aji Santoso, and changes exactly the nine recommended documentation paths.
- Consequence: Phase 0 may be marked Complete. Phase 1 may be prepared only after carrying forward GAP-0-01 through GAP-0-05 and the Phase 0 inventory constraints.
- Authorization boundary: this authorizes sequential Phase 1 execution, not automatic staging or commits.

## D-0003 — Permit minimal Phase 1 substitution seams and stale-scan invalidation

- Date: 2026-08-25
- Status: Implemented pending human Phase 1 checkpoint
- Decision: Add capability-specific constructor-injected boundaries for HTTP, persistence, sticker, voice, clock, and phrase choice; retain the existing production concrete defaults. Add a scan-generation token because the required stale-result test exposes a cancellation race.
- Evidence: 21 iOS unit tests pass, including provider order/transport and duplicate, centroid, fallback, placement-reset, and stale-cancellation scan cases; unsigned build passes.
- Consequence: later phases may extract application/domain ownership behind these ports without first reopening concrete testability. Explicit cancellation can no longer allow a completed stale segmentation to reach placement.
- Simplicity boundary: no general dependency container, module split, or speculative provider hierarchy was added. The UI smoke launch can skip eager preparation through one scoped argument; ordinary launches keep eager preparation.

## D-0004 — Preserve known product gaps below refactoring priority during Phase 1

- Date: 2026-08-25
- Status: Accepted for carry-forward
- Decision: Characterize rather than fix the heuristic “a object” grammar, missing onboarding persistence, unwired hybrid segmentation fallback, remote-only sticker behavior, absent AVSpeech fallback, placeholder collection filtering, and other architecture-guide gaps during Phase 1.
- Evidence: shared fixtures preserve current server text; architecture reconciliation identified the onboarding documentation mismatch; `DEAD_CODE_AUDIT.md` distinguishes dormant fallback capability from confirmed dead code.
- Consequence: Phase 2 proceeds with pure domain extraction first. Gap corrections remain lower priority and require their own failing tests, explicit product intent where behavior is ambiguous, and documentation after change.

## D-0005 — Accept Phase 1 checkpoint and authorize Phase 2

- Date: 2026-08-28
- Status: Accepted
- Decision: Treat the user's instruction to run the next phase as Phase 1 review/sign-off after verifying human commit `38118d9d4a3c4f7fb328b67ebe8fe440a19c8623` (`test: establish client and server characterization harnesses`).
- Evidence: commit author/committer is Dzikry Aji Santoso; its 49-path scope matches the recommended Phase 1 checkpoint; branch `current-main`, clean index/tree, and one-worktree gate were verified.
- Consequence: Phase 1 is Complete. Phase 2 may execute strictly sequentially while retaining every open Phase 1 finding and lower-priority product gap.
- Authorization boundary: this authorizes Phase 2 implementation, not staging or committing by the executor.
