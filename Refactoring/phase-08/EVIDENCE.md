# Phase 8 Evidence — Folder migration, documentation, and quality gates

## P8-T01 — Checkpoint, plan, inventory, and baseline

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P8-T01 is the only active task; no other worktree or recorded implementation stream exists.
- Phase 7 checkpoint: `8c2d57ac5f8823d81493ca2ad9ea152dd769b7dd`, subject `refactor: remove confirmed unused code and resources`, authored and committed by Dzikry Aji Santoso.
- Repository preflight: branch `current-main`; index/tree clean before Phase 8 records; exactly one worktree.
- Scope check: checkpoint contains the expected Phase 7 cleanup, analyzer/audit records, architecture snapshot, and no unrelated capability.
- Previous findings carried forward: archived Periphery limitation, Swift 6 warnings, stale integration docs, absent CI, dynamic-use allowlists, and lower-priority product gaps.
- Folder inventory: `FOLDER_MIGRATION.md` maps every production/test capability. The project uses filesystem-synchronized roots for app, unit tests, UI tests, and shared contracts, so nested moves retain target membership.
- Server baseline: first sandboxed run failed only because 28 HTTP tests could not bind `127.0.0.1`; approved rerun passed 192/192 in 14.55 seconds with 87% branch-aware package coverage.
- iOS baseline: complete scheme passed 145 Swift Testing cases and two UI journeys on the iPhone 17 Pro simulator with parallel testing disabled.
- Build baseline: unsigned generic-iOS Debug and Release builds passed.
- Warning baseline: existing `UIRequiresFullScreen`, SAM/Vision Swift-concurrency, no-AppIntents, simulator/LLDB, and provisioning-profile diagnostics remain. No Phase 8 warning exists yet.
- Repository/secret baseline: index remained empty; tracked-secret inspection is restricted to tracked paths and found no committed secret file. Exact automated scanner behavior is deferred to P8-T10 TDD.

P8-T01 passed. P8-T02 is the sole next legal task.

## P8-T02 — App entry and domain ports

- Status: Complete.
- Sequential lock: ran only after P8-T01 and without another task/worktree.
- Moves: seven app/composition files moved under `Kida/App`; four standalone dependency contracts moved under `Kida/Domain/Ports`. No declaration, API, project file, or behavior changed.
- Filesystem-synchronized membership proof: post-move compiler discovered all moved files under their new paths without a project-file edit.
- Validation: unsigned generic-iOS Debug build passed; complete 145-case `KidaTests` unit target passed.

P8-T02 passed. P8-T03 is the sole next legal task.

## P8-T03 — Scan feature ownership

- Status: Complete.
- Sequential lock: ran only after P8-T02.
- Moves: scan view/view model/state, seven scan coordinators/helpers, conversation coordinator, collection-saving use case, timing ports, and two confirmation components moved under `Features/Scan`.
- Behavior: file contents, public/internal symbol names, state machine, dependencies, and resource contracts were unchanged.
- Validation: immediate unsigned Debug build passed; complete 145-case unit target passed.

P8-T03 passed. P8-T04 is the sole next legal task.

## P8-T04 — Collection feature ownership

- Status: Complete.
- Sequential lock: ran only after P8-T03.
- Move: `CollectionViewModel.swift` joined existing collection view, scene, and components under `Features/Collection`; no code changed.
- Validation: immediate unsigned Debug build and complete 145-case unit target passed.

## P8-T05 — AR and segmentation infrastructure

- Status: Complete.
- Sequential lock: ran only after P8-T04.
- Moves: AR view/placement/scene/factory files moved under `Infrastructure/AR`; SAM 2 and Vision implementations moved under `Infrastructure/Segmentation`. `ScanPlacementCoordinator` moved with its sole production consumer, eliminating an infrastructure-to-feature folder dependency.
- Behavior: no source content or runtime resource moved in this task.
- Validation: immediate unsigned Debug build and complete 145-case unit target passed.

P8-T05 passed. P8-T06 is the sole next legal task.

## P8-T06 — Remaining production ownership and resources

- Status: Complete.
- Sequential lock: ran only after P8-T05.
- Code moves: remaining conversation, intelligence, audio, networking, sticker, diagnostics, model, and persistence-adjacent files moved into the capability map. Legacy generic folders were removed after becoming empty.
- Resource moves: asset catalog, eight USDZ files, and three Core ML packages moved under `Resources` using filesystem operations because patch tooling cannot represent binary moves. Runtime names and contents did not change.
- Validation: immediate unsigned Debug build passed after code moves and again after resource moves; built app contains `Assets.car`, all eight original USDZ names, and all three compiled SAM model names; complete 145-case unit target passed.

P8-T06 passed. P8-T07 is the sole next legal task.

## P8-T07 — Mirrored iOS tests

- Status: Complete.
- Sequential lock: ran only after P8-T06.
- Moves: all 38 Swift unit-test/support files moved into `App`, `Domain`, `Features`, `Infrastructure`, `Contract`, or `TestSupport`; filenames and assertions stayed unchanged.
- Validation: complete scheme exited 0 after move; 145 Swift Testing cases remained discovered and passed. UI target remained part of the successful scheme invocation.

## P8-T08 — Current project and integration documentation

- Status: Complete.
- Sequential lock: ran only after P8-T07.
- Replaced stale exploration and unwired-branch text in root README and integration notes with current composition, configuration, explicit fallback gaps, security boundary, and repository navigation.
- Updated testing guide to current 192-server/145-Swift/two-UI baseline, branch coverage, Ruff, tracked-secret, and Debug/Release build gates.
- Replaced server guide with current package routes, five dependency profiles, launchers, configuration, sticker fallback truth, verification, and prototype/production boundary.
- Explicit correction: prior docs claimed live SAM-to-Vision, Apple TTS, and on-device sticker fallback. Current code proves all three remain unwired known gaps.

