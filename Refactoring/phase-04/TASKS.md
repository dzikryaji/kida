# Phase 4 Tasks — Refactor scan and conversation orchestration

## Phase status

- Status: Technical Complete — awaiting human checkpoint and physical-device smoke
- Goal: make ScanViewModel a presentation ViewModel by extracting scan, conversation, saving, and scene ownership without changing the user experience.
- Active task: None; P4-T14 is technically complete.
- Previous-phase gate: Phase 3 complete; human checkpoint e2f21a9 verified.
- Execution: every task runs in listed order. No task, phase, agent, worktree, or repository implementation stream may run in parallel.

## Phase checklist

### Prerequisites and lock

- [x] Verify Phase 3 checkpoint provenance and exact scope.
- [x] Verify current-main, clean index/tree, one worktree, and no competing execution record.
- [x] Establish reproducible Phase 4 server, Swift unit/UI, build, and warning baselines.
- [x] Inventory ScanViewModel state, dependencies, platform imports, methods, tasks, entities, transitions, and callers.
- [x] Map every Phase 3 finding and known gap to a Phase 4 task or later owner.

### Scope

- In scope: ScanViewModel presentation state/intents; typed scan state; scan-session lifecycle; conversation orchestration; collection-saving orchestration; character-scene ownership needed to remove RealityKit entities from the ViewModel; app composition for these collaborators; focused tests and documentation.
- Regression-only server scope: retain all Phase 3 routes, payloads, policies, configuration, and optional-dependency behavior.
- Explicitly out of scope: AR factory consolidation and ScanView component breakup (Phase 5); server transport/application packaging (Phase 6); broad dead-code/assets/dependency deletion (Phase 7); lower-priority grammar/onboarding/product gaps unless they block a characterized extraction.
- Preserve: scan tap behavior, segmentation centroid/fallback, placement order, thinking messages/timing, Mac→Gemini order, persona/risk policy, stale-task rejection, chat history/output, voice identity/playback, save-without-sticker behavior, SwiftData schema/filenames, UI navigation, accessibility identifiers, routes, fixtures, and environment variables.

### Risks and stop conditions

- Stop if another phase/task/worktree becomes active, the index contains unexplained staged work, or Git state conflicts with STATE.md.
- Stop and ask the user if a proposed state model changes visible UX, scan eligibility, save semantics, AR lifetime, chat history, or product wording without an existing contract.
- Stop the active task on a material physical-device-only ambiguity; record the exact device flow and evidence needed.
- Never solve a lower-priority gap implicitly during extraction. Start a separate failing approved test when its owner becomes active.
- Never delete a compatibility symbol/file from search absence alone; Phase 4 removes only confirmed task-created or superseded code with build/test plus reference evidence.
- Never stage or commit. Recommend a human checkpoint only after the technical exit gate.

### Validation commands

- Server: /private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q
- Complete iOS scheme: xcodebuild test -quiet -project kida.xcodeproj -scheme Kida -destination 'platform=iOS Simulator,id=78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A' CODE_SIGNING_ALLOWED=NO
- Focused unit target: same command with -only-testing:KidaTests or a narrower suite.
- Unsigned build: xcodebuild -quiet -project kida.xcodeproj -scheme Kida -configuration Debug -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/KidaPhase4BuildDerivedData CODE_SIGNING_ALLOWED=NO build
- Repository: git diff --check; empty index; one worktree; no PBX-only reorder or patch artifact.
- Device exit: real camera scan → placement → persona → chat → voice/text → save → collection/delete, including segmentation failure and missing sticker/provider behavior.

## Sequential task checklist

### P4-T01 — Verify checkpoint, baseline, findings, and orchestration ownership

- Status: Complete
- Objective: establish the immutable Phase 3 baseline and a complete ownership/transition map before production edits.
- Prerequisites: D-0010 accepted; clean repository; one-worktree lock.
- [x] Verify checkpoint, author/committer, branch, clean tree/index, and one worktree.
- [x] Run complete server and iOS scheme baselines plus unsigned build.
- [x] Record warning baseline and simulator/device limitations.
- [x] Inventory ScanViewModel published/private state, dependencies, concrete construction, methods, async tasks, cancellation tokens, RealityKit ownership, callers, and file size.
- [x] Inventory current scan, conversation, save, removal, and reset transitions including invalid/duplicate actions.
- [x] Assign every responsibility and carried finding to exactly one ordered task.
- Acceptance: reproducible baseline and no unmapped ScanViewModel responsibility.
- Artifacts: EVIDENCE.md baseline/ownership matrix; STATE.md remains P4-T01 until complete.
- Stop: any baseline failure not explained by the accepted checkpoint.
- Rollback: documentation-only changes can be reverted as one task-local batch.

