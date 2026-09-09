# Phase 8 Tasks — Folder migration, documentation, and quality gates

## Phase status

- Status: Technical work complete; awaiting human checkpoint
- Goal: align physical ownership with established responsibilities, mirror tests, replace stale guidance, add reproducible CI/secret gates, and prove every requested quality dimension remains at least 8/10.
- Active task: None. P8-T12 technical work passed; human checkpoint pending.
- Previous-phase gate: human checkpoint `8c2d57a` (`refactor: remove confirmed unused code and resources`) verified from a clean tree and single worktree.
- Execution: tasks run only in listed order. No phase, task, agent, worktree, or repository implementation stream may run in parallel.

## Phase checklist

### Prerequisites and lock

- [x] Verify Phase 7 checkpoint identity, scope, author/committer, branch, clean index/tree, and single worktree.
- [x] Record fresh server, iOS test, unsigned build, warning, repository, and tracked-secret baselines.
- [x] Confirm filesystem-synchronized Xcode ownership and map every production/test file to its target folder before moving anything.

### Scope

- In scope: mechanical iOS source/resource moves; mirrored iOS test folders; current README, testing, integration, contributor, architecture, CI, and secret-scanning guidance; final Phase 8 scorecard.
- Server package structure remains unchanged unless a failing gate exposes a Phase 8 documentation/CI defect. Phase 6 already established its target boundaries.
- Known product gaps remain lower priority and are not implemented in Phase 8.
- Explicitly out of scope: behavior changes, new product capabilities, Swift 6 migration, deployment hardening, dependency upgrades, and accepted known-gap implementation.

### Rules and stop conditions

- Every source/resource move is mechanical: no behavior or API change in same task.
- Build after every move group. Run focused tests when ownership changed, then complete regression at closeout.
- Preserve filename and symbol names unless a separate naming task proves a mismatch. Folder migration cannot hide renames.
- Stop on target-membership ambiguity, unexpected compile/test behavior, runtime resource-name change, contract change, or competing repository work.
- CI must call reproducible documented commands and scan only tracked content. Never read ignored secret files.
- Never stage or commit. Recommend exact human checkpoint after technical completion.

## Sequential task checklist

### P8-T01 — Verify checkpoint, expand plan, inventory, and baseline

- Status: Complete
- Objective: unlock Phase 8 from verified Phase 7 state and establish evidence before moves.
- [x] Verify checkpoint and sequential lock.
- [x] Inventory current/target source, resource, and test ownership.
- [x] Run baseline server tests/coverage, complete iOS scheme, unsigned Debug/Release builds, warning scan, repository hygiene, and tracked-secret scan.
- Acceptance: green baseline, complete move map, no unexplained state, no production move.

### P8-T02 — Move app entry and domain ports

- Status: Complete
- Objective: place composition/entry files under `App/` and dependency contracts under `Domain/Ports/`.
- Red/characterization: current composition and provider-seam tests remain behavior contracts.
- Green: move files without symbol edits, then build and run focused composition/provider tests.
- Acceptance: runtime composition unchanged; old owning folders contain no moved file.

### P8-T03 — Consolidate Scan feature ownership

- Status: Complete
- Objective: colocate scan views, view model/state, coordinators, save use case, and presentation components under `Features/Scan/`.
- Green: move only; build after view/state, orchestration, and component groups.
- Acceptance: focused scan, conversation, saving, and presentation suites pass.

### P8-T04 — Consolidate Collection feature ownership

- Status: Complete
- Objective: colocate collection view, scene, and view model under `Features/Collection/`.
- Green: move only; run collection/persistence tests and build.
- Acceptance: collection behavior and SwiftData contracts unchanged.

### P8-T05 — Consolidate AR and segmentation infrastructure

- Status: Complete
- Objective: place AR runtime types under `Infrastructure/AR/` and segmenters/timing under `Infrastructure/Segmentation/`.
- Green: move in separate AR and segmentation groups, building after each.
- Acceptance: AR/segmentation focused tests and unsigned build pass; resource names unchanged.

### P8-T06 — Consolidate intelligence, conversation, audio, sticker, networking, persistence, and resources

- Status: Complete
- Objective: finish production folder ownership using established responsibilities.
- Green: move one capability group at a time and build after each.
- Acceptance: every production Swift/resource file has one discoverable owner; focused provider, voice, persistence, image, and contract tests pass.

### P8-T07 — Mirror iOS test folders

- Status: Complete
- Objective: organize tests as `App`, `Domain`, `Features`, `Infrastructure`, `Contract`, and `TestSupport` without changing assertions.
- Green: move one test capability group at a time; run complete unit/UI suite after all groups.
- Acceptance: every test file maps to production capability or explicit test support; discovery count does not fall.

### P8-T08 — Replace stale project and integration documentation

- Status: Complete
- Objective: make `README.md`, `TESTING.md`, `INTEGRATION_NOTES.md`, and `Server/README.md` match current runtime/configuration.
- Acceptance: no historical staged/unwired/fallback claim is presented as current behavior; all commands and paths resolve.

### P8-T09 — Add contributor execution rules

- Status: Complete
- Objective: add `CONTRIBUTING.md` with repository setup, architecture boundaries, TDD, sequential-plan, secrets, dead-code, documentation, and human-only commit rules.
- Acceptance: contributor can choose safe next action without reading phase history.

### P8-T10 — Add tracked-secret scanner and CI through TDD

- Status: Complete
- Objective: provide deterministic server, iOS unit/UI/build, lint, and tracked-secret CI gates.
- Red: scanner unit tests prove provider-shaped secrets fail and placeholders/examples pass before CI wiring.
- Green: implement smallest tracked-file scanner and workflow jobs invoking documented gates.
- Refactor: centralize commands only where it reduces drift; do not create a second build system.
- Acceptance: scanner tests and clean repository scan pass; workflow syntax and command parity verified.

### P8-T11 — Full regression, ownership audit, and scorecard

- Status: Complete
- Objective: prove folder migration and quality gates preserved behavior and meet all six 8/10 criteria.
- Acceptance: complete server/coverage, iOS unit/UI, Debug/Release builds, static/hygiene/secret gates pass; no active-file ambiguity or confirmed unused artifact.

### P8-T12 — Architecture snapshot, phase summary, and checkpoint request

- Status: Technical work complete; awaiting human checkpoint
- Objective: re-read and update `APP_ARCHITECTURE.md` for post-Phase 8 truth, record deviations/gaps, and close technical Phase 8.
- Acceptance: Phase 8 snapshot matches repository, but remains explicitly distinct from mandatory initiative-final reconciliation after gap disposition.
- Final recommended commit: `chore: finish folder migration, docs and CI`.

## Phase exit checklist

- [x] P8-T01 through P8-T12 completed strictly in order.
- [x] Target production and test structures match real responsibilities.
- [x] Documentation matches runtime behavior and reproducible commands.
- [x] CI covers unsigned iOS build, iOS unit/UI tests, server tests/coverage, Python lint, and tracked-secret scanning.
- [x] All six quality dimensions meet observable 8/10 criteria.
- [x] No production ambiguity about active files; zero confirmed-unused artifact remains.
- [x] Architecture snapshot, scorecard, gap review, rollback, and next-phase guidance complete.
- [ ] At least one human-created Phase 8 commit is verified.

## Commit policy

Codex never stages or commits. Phase-level suggested human message: `chore: finish folder migration, docs and CI`.
