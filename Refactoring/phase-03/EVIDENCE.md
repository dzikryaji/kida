# Phase 3 Evidence — Infrastructure adapters

## P3-T01 — Checkpoint, baseline, findings, and ownership

- Date: 2026-08-28.
- Status: Complete.
- Human checkpoint: `c8c9dce3277da3e2706e8f834abc818b118bfc06`, subject `refactor: extract deterministic domain policies`, verified on `current-main`.
- Sequential preflight: Phase 2 technical tasks and summary are complete; checkpoint exists; index/tree are clean; exactly one worktree; no parallel agent/workstream.
- Evidence log: append results only after the relevant task becomes active.

### Reproducible baseline

- Server: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q` passed all 38 tests in 4.62 seconds.
- iOS: the complete `Kida` scheme test action on simulator `78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A` exited 0 with 42 tests passed, including the UI smoke test.
- Warning comparison: the known `AIDebugLogger`, SAM2 model/helper, Vision `CVPixelBuffer`/await, and `UIRequiresFullScreen` warnings reproduced. No new warning appeared.
- Repository gate: branch `current-main`; clean index and worktree before Phase 3 documentation activation; one registered worktree; Phase 2 checkpoint is the checked-out ancestor.

### Adapter ownership inventory

| Boundary / hotspot | Current ownership and construction | Phase 3 owner |
| --- | --- | --- |
| HTTP loading | `HTTPTransport.swift` is a two-method seam implemented directly by `URLSession`; providers map status and response errors themselves | P3-T02 |
| Mac understanding and question retrieval | `ObjectIntelligenceServices.swift` owns request encoding, auth, response mapping, configuration, errors, and retrieval; concrete defaults are built in the cascade and persona generator | P3-T03, then P3-T05/P3-T07 composition |
| Gemini understanding | The same 917-line file owns key/config lookup, request/response DTOs, sanitation, and error mapping | P3-T04 |
| Provider fallback | `CascadingVisualUnderstandingProvider` constructs Mac then Gemini by default; `ScanViewModel` constructs the cascade | P3-T05 |
| Local facts and intelligence DTOs | `ObjectFactStore`, retrieved-fact DTOs, provider DTOs, and configuration share the 917-line catch-all; `ScanViewModel` and persona generation construct fact stores directly | P3-T06 |
| Apple grounded chat | The 969-line `FoundationPersonaGenerator.swift` owns model session, tool retrieval/cache/fallback, grounding prompt construction, response validation, and compatibility protocol; `ScanViewModel` constructs it | P3-T07 |
| ElevenLabs and playback | The 270-line `ObjectVoice.swift` owns URLSession request/auth plus audio-session/player state; `ScanViewModel` constructs it | P3-T08 |
| SwiftData and images | `ScannedItemRepository` constructs `ImageRepository`; views construct the repository with a model context | P3-T09 |
| Server configuration and routing | The 1,154-line `kida_vlm_server.py` reads environment variables at import/runtime, parses CLI, owns the HTTP handler, and constructs a `ThreadingHTTPServer` | P3-T10; route composition remains compatible |
| Local/Tavily facts | `kida_vlm_server.py` owns fact loading/ranking, Tavily auth/SSL/request/cache/sanitation, and merge behavior | P3-T11 |
| MLX and heuristic VLM | `kida_vlm_server.py` owns subprocess invocation/fallback; the 367-line `mlx_vlm_runner.py` owns CLI, image preparation, command execution, extraction, and sanitation | P3-T12 |
| Sticker generation/cache | `kida_vlm_server.py` owns endpoint/warmup coordination; the 220-line `sticker_service.py` owns optional imports, backend/model singletons, inference, and rendering | P3-T13 |

### Earlier-finding disposition

| Finding | Disposition |
| --- | --- |
| GAP-0-01 actual-baseline discipline | Closed earlier; enforced by the checkpoint and fresh 38/42-test baseline in P3-T01 |
| GAP-0-02 optional Python dependency collection | Closed earlier; P3-T10/P3-T12/P3-T13 must preserve dependency-light import and test collection |
| GAP-0-03 / GAP-1-03 Swift concurrency warnings | Remain open and visible; P3-T07 owns persona-boundary warnings if touched, P3-T09 owns persistence warnings if any, and SAM/Vision/logger warnings otherwise remain for their later adapter/task owner |
| GAP-0-04 project path spelling | Closed operationally; every Phase 3 command continues using `kida.xcodeproj` |
| GAP-0-05 tracked Xcode user state | Deferred unchanged to Phase 7 proof-and-removal audit |
| GAP-1-01 heuristic grammar | Lower-priority product gap; preserve current fixture/contract during P3-T12, address only after refactoring with a failing policy test |
| GAP-1-02 onboarding persistence | Lower-priority product gap; no Phase 3 adapter owns it, so it remains deferred with UI-test/product-approval requirements |
| GAP-1-04 eager UI model startup | Closed earlier; Phase 3 must keep the smoke-test injection behavior green |
| GAP-1-05 hosted CI enforcement | Later tooling owner; local gates remain authoritative in Phase 3 |
| GAP-2-01 Swift/Python normalization parity | Closed in Phase 2; P3-T06/P3-T12 preserve the parity matrices |

- P3-T01 exit: passed. Every proposed extraction has one ordered task owner, and no known earlier finding is silently absorbed or lost.

## P3-T02 — HTTP transport and typed failure contracts

- Status: Complete.
- Red: `HTTPTransportTests` failed to compile because `HTTPTransportError` and `validatedData(for:)` did not exist. The failure was confined to the intended missing boundary.
- Green: added six focused tests for unchanged request pass-through, successful body return, non-HTTP response, HTTP status/body preservation, timeout, cancellation, and arbitrary injected failure. The focused suite passed all six tests.
- Refactor: centralized HTTP response validation and error mapping in `HTTPTransport`; Mac understanding, Mac question retrieval, and Gemini now consume validated data without casting `URLResponse` or duplicating status logic.
- Regression: the complete `KidaTests` target passed 47 tests; the existing provider cascade and injected-transport seam tests remained green.
- Warning comparison: only the carried `UIRequiresFullScreen` warning appeared in the quiet incremental run; no new P3-T02 warning was introduced.
- Unused-code audit: removed the now-unreferenced Mac and Gemini `badStatus` cases and switch arms. No P3-T02 declaration or test helper is unreferenced.
- Tooling incident: a failed mechanical transformation temporarily emptied `ObjectIntelligenceServices.swift`; the build caught it immediately. The file was restored exactly from `HEAD`, the reviewed three call-site edits were reapplied, and the full unit target passed. An unrelated Xcode project-section reorder was also removed.
- P3-T02 exit: passed. Failures are typed at one transport boundary, cancellation remains `CancellationError`, and cascade ordering/fallback implementation is unchanged.

## P3-T03 — MacVLM client extraction

- Status: Complete.
- Red: `MacVLMClientTests` failed to compile only because `MacVLMClient` did not exist.
- Green: five focused tests cover unavailable configuration, missing image, endpoint/method/timeout/auth/headers, encoded image/detector/focus payload, response mapping, malformed JSON, timeout, and server status/body propagation.
- Refactor: moved Mac object-understanding HTTP behavior and private DTOs into the 119-line `Infrastructure/Network/MacVLMClient.swift`; `ObjectIntelligenceServices.swift` fell from 917 baseline lines to 774 current lines.
- Compatibility: `MacVLMVisualUnderstandingProvider` is a temporary type alias, so the existing cascade and provider-seam tests keep their API until P3-T05 migrates composition.
- Scope: Mac question retrieval remains owned by P3-T07; shared configuration and remaining DTO placement remain owned by P3-T06.
- Regression: the complete `KidaTests` target passed 52 tests. The focused Mac and provider seam suites also passed together.
- Warning comparison: only the carried `UIRequiresFullScreen` warning appeared in the quiet run; no P3-T03 warning was introduced.
- Unused-code audit: each moved DTO is private and referenced by `MacVLMClient`; `VLMFocusRegion` and `ObjectFrameJPEGData` are module-internal only because both Mac and Gemini use them; the compatibility alias has live cascade/test callers.
- P3-T03 exit: passed. Mac understanding is independently testable and owns no cascade policy.

## P3-T04 — Gemini client extraction

- Status: Complete.
- Red: after correcting a nested test-macro mistake, `GeminiClientTests` failed to compile exclusively because `GeminiClient` did not exist.
- Green: five focused tests cover unavailable configuration, missing image, model path/API-key query, method/timeout/header, prompt/image/generation schema, label normalization, fenced JSON extraction, malformed/empty output, HTTP status/body, and cancellation.
- Refactor: moved Gemini HTTP/model-output behavior and all Gemini-only DTOs into the 215-line `Infrastructure/Network/GeminiClient.swift`; the original 917-line catch-all is now 562 lines.
- Compatibility: `GeminiVisualUnderstandingProvider` is a temporary type alias so the existing cascade remains unchanged until P3-T05.
- Scope: `GeminiConfiguration`, Gemini errors, and shared image encoding remain for P3-T06; no configuration behavior moved early.
- Regression: the complete `KidaTests` target passed 57 tests; the focused Gemini and provider-seam suites passed together.
- Characterization correction: `ObjectIntelligenceCard` normalizes `primaryLabel` but preserves `visualSummary` whitespace. The test now records that existing contract instead of changing behavior during extraction.
- Tooling incident: BSD `head` rejected a GNU-only argument and temporarily emptied the catch-all. The intended file was reconstructed deterministically from immutable `HEAD` with explicit P3-T02–P3-T04 transformations, audited, and validated by all 57 unit tests.
- Warning comparison: only the carried `UIRequiresFullScreen` warning appeared in quiet runs; no P3-T04 warning was introduced.
- Unused-code audit: every Gemini-only DTO is private to and referenced by `GeminiClient`; the compatibility alias has a live cascade caller; no duplicate Gemini implementation remains.
- P3-T04 exit: passed. Gemini is independently testable and owns no cascade policy.

## P3-T05 — Cascading visual-understanding provider

- Status: Complete.
- Red: five new branch tests passed against existing behavior; `cancellationStopsCascade` alone failed because cancellation was swallowed and fallback started.
- Green: six focused tests now prove unavailable skipping, first-success short-circuit, exact ordinary-failure order, last-error propagation, no-provider error, and cancellation termination.
- Behavior correction: `CancellationError` now propagates immediately and does not start another external request. Ordinary provider failure order remains Mac→Gemini and is unchanged.
- Refactor: moved the application port, result DTO, cascade, and availability error into the 66-line `Application/VisualUnderstanding/CascadingVisualUnderstandingProvider.swift`.
- Composition: `ScanViewModel` now explicitly constructs `[MacVLMClient(), GeminiClient()]`; the cascade no longer creates concrete infrastructure dependencies.
- Compatibility cleanup: updated the remaining provider-seam caller to `MacVLMClient` and removed both provider-name aliases after composition migrated.
- Regression: focused cascade, provider seam, and scan orchestration suites passed; the complete `KidaTests` target passed 63 tests.
- Warning comparison: only the carried `UIRequiresFullScreen` warning appeared in quiet runs; no P3-T05 warning was introduced.
- Unused-code audit: every cascade declaration has production/test callers; no zero-argument cascade construction or compatibility alias remains.
- P3-T05 exit: passed. Provider order is explicit at composition, ordinary fallback is preserved, and cancellation no longer causes unnecessary fallback work.

## P3-T06 — Object facts, DTOs, and visual configuration

- Status: Complete.
- Red: configuration/DTO tests failed to compile only because dictionary-based Mac/Gemini parsers did not exist; existing fact tests remained the ranking/fallback characterization.
- Green: four new tests cover Mac URL/token/timeout trimming/defaults/placeholders, Gemini key/model trimming/pinned default/placeholders, and retrieved-fact Codable/prompt shape; two fact ranking/fallback tests remain green.
- Refactor: split configuration/errors (108 lines), shared JPEG encoding (46), local fact storage (259), and retrieved-fact DTOs (29) into focused infrastructure/application files.
- Compatibility: explicit `MacVLMConfiguration(baseURL:token:timeout:)` and `GeminiConfiguration(apiKey:modelID:)` initializers preserve all existing client/test construction; `load()` delegates to deterministic parsers with the same Bundle values/defaults.
- Plan-versus-reality: no visual-understanding cache existed in this block, so no cache was invented. Later tasks retain ownership of actual tool/sticker caches.
- Regression: focused configuration/DTO/fact/Mac/Gemini suites passed; the complete `KidaTests` target passed 67 tests.
- Warning comparison: only the carried `UIRequiresFullScreen` warning appeared in quiet runs; no P3-T06 warning was introduced.
- Unused-code audit: every moved declaration has unique ownership and live references; duplicate declarations and extraction artifacts are absent.
- P3-T06 exit: passed. The former 493-line residual catch-all is a 76-line Mac question-retrieval adapter pending P3-T07.

## P3-T07 — Apple grounded chat, search tool, and validator

- Status: Complete.

### Red / Green / Refactor evidence

- Red 1: `GroundedChatAdapterTests` failed to compile because `GroundedChatServing`, the facade initializer seam, `GeneratedResponseValidator`, and `GeneratedResponseValidationError` did not exist. This isolated unavailable/error routing and validation ownership.
- Red 2: `ObjectFactSearchServiceTests` failed to compile because `ObjectFactRetrieving` and `ObjectFactSearchService` did not exist. After the first green, the cache case exposed that the generic cleaned question is deliberately answered from a populated card; the fixture was corrected to omit the card while a separate test protects card-first behavior.
- Red 3: the cancellation contract failed because remote `CancellationError` was swallowed and local fallback started. The smallest correction makes search throwing, rethrows cancellation, and retains local fallback for ordinary errors.
- Red 4: structured-recovery characterization failed to compile because the extracted Apple adapter did not expose a testable recovery seam. `recoverResponse(fromDebugDescription:fullGrounding:fallbackText:)` now exercises the real structured recovery plus final validator.
- Green: six grounded-chat tests cover available success, unavailable short-circuit, service-error fallback, response normalization, ungrounded/unsafe/unsupported rejection, and structured decode recovery. Four fact-search tests cover question cleaning, normalized cache reuse, card-first lookup, ordinary local fallback, and cancellation termination.
- Refactor: `FoundationPersonaGenerator.swift` fell from 969 baseline lines to a 196-line compatibility facade. Apple availability/session/prompt/recovery/schema behavior is owned by `Infrastructure/AI/AppleGroundedChatService.swift`; the Foundation Models tool is a 43-line wrapper; deterministic request/card/cache/fallback orchestration is in `Application/Conversation/ObjectFactSearchService.swift`; final validation is in a 40-line collaborator; and the 76-line Mac question HTTP adapter moved from the obsolete catch-all filename to `Infrastructure/Network/MacObjectQuestionRetriever.swift`.
- Production composition: the facade constructs `AppleGroundedChatService` only inside its main-actor initializer. The Apple adapter constructs the concrete Mac and local fact retrievers at its infrastructure boundary; tests inject service/retriever fakes.
- Focused validation: grounded chat, fact search, conversation safety, and persona suites passed after extraction. The final complete `KidaTests` target passed 77/77 tests with zero failures or skips on simulator `78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A`.
- Warning comparison: the final quiet run emitted only the carried `UIRequiresFullScreen` warning. Actor-isolation warnings introduced during the first green were removed before completion.
- Behavior preserved: deterministic kid-safety guardrails, risk answers, model-unavailable/error fallback, card-before-network lookup, normalized cache keys, ordinary Mac-to-local fallback, grounding validation, recovery clamps/defaults, tool name/schema, and runtime facade construction remain intact.
- Intentional correction: cancellation now stops fact retrieval instead of starting local fallback, matching the already-recorded visual-provider cancellation rule.
- Unused/duplicate audit: `ObjectFactToolAudit`, `ToolBackedResponseError`, old decode ownership, old tool declarations, the unused extracted `safeSpokenText` wrapper, and the catch-all `ObjectIntelligenceServices.swift` path are absent. Searches show live production/test references for every new port, service, validator, cache, tool, and concrete retriever. Broader historical candidates remain owned by Phase 7.
- Repository hygiene: `git diff --check` passed; no `.orig`/`.rej` artifacts remain; Xcode’s PBX section reorder was restored to `HEAD`; nothing was staged or committed.
- P3-T07 exit: passed. Model session, tool retrieval, and response validation now have distinct ownership and independent tests.

## P3-T08 — ElevenLabs voice synthesis and audio playback

- Status: Complete.

### Red / Green / Refactor evidence

- Red: eleven new tests initially failed to compile only because the planned `VoiceSynthesizing`/`AudioPlaying` ports, `ElevenLabsVoiceService`, injectable `ObjectVoice` composition, and audio-player seam did not exist.
- Green — synthesis: five `ElevenLabsVoiceServiceTests` cover missing/placeholder configuration, exact endpoint/method/timeout/auth/accept/content headers, trimmed JSON text, multilingual model and family settings, gender/emotion voice selection, preferred-status fallback, typed final status/body failure, cancellation propagation, and empty-text short-circuiting.
- Green — playback: three `AudioPlaybackServiceTests` cover audio-session activation failure, player-construction failure, `play()` failure, replacement stopping the prior player, and explicit stop behavior.
- Green — coordinator: three `ObjectVoiceCoordinatorTests` cover scan-time persona voice locking, stale-generation rejection, playback-failure propagation, unavailable synthesis, and synthesis-error fallback to `nil`.
- Refactor: the 270-line `ObjectVoice.swift` hotspot is now a 105-line compatibility coordinator. Network synthesis is owned by `Infrastructure/Network/ElevenLabsVoiceService.swift`; AV session/player state is owned by `Infrastructure/Audio/AVAudioPlaybackService.swift`; application ports are the dependency-light `VoiceSynthesizing` and `AudioPlaying` protocols.
- Boundary ownership: the application playback port exposes only `play(Data)` and `stop()`. The AV-specific player-control seam (`volume`, `duration`, `prepareToPlay`) remains beside the AV adapter and does not leak into the application layer.
- Composition compatibility: `ObjectVoice()` still supplies ElevenLabs synthesis and AV playback defaults, while tests can inject each dependency independently. Existing `prepareSpeech`, `play`, `speak`, and `ObjectVoicing` entry points remain available.
- Behavior preserved: API key lookup and placeholder rejection, preferred/fallback voice IDs, request schema and settings, ordinary status fallback, scan-time persona identity, synthesis generation invalidation, stop-before-prepare, unavailable/error `nil` behavior, and boolean playback results remain intact.
- Cancellation/error contract: the network adapter propagates cancellation and transport failures; final unacceptable HTTP responses retain typed status/body evidence. The compatibility coordinator continues translating synthesis errors to `nil`, so the app-facing behavior is unchanged.
- Intentional parameter treatment: persona-based preparation keeps the external `emotion:` label for compatibility but explicitly ignores its local value because the captured persona must lock voice identity. The coordinator test protects this rule, so the parameter is not accidentally dead or misleading.
- Focused validation: the finalized playback/coordinator suites passed all six tests after the boundary-ownership cleanup. Earlier combined focused validation passed all eleven new tests plus provider-seam and scan-orchestration regressions.
- Full regression: `xcodebuild test -quiet -project kida.xcodeproj -scheme Kida -destination 'platform=iOS Simulator,id=78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A' -only-testing:KidaTests CODE_SIGNING_ALLOWED=NO` passed 88/88 tests with zero failures, skips, or expected failures.
- Warning comparison: the final quiet run emitted only the carried `UIRequiresFullScreen` deprecation warning. No P3-T08 warning was introduced.
- Unused/duplicate audit: every new production type has a live production or test reference; synthesis request/auth/voice/status code is absent from the coordinator; playback state is absent from the network adapter; no duplicate voice implementation or extraction artifact remains. Historical `speak` compatibility candidates remain assigned to the Phase 7 proof-and-removal audit.
- Server scope: no server file or contract changed in P3-T08.
- Repository policy: nothing was staged or committed. The phase-level human commit recommendation remains deferred until P3-T14.
- P3-T08 exit: passed. Voice networking and audio playback now fail and test independently; P3-T09 is active but has not started.

## P3-T09 — SwiftData and filesystem persistence adapters

- Status: Complete.
- Red: four persistence tests failed to compile because the explicit `SwiftDataScannedItemRepository` and `FileImageRepository` adapters did not exist. Two mechanical test-patch truncations were repaired before accepting this architectural Red result.
- Green: tests cover an in-memory SwiftData add/fetch/sort/search/update round trip, unchanged `ScannedItem` fields, PNG/JPEG/fallback filename extensions, filename-only storage, missing-file behavior, replacement, single/batch deletion and associated-file cleanup, and the historical `nil` file-write failure contract.
- Refactor: moved `ScannedItemStoring` and the new `ImageStoring` port to `Application/Persistence`; renamed concrete adapters to `SwiftDataScannedItemRepository` and `FileImageRepository` under `Infrastructure/Persistence`; updated the two view composition sites; removed the superseded generic repository files.
- Compatibility: the `ScannedItem` entity name, unique `id`, `imagePath`, `imageSegmentedPath`, `itemDescription`, `objectName`, and `date` fields are unchanged. The default `ScannedImages` documents-directory and filename formats remain unchanged.
- Dependency direction: the SwiftData adapter depends on the `ImageStoring` application port rather than the concrete filesystem adapter; production defaults still construct `FileImageRepository` at composition.
- Regression: the complete `KidaTests` target passed 92/92 tests with zero failures or skips. Only the carried `UIRequiresFullScreen` warning appeared.
- Unused/duplicate audit: no live `ImageRepository` or `ScannedItemRepository` symbol remains; every new port and adapter has production/test callers; no patch artifact remains.
- Server scope: no server file or contract changed.
- Repository policy: `git diff --check` passed, Xcode project reordering was restored, and nothing was staged or committed.
- P3-T09 exit: passed. P3-T10 is active but had not started when this evidence was written.

## P3-T10 — Server configuration

- Status: Complete.
- Baseline: all 38 server tests passed before the task.
- Red: configuration tests failed collection because `kida_config` did not exist.
- Green: thirteen tests cover exact defaults, trimming, Kida/legacy Tavily precedence, secret placeholders, the complete historical false-value matrix, typed invalid integer/float failures, CLI-over-environment precedence, and input-map immutability.
- Refactor: added the dependency-light `Server/kida_config.py` dataclass/parser and removed inline environment/argparse ownership from `kida_vlm_server.py`. Runtime call sites now consume named configuration fields.
- Compatibility: `KIDA_VLM_HOST`, `KIDA_VLM_PORT`, `KIDA_VLM_SERVER_TOKEN`, `KIDA_FASTVLM_TIMEOUT`, `KIDA_FASTVLM_COMMAND`, `KIDA_VLM_SOURCE`, both Tavily key names, Tavily timeout/TTL, sticker warmup/model, and all four CLI flags retain their names/defaults. CLI values still override environment values.
- Intentional correction: unresolved secret placeholders are unavailable, and a placeholder Kida Tavily key now permits the legacy key fallback; recorded as D-0008.
- Optional-dependency gate: `kida_config.py` imports only Python standard-library modules and performs no network, model, fact-file, or sticker import.
- Regression: configuration plus HTTP tests passed 22/22; the complete server suite passed 51/51 in 4.59 seconds; both configuration and server modules compile.
- Unused/duplicate audit: `kida_vlm_server.py` contains no direct environment or argparse parsing; the former timeout/TTL globals are absent; every configuration field has a runtime or test reference.
- Repository policy: no artifact, staged file, or commit was created.
- P3-T10 exit: passed. P3-T11 is active but had not started when this evidence was written.

## P3-T11 — Server local-fact and Tavily adapters

- Status: Complete.
- Red: the focused suite failed collection because `LocalFactStore`, `TavilyFactRetriever`, and `FactRetrievalService` did not exist.
- Green: five tests cover alias ranking and unknown fallback, exact Tavily URL/auth/timeout/safe-search/query payload, response/source sanitation, cache hit behavior, no-key behavior, unsafe/high-risk skipping, transport failure, and local/remote merge/source policy.
- Refactor: moved JSON loading/ranking to `local_fact_store.py`, Tavily network/cache/SSL behavior to `tavily_fact_retriever.py`, and ports/sanitation/merge/fallback policy to `fact_retrieval.py`. The HTTP server now constructs and consumes these collaborators at its composition root.
- Hotspot movement: `kida_vlm_server.py` fell from 1,154 baseline lines to 779 lines. The extracted files are focused at 68, 200, and 220 lines.
- Compatibility: local fact schema/ranking/fallback prose, Tavily endpoint/payload/timeout/cache TTL, optional certifi behavior, question/scan cache prefixes, merged payload/source fields, handlers, routes, and fixtures remain intact.
- Intentional safety correction: card `riskLevel` and visible evidence now participate in the high-risk Tavily gate; recorded as D-0009.
- Regression: focused adapter/HTTP suites passed 14/14; the complete server suite passed 56/56 in 4.61 seconds; all four affected modules compile.
- Unused/duplicate audit: the old server fact/Tavily functions, global fact list/cache, timeout globals, and confirmed-unused `lower` local are absent; every new adapter, service, and protocol has live composition/test references.
- Repository policy: `git diff --check` passed; no artifacts, staged files, or commits remain.
- P3-T11 exit: passed. P3-T12 is active but had not started when this evidence was written.

## P3-T12 — Server MLX subprocess and heuristic adapters

- Status: Complete.
- Red: after repairing a malformed JSON fixture string, the focused suite failed collection only because `fastvlm_subprocess` and `heuristic_card_provider` did not exist.
- Green: seven focused tests cover no-command availability, shell command parsing, `{image}`/`{prompt}` substitution, fallback argument appending, temporary image/prompt contents, explicit/default timeout forwarding, nested/noisy stdout JSON, empty/malformed output, nonzero exit status with stdout/stderr evidence, heuristic safe/high-risk cards, the known grammar gap, and `mlx_vlm_runner.py` CLI/model compatibility.
- Refactor: moved prompt construction and subprocess execution to `FastVLMSubprocessAdapter`; moved heuristic classification, fallback-card creation, and shared sanitation to `HeuristicCardProvider`. The HTTP handler now composes and calls those adapters.
- Hotspot movement: `kida_vlm_server.py` fell from 779 pre-task lines to 297 lines. The extracted subprocess and heuristic modules are 152 and 388 lines; the independent 367-line `mlx_vlm_runner.py` remains unchanged.
- Compatibility: command placeholders, appended image/`--prompt` arguments, temporary filenames, timeout, failure text, nested `objectIntelligence` decoding, routes, response payloads, heuristic card policy, and public normalization/sanitation test seams remain unchanged.
- Runner compatibility: `mlx_vlm_runner.py` still accepts `--prompt` as the alias for `--prompt-file`, reads `KIDA_MLX_MAX_TOKENS`, and rejects a missing model through its existing CLI contract.
- Known gap: GAP-1-01 remains characterized, not fixed: an unknown heuristic object still produces “It looks like a object.” and “as a object.”. This preserves lower-priority gap ordering for a later failing product-policy test.
- Optional-dependency gate: neither extracted module imports MLX/model packages. A missing FastVLM command returns unavailable without invoking a subprocess, so server import and tests remain dependency-light.
- Focused validation: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests/test_vlm_adapters.py -q` passed 7/7.
- Full regression: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q` passed 63/63 in 4.65 seconds; the three affected modules compile.
- Unused/duplicate audit: subprocess/prompt/heuristic implementations occur only in their owning modules; the old `run_fastvlm` symbol is absent; every server compatibility export is referenced by policy/fixture tests; the one unused `fallback_card` server import was removed.
- Hygiene: `git diff --check` passed; no `.orig`, `.rej`, or `.bak` artifact exists; nothing was staged or committed.
- P3-T12 exit: passed. P3-T13 is active but had not started when this evidence was written.
## P3-T13 — Server sticker adapter and cache

- Status: Complete.
- Red: the focused suite failed collection only because the planned `sticker_adapter` and `sticker_cache` modules did not exist.
- Green: twelve focused tests cover cache misses/hits/LRU promotion/eviction/capacity validation, optional module import failure, backend absence, warmup forwarding and failure, generation success/failure, exact endpoint payload/model source, cache-before-inference behavior, and disabled/ready/unavailable/failed warmup status branches.
- Refactor: added lazy `StickerAdapter` composition with typed module/backend failures; extracted a dependency-light, thread-safe `StickerResultCache`; redirected health, startup warmup, and endpoint generation through the adapter; retained BiRefNet/rembg/torch model work inside `sticker_service.py`.
- Compatibility: `/object/sticker`, pre-request 501 behavior, install guidance, successful PNG/base64/width/height/source payload, `KIDA_STICKER_WARMUP`, `KIDA_STICKER_MODEL`, backend-selection environment variables, background warmup status, SHA-256 cache key, 64-entry capacity, and LRU semantics remain intact.
- Optional-dependency gate: a fresh process imports `kida_vlm_server` without importing `sticker_service`, `rembg`, or `torch`; unavailable extras do not break server import/startup.
- Focused validation: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests/test_sticker_adapters.py Server/tests/test_api.py -q` passed 21/21.
- Full regression: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q` passed 75/75 in 5.14 seconds; all four affected modules compile.
- Unused/duplicate audit: inline `_CACHE_LOCK`/`_CACHE_MAX` ownership and direct production `sticker_service` imports are absent from the HTTP server; adapter/cache declarations have production and focused-test references.
- Hygiene: three generated `.orig` backups from failed patch applications were identified and removed; the final artifact search and `git diff --check` pass; nothing was staged or committed.
- P3-T13 exit: passed. P3-T14 is active but had not started when this evidence was written.
## P3-T14 — Final audit, validation, summary, and checkpoint request

- Status: Technical task complete; Phase 3 awaits a human-created checkpoint.
- Sequential audit: P3-T01 through P3-T14 ran in order under one active-task lock, one worktree, and no parallel implementation stream.
- Catch-all audit: ObjectIntelligenceServices.swift is absent; FoundationPersonaGenerator.swift is 196 lines, ObjectVoice.swift is 105 lines, and kida_vlm_server.py is 289 lines. Remaining large ScanViewModel/ScanView/AR files are assigned to later phases rather than silently expanded into Phase 3.
- Composition/reference audit: every new Phase 3 port/adapter has a production construction or test reference; searches found no old ImageRepository, ScannedItemRepository, run_fastvlm, inline sticker-cache globals, or duplicated provider implementation. Two verified zero-byte repository remnants were removed.
- Server gate: /private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q passed 75/75 in 5.14 seconds.
- iOS gate: the complete Kida scheme test action passed 92/92 KidaTests plus KidaLaunchNavigationTests on simulator 78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A.
- Build gate: unsigned generic-iOS Debug build passed with CODE_SIGNING_ALLOWED=NO and isolated derived data.
- Warning gate: only carried SAM2 model/helper actor-isolation, Vision CVPixelBuffer/await, AIDebugLogger isolation, and UIRequiresFullScreen diagnostics reproduced; no Phase 3 warning was added.
- Launcher/startup gate: every Server/*.sh passes bash -n; kida_vlm_server.py and mlx_vlm_runner.py render --help; a fresh server import does not load sticker_service, rembg, or torch.
- Compatibility gate: ScannedItem.swift and project settings have no Phase 3 diff; routes, fixtures, provider order, public environment names, CLI flags, launchers, image filenames, and policy matrices remain covered and green.
- Repository gate: branch current-main; exactly one worktree; index empty; Xcode PBX reorder restored to HEAD; generated .orig/.rej/.bak and .DS_Store artifacts absent; git diff --check passes; Codex staged and committed nothing.
- Architecture reconciliation: APP_ARCHITECTURE.md now records the Phase 1/2 checkpoints, pending Phase 3 state, Application/Infrastructure layout, current client/server adapter ownership, names, known gaps, replication behavior, and final 75/92+UI/build evidence. The initiative-wide final reconciliation remains mandatory after all phases.
- Summary: phase-03/SUMMARY.md records delivered boundaries, TDD/final gates, plan-versus-reality, prior-gap disposition, honest quality scores, rollback, and sequential Phase 4 recommendations.
- Score result: product architecture 8.0, folder organization 8.0, MVVM 6.0, SOLID 8.0, readability 7.5, and prototype practicality 8.5. Phase 4 must raise MVVM/readability; no claim is made that the whole initiative is already complete.
- Known gaps: GAP-1-01 grammar and GAP-1-02 onboarding remain lower-priority; GAP-0-03/GAP-1-03 warnings and GAP-1-05 CI remain open; GAP-2-01 parity remains closed.
- Human checkpoint required: recommended message is “refactor: split external service adapters”. Until that user-created commit is verified, Phase 3 is Awaiting human checkpoint and Phase 4 must not start.
## Phase 3 human checkpoint

- Status: Verified.
- Commit: e2f21a93f60d224edafd3ab238ee1b9d1f1967f5, subject “refactor: split external service adapters”.
- Provenance: author and committer are Dzikry Aji Santoso.
- Repository gate: current-main, clean worktree and index, exactly one registered worktree, and the checkpoint is HEAD.
- Result: the last Phase 3 exit checkbox is satisfied; Phase 3 is Complete and D-0010 authorizes strictly sequential Phase 4 preparation.
