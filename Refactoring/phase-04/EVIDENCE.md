# Phase 4 Evidence — Scan and conversation orchestration

## P4-T01 — Checkpoint, baseline, findings, and ownership

- Date: 2026-08-29.
- Status: Complete.
- Human checkpoint: e2f21a93f60d224edafd3ab238ee1b9d1f1967f5, subject “refactor: split external service adapters”, verified on current-main.
- Sequential preflight: Phase 3 tasks, summary, architecture snapshot, and technical gates are complete; the checkpoint is HEAD; index/tree are clean; exactly one worktree exists; no parallel task/agent/workstream is active.
### Reproducible baseline

- Server: /private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q passed 75/75 in 5.15 seconds.
- iOS: the complete Kida scheme test action passed 92 Swift unit/contract tests and the KidaLaunchNavigationTests UI smoke on simulator 78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A.
- Unsigned build: generic iOS Debug build with CODE_SIGNING_ALLOWED=NO and /private/tmp/KidaPhase4BuildDerivedData exited 0.
- Warning comparison: the clean build reproduced only carried SAM2 model/helper actor-isolation, Vision CVPixelBuffer/await, AIDebugLogger isolation, and UIRequiresFullScreen diagnostics. The incremental test action emitted only UIRequiresFullScreen.
- Device limitation: simulator gates cannot prove camera/AR placement, microphone/ASR, audio output, local-network/model providers, or sticker performance; P4-T13 owns the physical-device smoke.
- Repository: current-main at e2f21a9, one worktree, empty index, no PBX diff, no artifact, and git diff --check passes before production changes.

### ScanViewModel ownership inventory

| Current owner | Evidence | Phase 4 destination |
| --- | --- | --- |
| Presentation flags and data | Published placedAnchor, isScanning, current personality/expression, image data, persona, isReplying, isUnderstandingObject | P4-T02/P4-T03 state model; P4-T12 final mapping |
| Concrete composition | Convenience initializer constructs placement, SAM2, persona/chat, Mac/Gemini cascade, sticker, voice, clock, chooser, and preload closure | P4-T04 app composition |
| Scan identity/cancellation | scanGeneration plus placeObject/cancelActiveScan/removePlacedObject guards | P4-T05 session coordinator |
| Frame/image conversion | CVPixelBuffer→CIImage→UIImage/JPEG and normalized center target | P4-T06 session coordinator plus existing image adapter |
| Segmentation | ObjectSegmenting call, centroid projection, nil fallback | P4-T06 |
| AR placement | ARView input, transform resolution, AnchorEntity placement/publication | P4-T07 then scene boundary P4-T11 |
| Thinking lifecycle | phrase selection, clock sleeps, stream frames, task cancellation | P4-T07 for scan events; P4-T09 conversation; rendering P4-T11 |
| Understanding/persona | provider call, local fact fallback, persona generation, risk/personality/expression mapping, greeting/voice sequencing | P4-T08 |
| Conversation | history, guards, response task, stale generation, reply expression/bubble/voice sequencing | P4-T09 |
| Save inputs/sticker | collection name/description, captured image/segmentation, sticker cache/request; ScanView directly constructs SwiftData repository | P4-T10 |
| RealityKit scene | AnchorEntity/Entity references, face generation, accessories, expressions, bubbles, billboard container, animations and removal | P4-T11; factory consolidation stays Phase 5 |
| Presentation adapter | public intents and booleans consumed by ScanView/ARViewContainer | P4-T12 |

### Current state and transition inventory

