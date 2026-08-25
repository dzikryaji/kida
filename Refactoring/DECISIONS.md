# Refactoring decisions

Record decisions that change direction, scope, contracts, persistence, supported behavior, or execution rules. Phase evidence may record observations that do not require a decision.

## D-0001 — Accept the current human-created documentation commit as the Phase 0 baseline

- Date: 2026-08-25
- Status: Accepted from repository evidence and the user's instruction to run Phase 0 on `current-main`
- Decision: Use `ba775da78666f2a188afe15837d7bd2d67b43cb9` (`docs: add architecture and sequential TDD refactoring plan`) as the reproducible Phase 0 baseline.
- Evidence: the commit author and committer are Dzikry Aji Santoso; the commit adds only `APP_ARCHITECTURE.md` and `REFACTORING_TDD_PLAN.md`; the starting tree was clean.
- Consequence: production source at the accepted baseline matches parent `ecd14bc1d1ba487acd361cbd82a2952e648b10d9`. Earlier audit observations from uncommitted app changes require revalidation and are not treated as committed behavior.
- Authorization boundary: this records an existing user-created commit. The executor did not create, amend, stage, or rewrite it.
