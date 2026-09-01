# Phase 4 Summary — Refactor scan and conversation orchestration

- Date: 2026-08-29
- Status: Complete; human checkpoint and physical-device checklist verified.
- Completed tasks: P4-T01 through P4-T14, strictly sequential.
- Starting checkpoint: `e2f21a93f60d224edafd3ab238ee1b9d1f1967f5` (`refactor: split external service adapters`).
- Phase 4 checkpoint: `56ca018f2917aff3536292ef73da911b453a94c3` (`refactor: extract scan workflow coordinators`), human-authored and verified.

## Delivered architecture

- `AppDependencies` and `ScanDependencies` form the app composition root; `ScanViewModel` no longer constructs concrete external adapters.
- `ScanPhase`, `ScanEvent`, and `ScanViewState` provide typed, guarded presentation transitions while retaining the characterized UI behavior.
- `ScanSessionCoordinator` owns scan identity, child tasks, cancellation, and stale-result rejection.
- `ScanFrameProcessor` and `CoreImageScanFrameCapturer` own frame capture, JPEG preservation, coordinate normalization, segmentation, centroid placement, and center fallback.
- `ScanPlacementCoordinator`, `ThinkingMessageCoordinator`, and `ScanPersonaCoordinator` own placement requests, deterministic thinking timing, understanding fallback, facts, and final persona policy.
- `ConversationCoordinator` owns per-scan history, duplicate reply rejection, model invocation, cancellation, and reset.
- `CollectionSavingUseCase` owns sticker/raw-image fallback, persistence input, stale-save rejection, and repository failures.
- `CharacterSceneController` owns RealityKit anchors/entities, neutral/final faces, accessories, bubbles, expressions, generations, and cleanup behind opaque references.
- `ScanViewModel` is now a 490-line presentation adapter that publishes state, accepts UI intents, and maps collaborator results to presentation/voice/scene effects. Its only imports are Combine, CoreGraphics, and Foundation.

## TDD and validation

- Each behavior-bearing task began with a missing-type, missing-behavior, or strengthened characterization test before the smallest Green implementation and cleanup.
- The final server gate passes 75/75 pytest cases.
- The complete iOS scheme passes, including the permission-independent launch/navigation UI smoke.
- The unsigned generic-iOS Debug build passes with isolated derived data.
- Boundary and reference searches, full compilation/tests, artifact inspection, `git diff --check`, empty index verification, and one-worktree verification pass.
- Only the carried `UIRequiresFullScreen` warning and non-failing LLDB debugger-store diagnostic appeared in final incremental gates.
- The current source was signed with a separate development bundle, installed, and launched on Aji’s iPhone with iOS 26.6.1. The user confirmed the full physical checklist passed, including blank/low-detail `object` fallback, ordinary scan, character transitions, text/voice chat, cancellation, save/collection/delete, and unavailable-provider behavior.

## Plan versus reality

- The plan’s primary objective was achieved: `ScanViewModel` no longer acts as the application container or owns RealityKit entities, provider construction, segmentation, persona policy, chat history, or persistence orchestration.
- A separate frame processor proved clearer than placing pixel-buffer/JPEG/segmentation mechanics directly in the session coordinator; session identity still governs its results.
- The scene boundary absorbed placement because the live placement result is a RealityKit anchor. Application-level placement/thinking/persona tests remain platform-neutral through protocols and opaque references.
- `ModelContext` repository construction remains in `ScanView`, because it is an environment-supplied UI adapter. Save policy and sequencing moved into the use case.
- The original P4-T06 implementation delayed captured-image publication until segmentation completed. P4-T11 characterization exposed the regression; capture is now synchronous and the same payload is reused by async segmentation.
- A real-device integration attempt could not run. The plan’s documented-blocker acceptance path was used without claiming success.

## Unused-code audit

Two independent evidence forms were required:

1. Repository-wide reference and boundary searches show every added Phase 4 type is used by production or focused tests; removed compatibility APIs and migrated ViewModel/entity implementations have no remaining references.
2. The complete iOS scheme and generic-device build compile the filesystem-synchronized target, while focused suites exercise each new collaborator.

`makeCollectionStickerData`, the uncalled personality-change intent, migrated generation/entity fields, direct service construction, and task-created patch backups were removed. No confirmed-unused Phase 4 code, class, file, property, attribute, or artifact remains. Historical factory/typealias, hybrid segmentation, UI placeholder, and compatibility candidates are not deleted without Phase 7’s two-source proof.