| Trigger | Guard/current observation | Current effects to preserve |
| --- | --- | --- |
| Initial construction | no placed anchor; not scanning/understanding/replying; no persona/image | optional dependency preparation except UI smoke |
| placeObject | reject when anchor exists, scanning, or understanding | increment scan generation; mark scanning; capture upright JPEG; clear sticker/segmentation |
| segmentation completion | generation must match; ARView must survive | store segmentation; use centroid screen point or original center-guide point |
| placement failure | no transform | no anchor/persona; scanning returns false |
| placement success | no existing anchor | place anchor; immediate thinking persona/neutral face; start understanding and thinking bubbles |
| understanding completion | anchor and persona generation must match | resolved persona/facts; transform bubble/face/accessory/expression; prepare/play greeting; understanding false |
| cancelActiveScan | callable during segmentation | invalidate generation and clear scanning; no placement |
| sendMessage | nonempty persona; not replying/understanding | append child history; reply task; reject stale generation; append object history; bubble/expression/voice; replying false |
| removePlacedObject | cancel scan, then requires an anchor | invalidate face/persona work; stop animation/tasks; remove scene; clear persona/history/images and busy flags |
| save confirmation | View-local duplicate guard | ask ViewModel for cached/remote sticker; repository add raw plus optional sticker; remove object only on success |
| sticker unavailable/failure | captured raw image may exist | return nil sticker and preserve raw-image save |
| AR tap | gesture disabled during scanning/understanding/placed | fixed visible center point, not actual tap, starts scan |
| UI close/save overlays | View-local mutually exclusive flags | block toolbar actions; do not alter scan state until confirmed |

### Carried findings and task ownership

- GAP-0-03/GAP-1-03 concurrency warnings: reproduced; P4-T04/P4-T06 may remove ViewModel default-construction/platform crossings they own, while SAM/Vision/logger internals remain later owners.
- GAP-1-01 heuristic grammar and GAP-1-02 onboarding persistence: remain lower-priority and out of Phase 4.
- GAP-1-05 hosted CI: remains later tooling work; local gates are authoritative.
- Phase 3 composition contracts: P4-T04 must preserve exact concrete defaults and Mac→Gemini order.
- New Phase 4 observation: collection saving currently spans ScanView, ScanViewModel, sticker service, and repository construction; P4-T10 owns the full slice.
- New Phase 4 observation: removePlacedObject returns after cancellation when no anchor exists, so a cancelled pre-placement capture is not fully reset. Preserve this characterized behavior until P4-T05 determines whether presentation state requires an explicit reset contract; do not silently fix it.
- New Phase 4 observation: ScanViewModel is 925 lines and imports ARKit, RealityKit, CoreVideo, CoreImage, and UIKit; ScanView is 719 lines and imports SwiftData/UIKit. Phase 4 limits View changes to orchestration/save integration; component breakup remains Phase 5.
- No responsibility or carried finding is unassigned. P4-T02 is the next legal task.
- P4-T01 exit: passed. No production source changed in this task.

### P4-T02 plan-boundary correction

- The initial expanded checklist incorrectly required P4-T02 to leave a typed ScanPhase test Red even though P4-T02 must close green before P4-T03 can start.
- Correction: P4-T02 is test-only characterization and may pass against current behavior; P4-T03 exclusively owns the missing-type Red, implementation, and refactor. Phase order and exit criteria are unchanged.
- Baseline and ownership evidence will be appended only while P4-T01 remains the sole active task.


## P4-T02 — Presentation-state characterization

- Status: Complete. No production source changed.
- Added ScanViewModelStateCharacterizationTests with four executable legacy-state cases: initial readiness, active segmentation plus duplicate rejection, pre-placement cancellation, and failed placement plus unavailable-conversation intents.
- Existing ScanViewModelOrchestrationTests remain the executable coordinate, fallback, duplicate, and stale-result contracts. PersistenceAdapterTests remain the executable storage contract; save-overlay ownership is local to ScanView and moves behind a use case in P4-T10.
- Focused result: all 4 new tests passed. Complete KidaTests result: 96 of 96 passed.
- Current-behavior finding: cancelling or removing before an anchor exists stops scanning but preserves capturedImageData. This is now intentional characterization, not an approved product correction. P4-T05 must preserve it unless a separate product decision and failing test authorize a change.
- Action matrix: scan is rejected while scanning, understanding, or placed; conversation is rejected for blank text, absent persona, replying, or understanding; removal fully clears data only when an anchor exists; sticker failure permits raw-image saving and successful sticker data is cached.
- Simulator limitation: transient RealityKit thinking/reply rendering and View-local save confirmation are not deterministic unit observations in the current design. Their behavior remains protected by the existing full-scheme UI smoke and will receive pure coordinator/use-case tests in P4-T07, P4-T09, and P4-T10.
- Refactor audit: test helpers are private or referenced by the suite; no production seam, unused symbol, PBX edit, generated artifact, or confirmed dead code was added.
- Exit: passed. P4-T03 is the next legal task and exclusively owns the typed-state Red.


