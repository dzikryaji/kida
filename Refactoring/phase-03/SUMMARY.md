# Phase 3 Summary — Split infrastructure adapters

- Date: 2026-08-29
- Status: Technical work complete; awaiting the required human-created Phase 3 checkpoint.
- Completed tasks: P3-T01 through P3-T14, strictly sequential.
- Human commit: not created by Codex; the phase remains open until the maintainer commits and the checkpoint is verified.

## Delivered boundaries

### iOS

- HTTPTransport now owns typed HTTP response and failure mapping.
- MacVLMClient and GeminiClient independently own request/response DTOs and visual-understanding behavior.
- CascadingVisualUnderstandingProvider owns Mac→Gemini availability, ordering, ordinary fallback, and cancellation semantics.
- Object facts, retrieved-fact DTOs, configuration, and application ports have focused Application/Infrastructure homes.
- AppleGroundedChatService, ObjectFactSearchTool, GeneratedResponseValidator, and fact-search/cache policy no longer share the 969-line persona generator.
- ElevenLabsVoiceService and AVAudioPlaybackService separate synthesis networking from audio-session/player state; ObjectVoice is a 105-line compatibility coordinator.
- SwiftDataScannedItemRepository and FileImageRepository implement application persistence ports while preserving the ScannedItem schema and filenames.
- The 917-line ObjectIntelligenceServices.swift and superseded repository files are removed.

### Server

- kida_config.py owns environment and CLI configuration without model/network side effects.
- local_fact_store.py, tavily_fact_retriever.py, and fact_retrieval.py separate local data, optional remote transport/cache, and merge/safety policy.
- fastvlm_subprocess.py owns prompt files, command invocation, timeout/error handling, and stdout JSON extraction.
- heuristic_card_provider.py owns heuristic classification, fallback cards, and card sanitation while retaining shared kida_policy normalization.
- sticker_adapter.py lazily loads optional sticker capabilities; sticker_cache.py owns the thread-safe LRU.
- kida_vlm_server.py fell from 1,154 baseline lines to 289 and now primarily owns HTTP routing and composition.

## TDD and final validation