### P4-T02 — Characterize presentation state and transition behavior

- Status: Complete
- Objective: protect existing visible states before introducing typed state.
- Scope discovery: ScanViewModel published properties, ScanView conditions, confirmation/collection presentation, UI tests.
- Red: add table-driven tests for initial, scanning, thinking, placed, conversation, saving, removal, cancellation, duplicate action, and error/fallback observations. Characterization assertions may pass immediately because they lock existing behavior; the typed-state Red belongs exclusively to P4-T03.
- Green: no production state migration yet; add the smallest observable test seam only when existing state cannot be asserted.
- Refactor: centralize test fixtures/doubles without changing production behavior.
- Acceptance: current visible-state matrix and allowed/disallowed action matrix are executable.
- Stop: tests expose ambiguous product behavior not derivable from current UI/code.
- Rollback: tests and test-only seams only.

### P4-T03 — Introduce ScanPhase and ScanViewState

- Status: Complete
- Objective: represent presentation status with a typed, exhaustive state model.
- Red: prove legal transitions, rejected transitions, derived booleans, reset, and error recovery.
- Green: add ScanPhase/ScanViewState and a pure transition reducer or guarded mutator.
- Refactor: map existing booleans to derived compatibility accessors while callers migrate; avoid a framework.
- Edge cases: cancellation during segmentation/understanding, stale completion, placement failure, save failure, and removal during async work.
- Acceptance: state rules are pure/tested and existing UI tests remain green.
- Stop: a single typed state cannot represent an existing simultaneous state without losing required information.

### P4-T04 — Establish app composition for Phase 4 collaborators

- Status: Complete
- Objective: remove concrete external-service construction from ScanViewModel before moving workflows.
- Red: test that injected composition preserves exact Mac→Gemini, persona, sticker, voice, timing, and placement defaults.
- Green: add the smallest AppDependencies/ScanDependencies composition root and inject fully formed dependencies into ScanViewModel.
- Refactor: remove concrete constructors/default arguments from the ViewModel; keep previews/tests convenient through explicit fixtures.
- Acceptance: ScanViewModel constructs no external adapter and behavior/order tests remain green.
- Stop: composition ownership would require a new package, service locator, or global singleton.

### P4-T05 — Extract scan session identity, task ownership, and cancellation

- Status: Complete
- Objective: give one collaborator ownership of session generation and stale-work rejection.
- Red: cover duplicate start, explicit cancel, remove/reset cancellation, superseding session, stale segmentation, stale understanding, and child-task cancellation.
- Green: introduce ScanSessionCoordinator session identity/events with adapter methods retained in ScanViewModel.
- Refactor: remove duplicated generation/task flags only after all call sites migrate.
- Acceptance: no stale session event reaches presentation or scene dependencies.

### P4-T06 — Move frame capture and segmentation slice

- Status: Complete
- Objective: move frame normalization and segmentation invocation into the session coordinator.
- Red: cover center target, centroid success, nil segmentation fallback, thrown failure, cancellation, and image/JPEG preservation.
- Green: coordinator emits typed segmentation/fallback events through existing ports.
- Refactor: remove platform image conversion from ScanViewModel where existing infrastructure adapters suffice.
- Acceptance: ScanViewModel no longer orchestrates segmentation and current placement inputs are byte/coordinate compatible.
- Stop: coordinate-origin or crop behavior differs from characterized contracts.

### P4-T07 — Move placement and thinking-state slice

- Status: Complete
- Objective: move placement request and thinking lifecycle out of ScanViewModel.
- Red: cover centroid/center placement selection, placement failure, immediate neutral character event, thinking order/timing, cancellation, and cleanup.
- Green: coordinator requests placement/scene actions through ports and emits typed events.
- Refactor: isolate nondeterministic clock/phrase choice; retain exact visible ordering.
- Acceptance: placement and thinking tests pass without concrete RealityKit access in coordinator tests.

### P4-T08 — Move understanding, persona, and final-character slice

- Status: Complete
- Objective: complete scan-session application orchestration.
- Red: cover provider success/failure, generic fallback, facts, risk/personality override, greeting, voice preparation, stale result, and final event order.
- Green: coordinator invokes visual understanding and pure persona policy, then emits final-character data.
- Refactor: remove ScanViewModel application policy and temporary compatibility fields proven obsolete.
- Acceptance: ScanViewModel maps events to display state and owns no scan business workflow.

### P4-T09 — Extract ConversationCoordinator