## P4-T03 — Typed scan presentation state

- Status: Complete.
- Red: ScanViewStateTests failed to compile because ScanPhase and ScanViewState were absent. The failure was isolated to the intended missing typed-state API.
- Green: added pure ScanPhase, ScanEvent, and ScanViewState value types with guarded transitions for scan start/cancel/failure/success, understanding completion, reply start/finish, save start/failure/success, and reset.
- Refactor: ScanViewModel now publishes one ScanViewState. Legacy isScanning, isUnderstandingObject, and isReplying properties are read-only derived compatibility accessors; every former write was replaced with a guarded event transition.
- Behavior preservation: failed placement and lost ARView recover scanning to ready; duplicate and stale events are rejected; placement enters understanding; completed understanding enters placed; reply completion returns to placed; removal resets only after an anchor exists. The characterized pre-placement cancellation still preserves captured image data.
- Focused result: ScanViewStateTests, ScanViewModelStateCharacterizationTests, and ScanViewModelOrchestrationTests passed.
- Complete result: 105 Swift unit/contract cases and the KidaLaunchNavigationTests UI smoke passed. The only emitted build warning was the carried UIRequiresFullScreen deprecation; the LLDB snapshot diagnostic did not fail the test action.
- Dead-code audit: all new state types, events, phases, accessors, and private test helper have executable references. Saving transitions are tested now and reserved by P4-T10; no superseded writable flag remains. Reference search plus successful build/test provide the two required evidence forms. No confirmed-unused source was introduced.
- Repository audit: Xcode PBX section reorder restored, git diff --check passed, index remains unstaged, and no generated workspace artifact was found.
- Exit: passed. P4-T04 is the next legal task; no other Phase 4 task ran in parallel.


## P4-T04 — Application composition root

- Status: Complete.
- Red: AppCompositionTests failed to compile because AppDependencies did not exist.
- Green: added app-owned AppDependencies and ScanDependencies. Live composition preserves ARPlacementService, SAM2ObjectSegmenter, FoundationPersonaGenerator, StickerService, ObjectVoice, SystemScanClock, RandomScanPhraseChooser, CharacterEntityFactory preload, and MacVLMClient before GeminiClient.
- UI-smoke contract: the smoke argument disables only dependency preparation; it does not substitute production adapters or reorder providers.
- Refactor: removed the concrete convenience initializer and all concrete adapter construction from ScanViewModel. Its only initializer accepts one fully formed ScanDependencies value.
- Lifecycle: KidaApp creates the composition once; RootView owns the resulting ScanViewModel as a StateObject; ContentView and ScanView observe or receive that same instance. Previews explicitly request ScanDependencies.preview.
- Test migration: scan tests now build explicit dependency fixtures rather than relying on ViewModel defaults.
- Incident and correction: the first mechanical RootView/ContentView edit stripped two property-wrapper annotations, producing an immediate compile failure. @State, @StateObject, and @ObservedObject were restored before any Green result.
- Focused result: both AppCompositionTests passed. Complete result: 107 Swift unit/contract cases and the KidaLaunchNavigationTests UI smoke passed.
- Warning comparison: only the carried UIRequiresFullScreen deprecation appeared; the non-failing LLDB debugger-store diagnostic also recurred.
- Dead-code audit: reference search shows live app or test callers for AppDependencies, every ScanDependencies member, preview wiring, and the internally inspectable cascade provider list. No zero-argument ScanViewModel, RootView, or ContentView construction remains, and ScanViewModel contains no concrete external-adapter constructor.
- Repository audit: the Xcode PBX section reorder was restored, git diff --check passed, the index remains unstaged, and one worktree remains authoritative.
- Exit: passed. P4-T05 is the next legal task; no task ran in parallel.


## P4-T05 — Scan-session identity and cancellation ownership

