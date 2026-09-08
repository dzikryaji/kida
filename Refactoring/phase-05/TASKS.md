# Phase 5 Tasks — Refactor AR and presentation structure

## Phase status

- Status: Complete
- Goal: make SwiftUI and RealityKit ownership obvious, establish one canonical face/bubble production path, and make feature views primarily compose named components without changing visible behavior.
- Active task: None; all Phase 5 tasks and the human checkpoint are complete.
- Previous-phase gate: Phase 4 complete; human checkpoint `56ca018` and physical-device checklist verified.
- Execution: every task runs in listed order. No task, phase, agent, worktree, or repository implementation stream may run in parallel.

## Phase checklist

### Prerequisites and lock

- [x] Verify Phase 4 checkpoint provenance, physical evidence, expected follow-up documentation diff, empty index, one worktree, and no competing execution record.
- [x] Establish reproducible server, complete iOS scheme, unsigned build, warning, and physical-device baselines.
- [x] Inventory `ScanView`, `ARViewContainer`, `CharacterSceneController`, active/alternate face and bubble factories, assets, typealiases, components, view state, repositories, accessibility identifiers, and callers.
- [x] Map every Phase 4 finding and Phase 5 responsibility to exactly one ordered task or later owner.

### Scope

- In scope: canonical face/bubble factory ownership; scene integration required by that consolidation; `ScanView` component extraction; critical accessibility identifiers/UI journeys; collection presentation components and repository boundary; focused tests and physical AR validation.
- Regression-only server scope: preserve every Phase 3/4 route, payload, provider, policy, configuration, and optional-dependency behavior.
- Explicitly out of scope: Python modularization (Phase 6); repository-wide dead-code/assets/config/dependency audit (Phase 7); broad folder migration/CI (Phase 8); lower-priority product gaps unless they block characterized Phase 5 work.
- Preserve: entity names, USDZ mappings, transforms/scales, billboard behavior, expression/accessory mapping, bubble geometry/timing, scan center/centroid coordinates, typed scan state, stale cancellation, navigation, tab visibility, confirmation/save behavior, collection schema/files, accessibility semantics, provider order, routes, fixtures, and environment variables.

### Risks and stop conditions

- Stop if another phase/task/worktree becomes active, the index contains unexplained staged work, or Git state conflicts with `STATE.md`.
- Stop and ask the user before changing visible layout, product wording, gesture behavior, scan eligibility, AR transforms, animation timing, asset choice, persistence behavior, or accessibility meaning without an existing contract.
- Do not remove an alternate factory/file/typealias from search absence alone; require reference/build membership plus compile/tests and physical visual evidence where applicable.
- Keep local ephemeral presentation state in views; workflow state remains in `ScanViewModel`/application collaborators.
- No generalized design system, coordinator framework, service locator, or speculative abstraction.
- Never stage or commit. Recommend a human checkpoint only after the technical exit gate.

### Validation commands