- Every behavior-bearing extraction recorded a focused Red state before its Green implementation; task evidence preserves corrections where malformed/mechanical test edits had to be repaired first.
- Server final gate: 75/75 pytest cases passed in 5.14 seconds.
- iOS final gate: 92/92 Swift unit/contract tests and the KidaLaunchNavigationTests UI smoke passed in one complete scheme test action.
- Unsigned generic-device Debug build passed with isolated derived data.
- All Server/*.sh files pass bash -n; both Python entry points render dependency-light --help.
- A fresh Python process imports kida_vlm_server without importing sticker_service, rembg, or torch.
- Warning comparison: only the carried SAM2 model/helper isolation, Vision CVPixelBuffer/missing-await, AIDebugLogger isolation, and UIRequiresFullScreen warnings remain. Phase 3 introduced no new warning.
- Repository gate: branch current-main, one worktree, empty index, no PBX ordering diff, no patch/metadata artifact, and git diff --check passes.
- Physical camera/AR, speech, model, external-provider, local-network, and sticker performance remain device/integration checks outside this dependency-light gate.

## Plan-versus-reality and gap review

- The intended provider split was achieved without a general dependency container. Concrete defaults remain at app/server composition points, keeping prototype setup simple.
- Existing tests showed cancellation should terminate both visual cascade and grounded fact retrieval. Phase 3 corrected those two races and recorded D-0007.
- Configuration tests exposed unresolved secret placeholders; rejecting them and permitting legacy Tavily fallback is recorded as D-0008.
- Tavily tests exposed that a card’s visible active-hazard evidence was not part of the remote gate; D-0009 closes that safety hole.
- P3-T09 initially left two zero-byte superseded repository files on disk. The final unused-file audit verified and removed them.
- Server extraction produced a 388-line heuristic-policy module and a 573-line Apple grounded-chat adapter. They are cohesive, tested owners rather than catch-all provider containers, but their internal readability should be reassessed when their policies change.
- No confirmed-unused Phase 3 declaration/file remains. Historical candidates such as comment-only AR factories, tracked user state, dormant hybrid segmentation, and compatibility entry points still require Phase 7’s two-source proof before deletion.

## Earlier finding disposition

| Finding | Phase 3 result |
| --- | --- |
| GAP-0-03 / GAP-1-03 Swift concurrency diagnostics | Open and reproduced unchanged; segmentation/logger owners remain later work |
| GAP-1-01 heuristic “a object” grammar | Open by priority; P3-T12 adds a characterization assertion and intentionally does not fix it |
| GAP-1-02 onboarding persistence | Open; presentation/product behavior is outside adapter scope |
| GAP-1-04 eager UI model startup | Remains closed; UI smoke still passes without production model preparation |
| GAP-1-05 hosted CI | Open; local gates are comprehensive but not remotely enforced |
| GAP-2-01 Swift/Python normalization parity | Remains closed; policy and fixture suites pass |
| Catch-all intelligence/provider ownership | Closed for Phase 3 scope |
| Confirmed-unused Phase 3 additions | None remain after reference, build, test, and artifact audits |

## Quality score after Phase 3

Scores remain qualitative and use the original plan rubric. They measure the current whole product, not only Phase 3 files.

| Aspect | Before initiative | After Phase 3 | Evidence | Main work remaining for 8/10 |
| --- | ---: | ---: | --- | --- |
| Product architecture | 7.0 | 8.0 | Domain/application/infrastructure boundaries, tested provider composition, typed failures | Split scan/conversation workflows; address warning-owned boundaries and selected product gaps |
| Folder organization | 7.0 | 8.0 | Catch-all service and generic repositories removed; ports/adapters have capability homes | Move remaining legacy/misplaced files only with Phase 7 evidence |
| MVVM adherence | 5.0 | 6.0 | ViewModel dependencies are substitutable and policy/providers moved out | ScanViewModel still owns the end-to-end scan/chat/save workflow; Phase 4 is required |
| SOLID adherence | 5.0 | 8.0 | Interface segregation, dependency inversion, focused clients, independent failure tests | Reduce remaining orchestration responsibilities and temporary facades |
| Readability | 6.0 | 7.5 | 917/969/270/1,154-line provider hotspots were split and named | ScanViewModel, ScanView, AR factory, and legacy/comment-only files remain large |
| Prototype practicality | 8.0 | 8.5 | Defaults and launchers remain simple; optional dependencies stay lazy; 168 automated checks pass | Add CI and run physical-device/provider validation without overbuilding deployment infrastructure |

The initiative-wide “all dimensions at least 8/10” objective is not yet achieved. Phase 4 should primarily raise MVVM and readability while protecting Phase 3 composition contracts.

## Sequential Phase 4 recommendation

1. Verify the human Phase 3 checkpoint, clean tree/index, one-worktree lock, and all carried findings.
2. Characterize the current ScanViewModel state transitions and visible outputs before moving code.
3. Introduce a typed scan state machine only where tests demonstrate current allowed/disallowed transitions.
4. Extract ScanSessionCoordinator one vertical slice at a time: identity/cancellation, frame/segmentation, placement, thinking, understanding/persona, then save.
5. Extract conversation orchestration only after scan-session behavior is green.
6. Keep ScanViewModel as presentation state/actions and preserve every injected Phase 3 port.
7. After each task, run focused tests, record Red/Green/Refactor evidence, audit unused compatibility code, and do not start the next task early.
8. Re-run complete server, Swift unit/UI, unsigned build, warnings, and architecture reconciliation at Phase 4 close.

Lower-priority known-gap fixes remain below Phase 4 refactoring unless a Phase 4 change directly owns the behavior and starts from a failing approved test.

## Recovery and checkpoint

No persistence schema, route, JSON fixture, public environment variable, launcher argument, provider order, or external payload was intentionally broken. Roll back Phase 3 as one human checkpoint if necessary; D-0007 through D-0009 identify the three intentional corrections that would also be reversed.

Recommended human commit:

refactor: split external service adapters

Include all Phase 3 client/server production files, tests, refactoring records, and the interim APP_ARCHITECTURE.md reconciliation. Codex did not stage or commit anything.