- Status: Complete.
- Red: ScanSessionCoordinatorTests failed to compile because ScanSessionCoordinator did not exist.
- Green: added a main-actor ScanSessionCoordinator with opaque monotonic session IDs, duplicate-start rejection, current/stale checks, current-only finish, explicit cancellation, and session-bound child-task launch.
- Refactor: ScanViewModel now uses one session identity from scan start through understanding and conversation. The separate scanGeneration and personaBuildGeneration counters were removed.
- Task ownership: segmentation, thinking bubbles, visual-understanding/persona resolution, reply bubbles, and chat-response tasks register with the coordinator. Removal invalidates the identity and cancels every registered child. Completed children unregister immediately so repeated chat does not retain finished tasks.
- Stale-work guards: placement resolution/finalization, streamed bubbles, resolved persona transforms, post-face/pre-voice work, greeting application, chat response, voice, and final reply rendering all require the same current session ID after suspension points.
- Behavior preservation: duplicate scan rejection, explicit scan cancellation, centroid/fallback inputs, placement failure recovery, and pre-placement captured-image preservation remain green. Failed placement finishes its session so another scan can start.
- Focused tests: six coordinator contracts cover duplicate start, cancellation and replacement, stale finish, stale launch, registered child cancellation, and completed-task release. Existing ScanViewModel orchestration and presentation-characterization suites pass.
- Test-harness gap: a task-created ViewModel integration test attempted the real successful RealityKit placement path with suspended visual/chat continuations. Parallel simulator workers crashed/restarted and left the action hung before reaching the providers. The unstable file was removed rather than retained. Pure session contracts and existing pre-placement ViewModel tests are authoritative in CI; P4-T13 must verify removal during understanding/reply on a physical device.
- Simulator recovery: the interrupted runners left simulator clones unable to launch. The configured simulator was restarted, and the complete scheme passed with parallel testing disabled.
- Complete result: the full iOS scheme exited 0 with 113 Swift unit/contract cases and the KidaLaunchNavigationTests UI smoke. Only the carried UIRequiresFullScreen warning and non-failing LLDB debugger-store diagnostic appeared.
- Dead-code audit: reference search plus successful compile/tests prove every coordinator type/member and compatibility call site is live. Both superseded generation counters are absent. Preload and explicit personality-face rebuild tasks remain outside the coordinator by design; faceBuildGeneration still owns scene-entity replacement and belongs to P4-T11.
- Repository audit: no xcresult/rej/orig artifact exists in the workspace; the zero-byte remainder of the removed unstable test was detected and deleted during final status review; the Xcode PBX reorder was restored, git diff --check passed, the index remains unstaged, and one worktree remains authoritative.
- Exit: passed. P4-T06 is the next legal task; no task ran in parallel.

## P4-T06 — Frame capture and segmentation

- Status: Complete.
- Red: ScanFrameProcessorTests failed to compile because ScanFrameProcessor, ScanFrameCapturing, CapturedScanFrame, and ScanFrameResult did not exist.
- Green: added ScanFrameProcessor, which captures the frame, normalizes the guide point, invokes ObjectSegmenting, maps a segmentation centroid back to screen coordinates, and emits one typed result. CoreImageScanFrameCapturer now owns CVPixelBuffer to upright UIImage/JPEG conversion.
- Refactor: ScanViewModel delegates the complete slice and no longer imports CoreImage or calls the segmenter. App composition injects the processor while preserving the same SAM2 segmenter preparation and concrete default.
- Contracts: focused tests cover normalized center target, centroid placement, nil/provider-failure fallback, image/JPEG preservation, and cancellation. Existing ViewModel centroid/fallback/duplicate/stale contracts and composition tests pass.
- Plan/reality: ObjectSegmenting is intentionally nonthrowing and collapses provider failures to nil. The planned thrown-provider case therefore does not exist; cancellation is the processor's throwing boundary, while nil remains the provider-failure contract. The port was not expanded merely to manufacture a test case.
- Compatibility: the same SAMAnchorMath functions, portrait .right orientation, JPEG quality 0.82, includePreview false, centroid projection, and guide-point fallback are retained.
- Dead-code evidence: reference search plus focused compilation/tests show every new type/member is live; the old ScanViewModel image helper, direct segmenter field, and CoreImage import are absent. No confirmed-unused task addition remains.
- Exit: passed. P4-T07 is the sole next legal task.

## P4-T07 — Placement and thinking lifecycle