- Server: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q`
- Complete iOS scheme: `xcodebuild test -quiet -project kida.xcodeproj -scheme Kida -destination 'platform=iOS Simulator,id=78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A' -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO`
- Focused unit/UI target: same command with `-only-testing:KidaTests/<Suite>` or `-only-testing:KidaUITests/KidaLaunchNavigationTests`.
- Unsigned build: `xcodebuild -quiet -project kida.xcodeproj -scheme Kida -configuration Debug -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/KidaPhase5BuildDerivedData CODE_SIGNING_ALLOWED=NO build`
- Signed device smoke: command-line test signing only; install/launch current build and verify face, expression, accessory, bubble, scan/chat/save journey without changing tracked production identity.
- Repository: `git diff --check`; empty index; one worktree; no PBX-only reorder or patch artifact.

## Sequential task checklist

### P5-T01 — Verify checkpoint, baseline, findings, and ownership

- Status: Complete
- Objective: establish the immutable Phase 4 behavior baseline and complete AR/presentation ownership map before production edits.
- Prerequisites: D-0013 accepted; expected documentation-only follow-up diff; empty index; one-worktree lock.
- [x] Verify checkpoint SHA, author/committer/message/scope and the user-confirmed physical checklist.
- [x] Verify every current worktree change is an intended Phase 4-close/Phase 5-start record; stop on unrelated work.
- [x] Run server, complete iOS scheme, unsigned build, warning comparison, repository gate, and device availability inventory.
- [x] Measure file sizes and inventory `ScanView` view state, computed builders, subviews, closures, repository construction, and call sites.
- [x] Inventory active/alternate face and bubble declarations, typealiases, unique behavior, target membership, entity-name/resource contracts, and all dynamic string lookups.
- [x] Inventory `ARViewContainer` and `CharacterSceneController` responsibilities/callers plus current coordinate, accessory, expression, bubble and visual-device tests.
- [x] Inventory collection components, repository construction, accessibility identifiers, UI-test coverage, and carried known gaps.
- [x] Assign every finding to exactly one P5 task or later phase; record ambiguity without changing production.
- Acceptance: reproducible green baseline, complete ownership/finding map, and no unmapped Phase 5 responsibility.
- Artifacts: `EVIDENCE.md`; `STATE.md` remains P5-T01 until every item passes.
- Stop: unexplained baseline failure, ambiguous production path, unrelated change, or missing physical-device prerequisite for a proposed later deletion.
- Rollback: documentation-only P5-T01 changes can be reverted as one task-local batch.

### P5-T02 — Characterize canonical AR visual contracts

- Status: Complete
- Objective: protect active and potentially unique alternate-factory behavior before choosing canonical owners.
- Red/characterization: add focused tests for entity names/hierarchy, face-part transforms, expression changes, accessory mapping/transforms, bubble text/geometry/material, billboard ownership, replacement generation, cleanup, and coordinate forwarding. Existing behavior assertions may pass immediately; any new canonical API remains Red until its owning task.
- Refactor: centralize test fixtures only; do not move production behavior.
- Acceptance: every visual/resource contract needed to distinguish active from historical code is executable or explicitly physical-only with a checklist.

### P5-T03 — Introduce canonical CharacterFaceFactory

- Status: Complete
- Objective: give face assembly, expressions, blinking, and accessory construction one named owner.
- Red: prove canonical factory API is absent and cover neutral/final replacement, stable names, asset mappings, transforms, cache/preload, generation/cancellation, and failure fallback.
- Green: extract only active face/accessory behavior from `CharacterEntityFactory` into `CharacterFaceFactory` and inject it into scene composition.
- Refactor: remove migrated implementation from the old container only after focused/full tests pass.
- Acceptance: one live face/accessory implementation; no visual contract change; alternate unique behavior remains characterized or classified.

### P5-T04 — Introduce canonical CharacterBubbleFactory

- Status: Complete
- Objective: give bubble mesh/material/layout creation one named owner while keeping message timing in application coordination.
- Red: cover stable `bubble` naming, wrapping/size limits, padding, placement, material/opacity, replacement, and empty/long text behavior.
- Green: extract active bubble entity creation into `CharacterBubbleFactory`; `CharacterSceneController` owns lifecycle and delegates construction.
- Refactor: remove migrated bubble construction after references and tests prove canonical use.
- Acceptance: one live bubble rendering implementation and unchanged physical appearance.

### P5-T05 — Consolidate AR production path and classify alternate files

- Status: Complete
- Objective: make `CharacterSceneController` plus canonical face/bubble factories the only production rig.
- Red: strengthen composition/reference tests so active production construction and compatibility requirements are explicit.
- Green: migrate remaining call sites/typealiases; remove only alternate implementations/files proven superseded by reference search, target membership, compilation/tests, and physical visual smoke.
- Refactor: normalize AR naming and imports without moving unrelated files.
- Acceptance: one canonical production face/bubble path; every retained compatibility artifact has a recorded runtime reason.

### P5-T06 — Decompose ScanView into named scan components

- Status: Complete
- Objective: make `ScanView` primarily compose named presentation components while preserving local ephemeral state.
- Ordered slices: camera/guide/status overlay; top controls; character/chat controls; text/voice input; confirmation/save presentation. One slice must be green before the next begins.
- Red: extend UI/Swift presentation tests and accessibility contracts for each slice before extraction.
- Green: move components under `Kida/Features/Scan/Components`; pass minimal values/actions rather than the entire dependency graph where practical.
- Refactor: retain sheet/confirmation/listening state locally; workflow state stays in `ScanViewModel`.
- Acceptance: unchanged rendering/gestures/state flow; `ScanView` reads as composition rather than a monolithic implementation.

### P5-T07 — Add critical accessibility identifiers and UI journeys

- Status: Complete
- Objective: make the main permission-independent journeys observable and stable for XCUITest.
- Red: add UI tests for onboarding continuation, tab navigation, scan controls’ existence/disabled state where simulator-safe, collection navigation, confirmation cancel, and typed-input accessibility.
- Green: add semantic identifiers/labels to critical controls and the smallest launch seams needed for deterministic UI state.
- Refactor: centralize identifier constants only if duplication justifies it.
- Acceptance: critical controls are addressable without text-only coupling; existing accessibility meaning is preserved or improved.

### P5-T08 — Move collection presentation components and repository boundary

- Status: Complete
- Objective: make collection views compose named feature components and keep persistence repositories out of rendering code.
- Red: characterize grid ordering, empty/search/filter placeholder behavior, detail original/sticker fallback, save handoff, delete confirmation, and file deletion compatibility.
- Green: move components under `Kida/Features/Collection/Components`; inject a focused action/use-case boundary where a view currently constructs or coordinates repositories.
- Refactor: preserve SwiftData environment adaptation at the composition edge and avoid a global repository.
- Acceptance: rendering components have no repository construction; schema, filenames, ordering, and delete behavior stay green.

### P5-T09 — Physical AR/presentation regression smoke

- Status: Complete
- Objective: prove refactored entity/component structure preserves behavior simulators cannot establish.
- [x] Build/install/launch the current source on the physical iPhone using a test signing override only.
- [x] Verify placement, face parts, neutral/thinking/final transitions, all five accessories where practical, expressions, bubbles, text orientation/legibility, chat/voice, remove/reset, save/collection/delete, and blank-surface fallback.
- [x] Record device/OS and pass/fail only; no secrets, images, child content, or private network details.
- Acceptance: unchanged AR and presentation journey or a precise user/device blocker.

### P5-T10 — Audit, validate, summarize, and request checkpoint

- Status: Complete
- [x] Audit canonical ownership, view/workflow state direction, file sizes, imports, repository construction, accessibility, references, target membership, and newly unused artifacts.
- [x] Require two evidence forms for every removed/retained alternate artifact.
- [x] Run complete server, Swift unit/UI, unsigned build, repository, warning, and launcher gates.
- [x] Compare Phase 4 findings and Phase 5 plan with actual outcomes.
- [x] Update `APP_ARCHITECTURE.md` as an interim snapshot and retain the initiative-final reconciliation.
- [x] Write `SUMMARY.md` with score movement, plan-versus-reality, gaps, rollback, and Phase 6 recommendations.
- [x] Recommend exact human commit scope/message; never stage or commit.
- Exit: technical Phase 5 gate passes and waits for a human checkpoint.

## Phase exit checklist

- [x] P5-T01 through P5-T10 completed strictly in order.
- [x] One canonical production face/bubble path exists.
- [x] `ScanView` primarily composes named components.
- [x] Collection rendering components construct no persistence repository.
- [x] Local ephemeral state and workflow state remain correctly separated.
- [x] Critical UI controls have stable accessibility identifiers and journeys.
- [x] Entity names, assets, transforms, expressions, accessories, bubbles, coordinates, scan/chat/save behavior and contracts remain green.
- [x] No confirmed-unused Phase 5 addition or superseded alternate artifact remains.
- [x] Physical-device AR/presentation evidence is recorded or explicitly blocked for user action.
- [x] Full gates, summary, gap review, architecture review, and Phase 6 recommendations complete.
- [x] At least one human-created Phase 5 commit verified: `dbf5da0`.

## Commit policy

Codex never stages or commits. Suggested final human message: `refactor: simplify AR and presentation structure`.