P8-T08 passed. P8-T09 is the sole next legal task.

## P8-T09 — Contributor execution rules

- Status: Complete.
- Sequential lock: ran only after P8-T08.
- Added `CONTRIBUTING.md` with client/server boundaries, Red-Green-Refactor, complete/device gates, sequential phase/task lock, clarification procedure, two-source dead-code proof, secret safety, documentation parity, and human-only staging/commit policy.

P8-T09 passed. P8-T10 is the sole next legal task.

## P8-T10 — Tracked-secret scanner and CI

- Status: Complete.
- Sequential lock: ran only after P8-T09.
- Scanner Red: importing the not-yet-created scanner failed with `ModuleNotFoundError` after tests were added first.
- Scanner Green: provider-shaped credential tests, safe-template tests, duplicate-line handling, and Git candidate filtering pass. Candidate discovery uses `git ls-files --cached --others --exclude-standard`, so ignored local secret files are not opened.
- Simulator-selector Red: importing the absent selector failed before its implementation existed.
- Simulator-selector Green: three selection tests pass; the tool chooses an available iPhone on the newest installed runtime meeting iOS 26.5. An approved CoreSimulator invocation selected the installed test simulator successfully.
- CI: `.github/workflows/quality.yml` runs repository-tool tests, tracked-secret scan, correctness-focused Ruff rules, 192 server tests with branch coverage floor 80%, the complete iOS unit/UI scheme, and unsigned Debug/Release device builds. It creates only an empty ignored configuration from the committed example.
- Reproducibility correction: Ruff was added to `Server/requirements-dev.txt`. Broad default Ruff policy produced 76 pre-existing style/modernization findings, so the mandatory gate is explicitly scoped to correctness rules `E4`, `E7`, `E9`, and `F`; one genuine multiple-import finding was corrected.
- Validation: workflow YAML parsed; seven repository-tool tests passed; scanner passed; selected Ruff rules passed; exact CI server command passed 192 tests with 87% branch-aware package coverage.

P8-T10 passed. P8-T11 is the sole next legal task.

## P8-T11 — Full regression, ownership audit, and scorecard

- Status: Complete.
- Sequential lock: ran only after P8-T10; one worktree and empty index remained verified.
- Server: exact CI command passed 192 tests with 87% branch-aware package coverage; correctness-focused Ruff passed.
- iOS scheme: Xcode result is `Passed`, with 147 declared tests (145 Swift and two UI), zero failures, zero skips, and zero expected failures on iPhone 17 Pro / iOS 26.5.
- Builds: unsigned generic-device Debug and Release builds both exited 0.
- Static/repository gates: project plist lint, workflow YAML parse, seven repository-tool tests, tracked-secret scan, whitespace check, clean index, ignored-tracked check, and single-worktree lock passed.
- Warnings: carried `UIRequiresFullScreen`, SAM/Vision Swift-concurrency, logger isolation, run-destination, and LLDB-store diagnostics remain visible. No path-migration or P8 tool warning was introduced.
- Physical-device decision: no new run required. All production/resource changes are mechanical paths, built-bundle model/USDZ names and target membership were verified, and no device-dependent behavior changed; the prior user-confirmed physical checklist remains applicable.
- Ownership: `OWNERSHIP_AUDIT.md` maps every capability and confirms zero unclassified confirmed-unused artifact. New tool functions are tested and invoked by CI; Ruff is both installed and invoked.
- Hotspots: 75/83 Swift files (90.4%) and all 30 package Python files meet the 300-line soft limit. Eight cohesive Swift exceptions are explicitly assessed; none spans the entire app.
- Scorecard: product architecture 9.3, folder organization 9.7, MVVM 9.0, SOLID 9.4, readability 9.5, prototype practicality 9.3.

P8-T11 passed. P8-T12 is the sole next legal task.

## P8-T12 — Architecture snapshot, phase summary, and checkpoint request

- Date: 2026-09-09.
- Status: Technical work complete; awaiting human-created Phase 8 checkpoint.
- Sequential lock: P8-T12 began only after P8-T11. P8-T01 through P8-T12 ran in order with no parallel phase, task, agent, worktree, or repository implementation stream.
- Architecture: `APP_ARCHITECTURE.md` was re-read and updated for the capability tree, dependency direction, pattern use, CI/tools, scorecard, known-gap truth, verification, and replication procedure. This is explicitly an interim Phase 8 snapshot, not `FINAL-T01`.
- Documentation parity: root/project, integration, server, testing, contributor, ownership, scorecard, task, evidence, decision, and summary records agree on runtime providers, unwired fallbacks, verification commands, and checkpoint state.
- Gap review: stale documentation and missing CI definition are closed. Product Gaps A–J remain below completed structural work and require isolated future TDD or an explicit owner/reason disposition before final reconciliation.
- Unused-code review: Phase 7 analyzer evidence remains applicable because production changes were mechanical moves; Phase 8 added only tested/CI-invoked tools and one CI-invoked Ruff dependency. Fresh ownership and full regression gates find zero unclassified confirmed-unused artifact.
- Security: scanner discovery is Git-bounded and never opened ignored local configuration. Previously exposed credentials remain a maintainer rotation action and are not reproduced.
- Commit boundary: index is empty; Codex did not stage or commit. Recommended human message: `chore: finish folder migration, docs and CI`.

P8-T12 technical work passed. Await the human Phase 8 checkpoint; do not start a gap task or `FINAL-T01` yet.