- Status: Complete.
- Red: ScanPlacementAndThinkingCoordinatorTests failed because both coordinators were absent.
- Green: ScanPlacementCoordinator now owns transform resolution and anchor placement through ARPlacementServicing. ThinkingMessageCoordinator owns phrase selection, initial/frame/hold timing, word and ellipsis frames, repetition, active-state checks, and cancellation.
- Refactor: ScanViewModel delegates placement and thinking mechanics; it retains only session predicates and rendering callbacks until the P4-T11 scene boundary. Exact scan/reply timing values and phrase catalogs are unchanged.
- Tests: focused contracts prove placement failure/success, point forwarding, one placement per transform, selected phrase frame order, timing, and inactive cleanup; existing ScanViewModel orchestration contracts pass.
- Dead-code evidence: the former ViewModel frame builder and direct placement-service field are absent; reference search and compilation prove both coordinators and every public/internal member are live.
- Exit: passed. P4-T08 is the sole next legal task.

## P4-T08 — Understanding, persona, and final-character policy

- Status: Complete.
- Red: ScanPersonaCoordinatorTests failed because ScanPersonaCoordinator was absent.
- Green: ScanPersonaCoordinator now owns the thinking persona, visual-understanding call, provider failure handling, retrieved/local fact fallback, persona generation, intelligence/fact enrichment, risk resolution, and final personality/emotion presentation data.
- Refactor: removed the duplicated inline buildPersona and makeThinkingPersona methods and the direct understanding dependency from ScanViewModel. The ViewModel applies one ResolvedScanCharacter only after current-session checks.
- Tests: provider success/facts/presentation policy, provider failure fallback, and thinking persona pass with the existing provider and persona policy regression suites.
- Behavior: Mac-to-Gemini cascade order remains in composition; cancellation remains stale-session rejection; greeting, voice preparation, transform sequence, and visual timing remain unchanged.
- Dead-code evidence: reference search plus compilation confirm the old builder and direct understanding field are gone and every new coordinator/result member is live.
- Exit: passed. P4-T09 is the sole next legal task.

## P4-T09 — ConversationCoordinator

- Status: Complete.
- Red: ConversationCoordinatorTests failed because ConversationCoordinator was absent.
- Green: ConversationCoordinator now trims/rejects input, owns per-scan ordered history, blocks duplicate in-flight requests, calls PersonaGenerating with prior history, records grounded object replies, rejects cancelled output, and resets.
- Refactor: ScanViewModel no longer stores ChatMessage history or calls makeResponse directly; it maps accepted responses to scene, voice, and presentation state after session checks.
- Tests: empty input, two-turn ordering, duplicate send, cancellation, and reset pass with existing conversation safety and grounded-chat adapter suites.
- Behavior: current message guards, safety/fallback generation, visual/voice ordering, session invalidation, and history reset on persona/removal are preserved.
- Dead-code evidence: reference search plus compilation show no ViewModel history field or old response call remains; coordinator state/methods are all exercised.
- Exit: passed. P4-T10 is the sole next legal task.

## P4-T10 — CollectionSavingUseCase

- Status: Complete.
- Red: CollectionSavingUseCaseTests failed because the use case and typed save input/result/error contracts were absent.
- Green: CollectionSavingUseCase now owns sticker generation/cache, segmentation inputs, raw-only fallback, stale/cancellation gates, and ScannedItemStoring.add. Repository failures propagate.
- Refactor: ScanViewModel delegates save/sticker operations and maps typed save state; ScanView supplies only the SwiftUI ModelContext-backed repository and presentation response. This adapter construction remains view-local because ModelContext is an environment value, not a global dependency.
- Tests: sticker+raw success, unavailable/missing-image raw fallback, repository failure, stale rejection, persistence compatibility, and save-state contracts pass.
- Behavior: missing/failed sticker still saves raw data; missing raw data remains a legal metadata record as before; successful save removes the character only after persistence.
- Dead-code evidence: the direct View repository.add and ViewModel sticker-service workflow are absent; all use-case fields/methods are referenced and tested.
- Exit: passed. P4-T11 is the sole next legal task.

## P4-T11 — CharacterSceneController boundary