## Gap review

| Finding | Phase 4 disposition |
| --- | --- |
| ScanViewModel catch-all ownership | Closed for orchestration scope |
| Untyped/duplicated busy state | Closed through `ScanViewState`; compatibility booleans are derived |
| Concrete ViewModel construction | Closed through app composition |
| RealityKit entities in ViewModel | Closed through `CharacterSceneController` |
| GAP-0-03/GAP-1-03 Swift concurrency warnings | Open; remaining warnings belong to SAM/Vision/logger boundaries |
| GAP-1-01 heuristic “a object” grammar | Open at lower priority |
| GAP-1-02 onboarding persistence | Open at lower priority |
| GAP-1-05 hosted CI | Open for later tooling work |
| Default SAM path lacks Vision fallback | Open; behavior/documentation decision required |
| Sticker is remote-only and TTS fallback is silent | Open product gaps |
| Physical camera/AR/speech/provider validation | Pending user/device action |
| ScanView and legacy AR factory size/duplication | Deferred to sequential Phase 5 |

## Quality score after Phase 4

Scores use the original qualitative rubric and assess the whole product, not only edited files.

| Aspect | Before initiative | After Phase 3 | After Phase 4 | Evidence and remaining work |
| --- | ---: | ---: | ---: | --- |
| Product architecture | 7.0 | 8.0 | 8.5 | Composition and focused workflow owners are explicit; physical integration and later server packaging remain |
| Folder organization | 7.0 | 8.0 | 8.5 | New code lives under capability-specific Application/Infrastructure/Model/AR homes; Phase 5/7 must handle view/factory history carefully |
| MVVM adherence | 5.0 | 6.0 | 8.0 | ViewModel is presentation state/intents; `ScanView` still has UI composition work for Phase 5 |
| SOLID adherence | 5.0 | 8.0 | 8.5 | Small protocols, injected collaborators, focused policies, and test doubles replace concrete/catch-all ownership |
| Readability | 6.0 | 7.5 | 8.0 | The main ViewModel fell from 925 to 490 lines with named flows; large `ScanView` and AR factory remain |
| Prototype practicality | 8.0 | 8.5 | 8.5 | Production defaults remain one composition call and fallbacks stay usable; device validation and CI remain |

All requested dimensions now reach at least 8/10 on the documented rubric. These are evidence-based interim ratings, not a claim that the initiative is finished; Phases 5–7 and final architecture reconciliation must preserve or improve them.

## Sequential Phase 5 recommendation

Phase 5 is authorized: the human Phase 4 checkpoint and physical-device gate are verified.

1. Re-read this summary, P4-T13 manual checklist, Phase 3 findings, the master plan, and the interim architecture guide.
2. Verify branch/HEAD, empty index, one worktree, the human Phase 4 commit, and that no phase/task is active in parallel.
3. Create a detailed P5-T01 checklist before edits and characterize `ScanView`, `ARViewContainer`, `CharacterEntityFactory`, alternate factory files/typealiases, and every caller.
4. Run the complete baseline and capture physical-device evidence first when an iPhone is available.
5. Split `ScanView` by presentation responsibility one tested slice at a time; do not alter scan state contracts or visible timing.
6. Consolidate AR factory ownership only after two-source reference evidence and visual/physical characterization; preserve entity names, transforms, assets, and animation behavior.
7. After every task, record Red/Green/Refactor, unused-code evidence, findings, and the sole next legal task. Stop on ambiguous UX or visual behavior.
8. At phase close, rerun all server/iOS/build/repository gates, compare plan to outcomes, write the phase summary, update the interim architecture snapshot, and recommend—not create—the human commit.

Known-gap fixes stay below the refactoring work unless a Phase 5 owner directly encounters a blocking behavior and begins from an approved failing test.

## Recovery and checkpoint

No route, external payload, provider order, environment variable, persistence schema, filename behavior, asset-name contract, or visible scan/chat/save policy was intentionally broken. Phase 4 can be rolled back as one human checkpoint if review or device validation finds a regression.

Recommended human commit:

`refactor: extract scan workflow coordinators`

Include the Phase 4 client production files, tests, refactoring records, and interim `APP_ARCHITECTURE.md` reconciliation. Codex did not stage or commit anything.
