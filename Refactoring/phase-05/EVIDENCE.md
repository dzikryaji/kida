# Phase 5 Evidence — AR and presentation structure

## P5-T01 — Checkpoint, baseline, findings, and ownership

- Date: 2026-08-29.
- Status: Complete.
- Previous checkpoint: `56ca018f2917aff3536292ef73da911b453a94c3`, subject `refactor: extract scan workflow coordinators`, human-authored and verified on `current-main`.
- Physical prerequisite: Phase 4 current-source build installed/launched on Aji’s iPhone 26.6.1; the user confirmed the complete Phase 4 device checklist passed.
- Sequential lock: P5-T01 ran as the only active task with no parallel agent, task, phase, worktree, or implementation stream. P5-T02 is now the sole active task.

### Reproducible baseline

- Server: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q` passed 75/75 in 5.16 seconds.
- iOS: the complete `Kida` scheme test action, with parallel testing disabled, exited 0 and included the `KidaLaunchNavigationTests` UI smoke.
- Unsigned build: generic iOS Debug build with `CODE_SIGNING_ALLOWED=NO` and `/private/tmp/KidaPhase5BuildDerivedData` exited 0.
- Warning comparison: the clean build reproduced only carried `AIDebugLogger`, Vision `CVPixelBuffer`/missing-await, SAM2 model/helper isolation, and `UIRequiresFullScreen` diagnostics. The test action also emitted the known non-failing LLDB debugger-version diagnostic.
- Physical baseline: the user-confirmed Phase 4 current-source checklist is green. At the end of P5-T01 the registered iPhone 26.6.1 was offline; P5-T09 owns the mandatory post-refactor device repetition.
- Repository: branch `current-main` at human checkpoint `56ca018`; exactly one worktree; empty index; no PBX diff, `.orig`/`.rej`, or generated repository artifact; `git diff --check` passes. Current worktree changes are only Phase 4 close confirmation, interim architecture reconciliation, decisions/state, and new Phase 5 execution records.

### AR ownership and contract inventory

| Area | Current owner/evidence | Phase 5 owner |
| --- | --- | --- |
| AR session and scan gesture | `ARViewContainer.swift`, 79 lines; world tracking, vertical planes/mesh, center-guide frame forwarding and busy-tap guard | Preserve; characterize caller boundary in P5-T02 |
| Scene identity/lifecycle | `CharacterSceneController.swift`, 207 lines; anchor, opaque ID, face/bubble refs, replacement generation, animations and cleanup | Retain as scene owner through P5-T03–P5-T05 |
| Character container | `CharacterEntityFactory.makeCharacterContainer` plus stable `kida.character`, `face`, `bubble` names and sole billboard | P5-T02 contracts; retain canonical container ownership |
| Face/accessory implementation | `CharacterEntityFactory.swift`, 1,002 total lines; cached base face, five personality assets/transforms, three expression poses, blinking/wear animations | Extract `CharacterFaceFactory` in P5-T03 |
| Bubble implementation | Same file; text wrapping, geometry, gradient/opacity, attach and in/out animation | Extract `CharacterBubbleFactory` in P5-T04 |
| Alternate files | `FaceEntityFactory.swift` 541 lines and `BubbleEntityFactory.swift` 282 lines contain no executable line; all content is commented history | Compare unique contracts P5-T02; classify/remove P5-T05 only with two-source and device evidence |
| Compatibility aliases | `FaceEntityFactory` alias is used by `ObjectPersonality` AR bridges; `BubbleEntityFactory` alias has no live call site | Migrate/classify P5-T05 |
| Potential unused helpers | `makeEyePair`, `currentFace`, and `currentBubble` have declaration-only search results; `makeEyePair` references absent `eye.usdz` while the live base path uses bundled `eyes.usdz` | Test/classify P5-T02 and P5-T05; not deleted from search alone |
| Assets | `eyes`, `eyebrow`, `mouth`, round/square glasses, bowtie, ribbon and safety-hat USDZ files match the live base/accessory mappings | Preserve; physical evidence required before any removal |

Current automated coverage protects placement lifecycle and ViewModel forwarding, coordinate conversion, persona mapping, and Phase 4 orchestration. It does not directly assert container hierarchy, billboard uniqueness, face-part names/transforms, all accessory asset/scale/offset mappings, expression poses, bubble geometry/material/wrapping, or factory animation contracts. P5-T02 owns those characterization gaps before production movement.

### Presentation and persistence ownership inventory

- `ScanView.swift` is 711 lines. `ScanView` itself owns seven `@State` values (`showSaveConfirmation`, `showCloseConfirmation`, message, listening, saving, speech, sent-message trail), one focus binding, scan/send derivations, speech start/stop, save adaptation, AR composition, confirmation overlays, chat input, toolbar, and scan overlays. The same file also declares sent-message models/views/shape and ready/scanning overlay components.
- The local confirmation, input focus, listening, and sent-message-trail state is ephemeral presentation state and stays in the view layer. Scan/understanding/reply/save workflow state remains in `ScanViewModel`/application collaborators. P5-T06 extracts named components without moving this dependency direction backward.
- `CollectionView.swift` is 137 lines and constructs `SwiftDataScannedItemRepository` plus `CollectionViewModel` from environment `ModelContext` in `onAppear`. `CollectionCard.swift` and `CollectionDetail.swift` already hold focused visual components, including the live reveal slider. P5-T08 moves the repository construction to a composition edge and normalizes feature ownership.
- Explicit accessibility coverage exists only for `CollectionRevealSlider`; the UI smoke locates onboarding/tab controls by visible text. Critical scan, confirmation, chat, collection, detail and delete controls lack stable identifiers. P5-T07 owns this gap.
- Collection search and filter buttons still have empty actions. They remain a lower-priority product gap, not a Phase 5 behavior change.

### Finding assignment and dead-code gate

- P5-T02: executable AR visual/resource contracts and alternate-behavior comparison.
- P5-T03: face/accessory extraction.
- P5-T04: bubble extraction.
- P5-T05: canonical production path, stale comments/aliases/helpers and comment-only file decisions using reference plus build/test/device evidence.
- P5-T06: sequential `ScanView` component slices.
- P5-T07: accessibility identifiers and permission-independent UI journeys.
- P5-T08: collection presentation and repository composition boundary.
- P5-T09: signed post-refactor physical AR/presentation smoke.
- P5-T10: full unused-code, gates, score, plan-reality, architecture and checkpoint closeout.
- Phase 6 retains server modularization; Phase 7 retains repository-wide dead-code/asset/config/dependency audit; Phase 8 retains broad folder migration/CI; known-gap track retains Vision fallback, Apple TTS, on-device sticker, onboarding persistence, grammar and other product changes.
- No production source changed in P5-T01 and no candidate was deleted. Every responsibility/finding has exactly one owner.
- Exit: passed. P5-T02 is the sole next legal task; no task ran in parallel.

## P5-T02 — Canonical AR visual characterization

- Status: Complete. No production source changed.
- Characterization result: five `CharacterVisualContractTests` cases passed immediately against existing behavior, which is expected for this test-only task; P5-T03 retains the missing-canonical-type Red.
- Container contract: `kida.character` owns the sole `BillboardComponent`; attached parts are named `face` and `bubble`; replacing the face removes/stops only the prior face and leaves the bubble parented.
- Personality contract: all five asset names, exact scales, offsets and visible labels are executable: round glasses/boss, square glasses/cool, bowtie/fancy, ribbon/caregiver and safety hat/cautious.
- Expression contract: sad, happy and angry exact mouth/eyebrow/eye-separation pose recipes are locked independently of asset loading.
- Bubble contract: three-child construction, no part-level billboard, font/extrusion/padding/background-opacity/max-width constants, nonzero short-text bounds, long-text width cap and vertical growth are executable.
- Lifecycle contract: removed/stale scene IDs reject bubble updates and leave no AR anchor. Existing `CharacterSceneControllerTests`, `ScanPlacementAndThinkingCoordinatorTests`, and `SAMAnchorMathTests` retain placement, forwarding and coordinate behavior.
- Focused result: the new visual suite passed; the combined visual/scene/placement/coordinate group passed; the complete `KidaTests` target passed. Only the carried `UIRequiresFullScreen` warning appeared.
- Historical comparison: both alternate files contain zero executable lines. Their declaration inventories duplicate the live face and bubble subsections. The historical bubble snapshot specifies font size `0.018`, while the current live/physically verified path uses `0.014`; Phase 5 preserves `0.014`. The live factory also owns the canonical shared container and newer accessory-wear behavior.
- Physical-only contracts: actual USDZ appearance/loading, blink and wear motion, gradient appearance, bubble legibility/orientation and animation timing cannot be proven by simulator structure assertions. They remain explicit P5-T09 checks before alternate file/helper removal is finalized.
- Dead-code decision: comment-only files, aliases, `makeEyePair`, `currentFace` and `currentBubble` remain candidates, not deletions. Reference search plus complete compilation is one evidence set; P5-T05 still requires migration/classification and later physical evidence.
- Repository: reference audit is complete; index empty; one worktree; no PBX diff, `.orig`/`.rej`, or whitespace error.
- Exit: passed. P5-T03 is the sole next legal task; no task ran in parallel.

## P5-T03 -- Canonical CharacterFaceFactory

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P5-T03 was the only active task. No phase, task, agent, worktree, or implementation stream ran in parallel.

### TDD evidence

- Red: AppCompositionTests required a live CharacterFaceFactory, and CharacterVisualContractTests required it to conform to an injectable CharacterFaceBuilding boundary. The focused build failed for exactly the intended missing API: CharacterFaceFactory was not in scope and ScanDependencies had no faceFactory.
- Green: the active face/accessory implementation moved from CharacterEntityFactory into the canonical, main-actor-isolated CharacterFaceFactory. CharacterFaceBuilding now defines only the scene-facing assembly, expression, animation, preload, and cleanup operations.
- Composition: ScanDependencies.live constructs one CharacterFaceFactory; its preload closure and injected CharacterSceneController share that exact instance, preserving the base-face/personality caches without a singleton or service locator.
- Scene behavior: the controller still owns scene identity, generation checks, attachment, replacement, and lifecycle. Existing durations and timing functions are passed explicitly: expression ease-in-out, face pop-in ease-out, and accessory wear 0.42 seconds after 0.16 seconds.
- Refactor: the migrated face implementation was removed from CharacterEntityFactory. That file reduced from 1,002 to 405 lines and now retains the shared character container plus the not-yet-extracted bubble behavior; the new focused face owner is 628 lines.

### Contract and regression results

- Direct face contract: real bundled assets preload successfully; subsequent makeBaseFace calls return the same cached entity; stable eyes, eyebrowLeft, eyebrowRight, and mouth names and mouth placement remain green.
- Replacement contracts: an injected throwing factory leaves the already attached neutral face and scene valid; a suspended older personality build cannot replace a newer completed personality.
- Existing contracts remain green for all five personality asset/scale/offset mappings, all expression poses, sole billboard/container ownership, named face replacement, bubble geometry, and stale-scene cleanup.
- Focused AppCompositionTests, CharacterVisualContractTests, and CharacterSceneControllerTests passed after the extraction.
- Complete KidaTests target passed with parallel testing disabled.
- Unsigned generic iOS Debug build passed with CODE_SIGNING_ALLOWED=NO.
- Diagnostics: only the carried UIRequiresFullScreen deprecation appeared in these task gates; no new P5-T03 warning was introduced.

### Unused-code and repository decision

- One live face/accessory implementation remains: executable face methods exist only in CharacterFaceFactory; the old FaceEntityFactory.swift contains comments only.
- FaceEntityFactory remains temporarily as a compatibility alias because ObjectPersonality still has two live bridge references. P5-T05 owns direct-name migration and final classification.
- makeEyePair still has declaration-only search evidence and refers to the absent singular eye.usdz; it remains a candidate rather than a deletion until P5-T05 applies the required second evidence source and physical visual gate.
- The comment-only historical face/bubble files and unused BubbleEntityFactory alias are unchanged and remain P5-T05 candidates. No asset was removed.
- Repository gate: git diff --check passed; index is empty; exactly one worktree exists; no PBX diff, .orig, or .rej artifact exists.
- Physical visual behavior remains deferred to P5-T09 as planned; no physical-only claim was inferred from simulator results.
- Exit: passed. P5-T04 is the sole next legal task; no P5-T04 implementation began.

## P5-T04 -- Canonical CharacterBubbleFactory

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P5-T04 was the only active task; no parallel phase, task, agent, worktree, or implementation stream ran.
- Red: live composition and visual-boundary tests failed because CharacterBubbleFactory and ScanDependencies.bubbleFactory did not exist.
- Green: bubble mesh/material/layout and slide/fade animation behavior moved into main-actor CharacterBubbleFactory behind CharacterBubbleBuilding. ScanDependencies constructs and injects one bubble factory into CharacterSceneController. Scene controller retains message replacement, position, timing, attachment, stale-scene protection, and lifecycle policy.
- Refactor: CharacterEntityFactory now owns only the shared billboard container and named face/bubble attachment graph. Its size dropped from 405 to 127 lines; canonical bubble owner is 304 lines.
- Contracts: empty, short, and wrapped long text retain three-child geometry; font 0.014, extrusion 0.002, padding, opacity 0.7, maximum width 0.24, no child billboard, stable bubble naming, replacement independence, animation duration, and scene placement remain unchanged.
- Focused AppCompositionTests, CharacterVisualContractTests, and CharacterSceneControllerTests passed. Complete KidaTests target passed with parallel testing disabled. Only carried UIRequiresFullScreen warning appeared.
- Ownership audit: executable makeTextBubble, animateIn, and animateOut implementations exist only in CharacterBubbleFactory. No old CharacterEntityFactory bubble-rendering call remains.
- Dead-code decision: comment-only BubbleEntityFactory.swift and compatibility alias remain P5-T05 candidates; no asset or historical file was removed before physical evidence.
- Repository: git diff --check passed; index empty; one worktree; no PBX diff or patch artifact.
- Exit: passed. P5-T05 is sole next legal task.

## P5-T05 -- Canonical AR production path and alternate cleanup

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P5-T05 ran alone.
- Red: visual contracts were migrated to CharacterContainerFactory and failed because canonical container API did not exist.
- Green: CharacterContainerFactory replaced catch-all CharacterEntityFactory. CharacterSceneController now composes focused container, face, and bubble owners. ObjectPersonality bridges directly to CharacterFaceFactory; compatibility aliases were removed.
- Confirmed removals: FaceEntityFactory.swift and BubbleEntityFactory.swift contained zero executable lines, had zero live references, compiled only as comments, and duplicated characterized canonical behavior. They were removed after source inventory plus successful target compilation. Declaration-only makeEyePair referenced absent singular eye.usdz and had no call site; currentFace/currentBubble were test-only wrappers over named lookup. These helpers were removed and tests now use stable entity names directly.
- Physical evidence was not required for comment-only files or never-called helpers because neither could affect runtime rendering. All visible contracts remain scheduled for P5-T09 current-source device smoke.
- Focused visual, scene, composition, and personality tests passed. Complete KidaTests target passed. Only carried UIRequiresFullScreen warning appeared.
- Reference audit finds no CharacterEntityFactory, FaceEntityFactory, BubbleEntityFactory, makeEyePair, currentFace, or currentBubble live symbol. AR production declarations are CharacterContainerFactory, CharacterFaceFactory/CharacterFaceBuilding, CharacterBubbleFactory/CharacterBubbleBuilding, and CharacterSceneController.
- Repository gate passed; index empty; one worktree; no PBX or patch artifact.
- Exit: passed. P5-T06 is sole next legal task.

## P5-T06 -- ScanView component decomposition

- Date: 2026-09-01.
- Status: Complete.
- Sequential slices ran one at a time with compile/test gate after each: sent-message state/rendering; status overlays; camera viewport; text/voice composer; confirmation layer; action toolbar.
- Red: ScanPresentationComponentTests failed because ScanMessageTrailState did not exist.
- Green: extracted components under Kida/Features/Scan/Components. ScanMessageTrailState owns three-message cap and presentation aging math. ScanView retains local confirmation, focus, listening, speech, save, and sent-trail state; ScanViewModel retains workflow state.
- ScanView dropped from 711 to 216 lines and now primarily composes ScanCameraViewport, ScanConfirmationLayer, ScanMessageComposer, ScanningOverlay, and ScanActionToolbar.
- No visible strings, spacing, transitions, animation values, gesture actions, disabled rules, focus behavior, save behavior, or state direction changed.
- Focused presentation tests passed. Every slice compiled before next slice began. Complete KidaTests target passed. Only carried UIRequiresFullScreen warning appeared.
- Repository gate passed; no staged changes, parallel worktree, PBX change, or patch artifact.
- Exit: passed. P5-T07 is sole next legal task.

## P5-T07 -- Critical accessibility identifiers and UI journeys

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P5-T07 ran alone; P5-T08 did not start until its UI and unit gates passed.
- Red: two XCUITest journeys failed because onboarding, collection root, scan status, chat, toolbar, and confirmation controls had no stable semantic identifiers and the placed-character state was not reproducible in the simulator.
- Green: critical controls now expose identifiers for onboarding continuation, collection root, ready/scanning status, message input/action, close/save actions, and both confirmation choices. Existing labels and visible wording remain intact.
- Deterministic seam: the Debug-only `-kida-ui-smoke-placed` launch argument injects `UISmokeCharacterSceneController` and a typed `.placed` initial state through `ScanDependencies`. Production composition remains unchanged, and composition tests prove that the seam is selected only for the explicit test argument.
- Journeys: XCUITest now covers onboarding to tab navigation and the collection root, then scan readiness; a second journey covers deterministic placed state, typed input, send availability, close/cancel, and save/not-now.
- Regression: focused launch-navigation UI tests passed. Scan state characterization and AppComposition tests passed. The complete KidaTests target passed with parallel testing disabled. Only carried `UIRequiresFullScreen` and non-failing LLDB debugger-version diagnostics appeared.
- Repository gate: index empty, exactly one worktree, and no task ran in parallel.
- Exit: passed. P5-T08 is the sole next legal task.
## P5-T08 -- Collection components and repository boundary

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P5-T08 ran alone and began only after P5-T07's complete UI and unit gates passed.
- Red: CollectionPresentationTests failed for the intended missing injected CollectionView boundary.
- Green: CollectionScene now owns the SwiftData environment adaptation and constructs SwiftDataScannedItemRepository; repository-free CollectionView composes CollectionHeader, CollectionEmptyState, CollectionGrid, detail, card, reveal, and confirmation components under Kida/Features/Collection.
- Preserved behavior: newest-first fetch intent, empty wording, inactive search/filter placeholders, grid spacing, navigation/tab visibility, sticker-first/raw fallback, reveal slider, delete confirmation, file deletion, and save handoff remain unchanged.
- Test evidence: collection presentation, persistence adapter, and collection-saving tests passed. The full KidaTests target and both critical XCUITest journeys passed with parallel testing disabled.
- Prior finding correction: P5-T05 had emptied but not removed three superseded AR files. Their zero-byte state, absent references, canonical replacements, and green full regression established the second evidence set; they are now actually deleted and remain recoverable from Git.
- Repository gate: git diff --check passed; index empty; one worktree; no patch artifacts. Collection rendering files contain no ModelContext or concrete repository construction.
- Exit: passed. P5-T09 is the sole next legal task.
## P5-T09 -- Physical AR/presentation regression smoke

- Date: 2026-09-01.
- Status: Active; waiting for the registered iPhone.
- Device inventory: Aji's iPhone, iPhone 17, identifier ending 5EB9B, is registered but currently unavailable.
- Preparation: the current source built successfully with the previously verified local development team and separate test bundle override. No tracked signing identity or bundle identifier changed.
- Stop condition: install, launch, and visual/interaction assertions cannot be honestly completed while the phone is offline. P5-T10 has not started.
- Required continuation: connect, unlock, and trust the iPhone, then rerun install/launch and the checklist without recording private images, speech, network details, or secrets.
### P5-T09 continuation attempt

- The registered iPhone connected successfully.
- The current-source test-signed app installed successfully as the separate bundle com.dzikryaji.kida2.
- Launch was denied by SpringBoard because the device was locked. No physical behavior claim was made.
- P5-T09 remains the only active task and waits for the phone to be unlocked and kept awake.

### P5-T09 launch result

- After the user unlocked the phone, the installed current-source app launched successfully.
- Manual visual and interaction checks are now required; simulators and command-line tools cannot assert AR appearance, voice behavior, or physical-camera results.

### P5-T09 physical result

- User confirmation: all listed physical checks passed on the installed current-source build.
- Passed scope: normal and blank-surface scan, object fallback, placement, neutral/thinking/final transitions, face parts, expressions, accessories, bubble appearance/orientation, text and voice chat, close/remove/reset, save, raw/sticker collection display, delete, and provider-unavailable behavior.
- Privacy: only pass/fail was recorded; no image, speech, secret, or private network content was retained.
- Exit: passed. P5-T10 is the sole next legal task.

## P5-T10 -- Final audit, validation, summary, and checkpoint request

- Date: 2026-09-01.
- Status: Technical Complete; waiting for the required human-created checkpoint.
- Sequential lock: P5-T10 ran only after the user-confirmed P5-T09 physical pass. No later phase or parallel task began.
- Server gate: the prior temporary environment had lost pytest, so a fresh isolated /private/tmp/KidaPhase5Venv was created from Server/requirements-dev.txt. The complete suite passed 75/75 in 5.16 seconds.
- iOS gate: the complete Kida scheme passed with parallel testing disabled, including the expanded Swift suite and two XCUITest journeys.
- Build/device gates: isolated unsigned generic-iOS Debug build passed; the current test-signed source installed/launched on Aji's iPhone 17 with iOS 26.6.1; the user confirmed the complete physical checklist passed.
- Ownership audit: one production CharacterSceneController composes CharacterContainerFactory, CharacterFaceFactory, and CharacterBubbleFactory. ScanView composes feature components while retaining only ephemeral UI state. CollectionScene is the sole collection SwiftData adaptation edge.
- Dead-code evidence: reference searches plus filesystem-synchronized full compilation found every Phase 5 addition used. Superseded factories, aliases, helpers, old view locations, zero-byte remnants, and task-created patch artifacts are absent. Physical checks provide independent visual evidence for the AR deletions.
- Size/readability audit: ScanView is 216 lines versus 711 at entry; collection rendering is 59 lines plus focused components. CharacterFaceFactory is cohesive but remains the largest Phase 5-owned file at 621 lines and is recorded for monitoring rather than speculative splitting.
- Architecture and plan review: APP_ARCHITECTURE.md now describes the canonical factories, feature folders, repository boundary, accessibility/UI seams, current gates, and remaining gaps. SUMMARY.md records outcomes, score movement, plan-versus-reality, rollback, gaps, and Phase 6 recommendations.
- Diagnostics: carried SAM/Vision/logger concurrency warnings, UIRequiresFullScreen deprecation, and non-failing LLDB debugger-store messages remain open and unsuppressed; no new Phase 5 warning class appeared.
- Repository gate: git diff --check passes; index is empty; exactly one worktree exists; no PBX-only change or patch artifact remains.
- Human checkpoint required: Codex did not stage or commit. Recommended scope is all Phase 5 source, tests, records, and architecture reconciliation. Recommended message: refactor: simplify AR and presentation structure.

## P5-T10 human checkpoint verification

- Date: 2026-09-01.
- Checkpoint: dbf5da0cdc82de67925217e6747813ccfb5ffef0.
- Subject: refactor: simplify AR and presentation structure.
- Parent: 56ca018f2917aff3536292ef73da911b453a94c3.
- Provenance: author and committer are Dzikry Aji Santoso with the configured human maintainer identity.
- Repository: branch current-main is clean, index empty, and exactly one worktree exists at the checkpoint.
- Result: the required human-created Phase 5 commit is verified. Phase 5 is complete; Phase 6 has not started.