- Status: Complete.
- Red/Green: scene lifecycle and injected fake-controller forwarding tests cover failed/successful/duplicate placement, opaque scene identity, neutral-face forwarding, expression/bubble forwarding, removal, and stale-scene invalidation.
- Green: CharacterSceneController owns AnchorEntity, face/bubble/container entities, face replacement generation, accessory state, factory calls, animation, expression, and cleanup. ScanViewModel holds only CharacterSceneID values during operations.
- Refactor: all app/UI/test placement callers use ARViewReference; public UI state uses hasPlacedCharacter/ScanViewState rather than AnchorEntity?. App composition injects CharacterSceneControlling.
- Characterization correction: focused tests revealed P4-T06 delayed capturedImageData until segmentation completed. ScanFrameProcessing now captures once synchronously and reuses that capture during async segmentation, restoring the established immediate-image and pre-placement cancellation behavior.
- Tests: CharacterSceneControllerTests, ScanFrameProcessorTests, ScanViewModelOrchestrationTests, and ScanViewModelStateCharacterizationTests pass.
- Dead-code evidence: ViewModel entity fields, faceBuildGeneration, scene factories/animations, and bubble entity methods are absent; reference search and focused compile/tests prove the new boundary is live.
- Exit: passed. P4-T12 is the sole next legal task.

## P4-T12 — Presentation adapter reduction

- Status: Complete.
- Green/refactor: ScanViewModel now stores CapturedImagePayload and accepts PixelBufferReference/ARViewReference, so its imports are only Combine, CoreGraphics, and Foundation. No ARKit, RealityKit, CoreVideo, CoreImage, UIKit, SwiftData, concrete service, or entity appears in the file.
- Removed confirmed compatibility/dead code: makeCollectionStickerData and the uncalled personality-change intent were removed after reference search and the complete unit target. Static phrase catalogs moved to ThinkingFlowCatalog.
- Responsibility result: the ViewModel publishes/derives presentation state, accepts UI intents, and maps collaborator outcomes to presentation/scene/voice events. Frame, placement, session, thinking mechanics, persona policy, chat history/model response, saving, and entity ownership have separate focused collaborators.
- Size/readability: ScanViewModel fell from the P4-T01 baseline of 925 lines (951 after early safety work) to 490 lines. The remaining code is presentation mapping and exact visible sequencing rather than platform construction/entity implementation.
- Tests: complete KidaTests target passes; boundary grep is empty; git diff --check passes.
- Dead-code evidence: source/reference search and successful whole-target compilation are the two evidence forms. No confirmed-unused P4-T12 member remains.
- Exit: passed. P4-T13 is the sole next legal task.

## P4-T13 — Physical-device smoke

- Status: Complete under the task acceptance clause for a documented device-action blocker; manual evidence remains pending.
- Device inventory: xcrun xctrace list devices reports Aji’s iPhone, iOS 26.6, UDID 00008150-001125983A01401C under Devices Offline. No compatible connected iPhone is available.
- Not falsely claimed: camera frame capture, AR raycast/placement, microphone/ASR, audio playback, local-network Mac provider, Gemini/ElevenLabs/sticker live calls, and physical collection/delete behavior were not executed.
- Required manual flow after reconnect/unlock/trust: launch signed Debug build; scan success; force/observe segmentation fallback; verify placement; neutral/thinking/final face and accessory; greeting; text and voice chat; remove during understanding and reply; save with sticker; save with sticker/provider unavailable; open collection; inspect raw/sticker images; delete; repeat with Mac, Gemini, ElevenLabs, and sticker unavailable as applicable.
- Privacy/configuration evidence required: record only device model, OS, provider availability, pass/fail, and timestamps; do not record keys, child speech/content, photos, or private network details.
- Stop condition satisfied: no compatible online device/service configuration. P4-T14 may run the technical closeout, but the phase summary/checkpoint must retain this unresolved manual gate.


## P4-T14 — Audit, validation, summary, and checkpoint request