- Status: Complete
- Objective: own per-scan chat history and reply lifecycle outside presentation.
- Red: cover empty input, safe/blocked question, history window/order, model fallback, expression/text/voice outputs, cancellation, stale reply after new scan/removal, and duplicate send.
- Green: move conversation task/history orchestration behind typed events.
- Refactor: retain only presentation field binding and intent forwarding in ScanViewModel.
- Acceptance: conversation behavior tests do not require ScanViewModel internals or RealityKit.

### P4-T10 — Extract CollectionSavingUseCase

- Status: Complete
- Objective: coordinate sticker, raw image, description, persistence, and post-save result atomically.
- Red: cover successful sticker save, unavailable/failed sticker raw-image fallback, missing image, repository failure, deletion/cleanup expectations, cancellation, and stale scan.
- Green: introduce CollectionSavingUseCase using StickerProviding and ScannedItemStoring.
- Refactor: remove save data construction and repository coordination from ScanViewModel/views where legally in scope.
- Acceptance: save semantics and SwiftData/file compatibility tests stay green.

### P4-T11 — Introduce CharacterSceneController boundary

- Status: Complete
- Objective: remove AnchorEntity and character child ownership from ScanViewModel without consolidating factories early.
- Red: cover placement reference lifecycle, neutral/final face replacement, bubble/expression forwarding, cleanup, and stale-scene event rejection through a fake controller.
- Green: wrap the current CharacterEntityFactory/AR placement behavior behind CharacterSceneControlling.
- Refactor: replace published AnchorEntity? with presentation-safe hasPlacedCharacter/ScanPhase state.
- Acceptance: ScanViewModel no longer stores RealityKit entities; Phase 5 factory consolidation remains untouched.
- Stop: visual transforms/asset behavior would need unverified physical-device changes.

### P4-T12 — Reduce ScanViewModel to presentation state and intents

- Status: Complete
- Objective: finish MVVM dependency direction and remove migrated compatibility code.
- Red: strengthen ViewModel tests for state mapping and intent forwarding only.
- Green: delete migrated workflow logic and unnecessary concrete/platform imports.
- Refactor: rename methods/properties for presentation intent clarity only when all callers/tests migrate together.
- Acceptance: no concrete service construction; no ARKit, RealityKit, CoreVideo, CoreImage, SwiftData, or UIKit import except a documented temporary presentation bridge; file has one presentation responsibility.

### P4-T13 — Device smoke and integration evidence

- Status: Complete — manual evidence pending because registered device is offline
- Objective: validate behavior that simulator/fakes cannot prove.
- [ ] Run physical-device scan success and segmentation-failure fallback.
- [ ] Verify placement, neutral/thinking/final character, persona/accessory/expression, chat, voice/text, save, collection, and delete.
- [ ] Verify missing Mac/Gemini/ElevenLabs/sticker paths remain usable.
- [ ] Record device/OS/model/provider configuration without secrets or child/private data.
- Acceptance: unchanged end-to-end scan/chat/save flow or a documented blocker requiring user/device action.
- Stop: no compatible device/service configuration; record precise manual checklist and ask the user.

### P4-T14 — Audit, validate, summarize, and request checkpoint

- Status: Complete
- [x] Audit state duplication, imports, concrete construction, task ownership, compatibility symbols, references, and newly unused artifacts.
- [x] Run complete server, Swift unit/UI, unsigned build, repository, warning, and launcher gates.
- [x] Compare Phase 3 findings and Phase 4 plan with actual outcomes.
- [x] Update APP_ARCHITECTURE.md as an interim snapshot and preserve mandatory final reconciliation.
- [x] Write SUMMARY.md with score movement, plan-versus-reality, gaps, rollback, and Phase 5 recommendations.
- [x] Recommend exact human commit scope/message; never stage or commit.
- Exit: technical Phase 4 gate passes and waits for a human checkpoint.

## Phase exit checklist

- [x] P4-T01 through P4-T14 completed strictly in order.
- [x] ScanViewModel is presentation state/intents rather than the application container.
- [x] Typed state and stale/duplicate/fallback transition contracts are green.
- [x] Scan, conversation, saving, and scene ownership have focused collaborators.
- [x] ScanViewModel constructs no concrete external service.
- [x] ScanViewModel platform imports satisfy the documented boundary.
- [x] Phase 3 provider/persistence/server contracts remain green.
- [x] No confirmed-unused Phase 4 addition remains.
- [x] Physical-device smoke evidence is recorded or the phase is explicitly blocked for user action.
- [x] Full gates, summary, gap review, architecture review, and Phase 5 recommendations complete.
- [ ] At least one human-created Phase 4 commit verified.

## Commit policy

Codex never stages or commits. Suggested final human message: refactor: extract scan workflow coordinators.