- Status: Complete; Phase 4 is technically complete and awaits the human-only gates.
- Automated gates: `Server/tests` passed 75/75; the complete `Kida` iOS scheme passed with its UI launch/navigation smoke; the unsigned generic-iOS Debug build exited 0.
- Warning comparison: the final incremental actions emitted only the carried `UIRequiresFullScreen` warning and a non-failing LLDB `DebuggerVersionStore` diagnostic. No Phase 4-specific warning was introduced.
- ViewModel boundary: `ScanViewModel.swift` is 490 lines versus the 925-line P4-T01 baseline. Its only imports are Combine, CoreGraphics, and Foundation; boundary search finds no ARKit, RealityKit, CoreVideo, CoreImage, SwiftData, UIKit, `AnchorEntity`, `CVPixelBuffer`, `UIImage`, or concrete adapter construction.
- Ownership audit: typed presentation state, session identity/cancellation, frame processing, placement, thinking timing, persona resolution, conversation history/replies, saving, and RealityKit scene lifetime each have an explicit owner and focused tests.
- Dead-code evidence form 1 — references: repository-wide search finds live production/test references for every Phase 4 collaborator and no references to removed `makeCollectionStickerData` or `changePersonality` compatibility APIs.
- Dead-code evidence form 2 — executable gates: the complete iOS scheme and generic-device build compile the filesystem-synchronized target successfully. No confirmed-unused Phase 4 source, declaration, attribute, task-created `.orig`/`.rej`, or PBX-only reorder remains.
- Repository gate: branch `current-main` remains at human checkpoint `e2f21a9`; exactly one worktree exists; the index is empty; `git diff --check` passes. All Phase 4 changes remain unstaged and uncommitted.
- Plan versus reality: all ordered extractions were delivered. `ScanFrameProcessor` remained a focused collaborator rather than being folded into the session coordinator, and `CharacterSceneController` owns placement plus scene entities so application coordinators stay platform-neutral. A P4-T11 characterization test caught and corrected delayed image publication introduced during P4-T06.
- Carried gaps: grammar, onboarding persistence, hosted CI, Swift concurrency warnings, hybrid Vision default wiring, remote-only sticker behavior, silent TTS fallback, UI placeholders, and physical/provider validation remain explicitly owned by later work. No lower-priority product gap was silently changed.
- Manual gate at technical close: Aji’s iPhone 26.6 was offline. The later connected-device result is recorded below; remaining observations still must not include secrets, photos, child speech, or private network details.
- Checkpoint recommendation: human reviews the entire Phase 4 production/test/documentation scope and commits `refactor: extract scan workflow coordinators`. Codex did not stage or commit.


### P4-T13 follow-up — connected device and partial manual evidence

- Device: Aji’s iPhone, iOS 26.6.1, UDID ending `A01401C`; online on 2026-08-29.
- Current-source build: signed successfully with local development team `89FT575Q4C` and separate test bundle `com.dzikryaji.kida2`; installed and launched successfully. The tracked production team and bundle ID were not changed.
- Signing provenance: the original production identity could not provision because its Apple team account was unavailable on this Mac. The alternate test identity changes only signing/bundle identity, not source behavior.
- Confirmed observation: a blank/low-detail scan returned the safe generic label `object`, consistent with the visual-understanding fallback. This does not independently prove a nil segmentation mask, but it confirms the low-detail scan remains usable rather than failing recognition outright.
- Still unreported: ordinary-object placement; neutral/thinking/final transitions; persona accessory/expression; greeting text/audio; typed and voice chat; removal during suspended understanding/reply; save, collection inspection and deletion; and missing Mac/Gemini/ElevenLabs/sticker behavior.
- Human checkpoint: `56ca018f2917aff3536292ef73da911b453a94c3` (`refactor: extract scan workflow coordinators`) verified; author and committer are Dzikry Aji Santoso.
- Transition rule: Phase 5 remains locked until the user confirms these remaining observations passed or explicitly defers them with residual risk recorded.


### P4-T13 final user confirmation

- The user reported: `All remaining physical checks passed`.
- Accepted coverage: ordinary scan and placement; neutral/thinking/final character; persona accessory/expression; greeting text/audio; typed and voice chat; removal during understanding/reply without stale reappearance; save, collection inspection and delete; and missing Mac/Gemini/ElevenLabs/sticker usability.
- The earlier blank/low-detail scan returned the safe generic `object` fallback.
- No secrets, private images, child content, or private network details were recorded.
- Result: physical-device gate passed. Together with human checkpoint `56ca018`, Phase 4 is Complete and Phase 5 may begin sequentially at P5-T01.
