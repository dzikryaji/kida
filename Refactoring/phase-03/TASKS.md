# Phase 3 Tasks — Split infrastructure adapters

## Phase status

- Status: Complete
- Goal: give each external system one focused, independently testable adapter while preserving runtime composition, contracts, persistence compatibility, provider order, fallbacks, and launcher behavior.
- Active task: None.
- Previous-phase gate: Phase 2 complete; human checkpoint `c8c9dce` verified.
- Execution: tasks below run strictly in listed order; no task, phase, agent, worktree, or repository implementation stream may run in parallel.

## Carried findings and constraints

- [x] Preserve all 42 iOS and 38 server tests plus Phase 2 policy/fixture matrices.
- [x] Keep GAP-0-03/GAP-1-03 concurrency warnings visible; fix only when the active adapter task owns the warned boundary and a test protects behavior.
- [x] Preserve lower-priority GAP-1-01 grammar and GAP-1-02 onboarding behavior.
- [x] Do not delete `HybridObjectSegmenter`, comment-only teaching code, tracked user state, assets, configuration, or other dead-code candidates; Phase 7 owns proof and removal.
- [x] Keep SwiftData entity name, fields, filenames, routes, environment variables, CLI arguments, launch scripts, provider order, retry/fallback behavior, and optional-dependency startup intact.
- [x] External dependencies are created only at composition roots; domain policy remains free of platform/network/model imports.
- [x] Every behavior-bearing task records Red, Green, Refactor and exact validation evidence.

## Sequential task checklist

### P3-T01 — Verify checkpoint, baseline, findings, and adapter ownership
- Status: Complete
- [x] Verify Phase 2 checkpoint scope, clean index/tree, branch, and one-worktree lock.
- [x] Re-run full server and iOS baseline suites.
- [x] Inventory iOS/server adapters, callers, concrete construction, imports, configuration, errors, and hotspot sizes.
- [x] Map every Phase 2 finding to an active Phase 3 task or later owner.
- Exit: reproducible green baseline and one target owner for every planned extraction.

### P3-T02 — Strengthen HTTP transport and typed failure contracts
- Status: Complete
- Red: cover request construction, status/body mapping, malformed response, timeout/cancellation, and injected transport failures.
- Green: introduce the smallest typed transport errors and response boundary.
- Refactor: keep URLSession details inside transport; preserve current provider fallback semantics.
- Exit: transport failures are typed and independently tested.

### P3-T03 — Extract MacVLM client
- Status: Complete
- Red: cover configuration availability, auth/headers, payload encoding, card decoding, malformed responses, timeout, and server errors.
- Green: move Mac request/response behavior from the catch-all service into `MacVLMClient`.
- Refactor: retain compatibility entry points only while callers migrate.
- Exit: Mac provider is independently testable and owns no cascade policy.

### P3-T04 — Extract Gemini client
- Status: Complete
- Red: cover key availability, request schema, image encoding, decode/sanitation, HTTP/model errors, and cancellation.
- Green: move Gemini behavior into `GeminiClient`.
- Refactor: isolate Gemini DTOs/configuration from application ports.
- Exit: Gemini provider is independently testable and owns no cascade policy.

### P3-T05 — Extract cascading visual-understanding provider
- Status: Complete
- Red: prove exact Mac→Gemini order, unavailable skipping, failure fallback, cancellation, and all-provider failure.
- Green: move cascade orchestration into `CascadingVisualUnderstandingProvider`.
- Refactor: composition constructs concrete providers; provider implementations do not construct each other.
- Exit: exact provider order and fallback remain green.

### P3-T06 — Extract object-fact store, DTOs, and visual configuration
- Status: Complete
- Red: protect ranking, unknown-object fallback, decoding, cache/config defaults, and card/fact DTO shapes.
- Green: move local facts, DTOs, and configuration into focused files.
- Refactor: remove duplicate declarations after all callers compile.
- Exit: local facts and configuration are dependency-light and independently tested.

### P3-T07 — Split Apple grounded-chat adapters
- Status: Complete
- Red: cover generated-response validation, grounding support, tool request cleaning/cache/fallback, model unavailability, and recovery.
- Green: extract `AppleGroundedChatService`, `ObjectFactSearchTool`, and `GeneratedResponseValidator`.
- Refactor: `FoundationPersonaGenerator` becomes a compatibility facade or is renamed when all callers migrate.
- Exit: model session, tool retrieval, and response validation have separate ownership.

### P3-T08 — Split ElevenLabs voice and audio playback
- Status: Complete
- Red: cover request/auth, voice selection, response errors, cancellation, audio-session/playback failure, and unavailable-key behavior.
- Green: extract `ElevenLabsVoiceService` and an audio playback boundary.
- Refactor: voice networking does not own playback state and composition preserves defaults.
- Exit: network synthesis and playback can fail/test independently.

### P3-T09 — Rename and split persistence adapters
- Status: Complete
- Red: protect SwiftData schema, entity round trips, image filename compatibility, delete semantics, missing-file behavior, and repository errors.
- Green: move persistence implementation/configuration to focused infrastructure files.
- Refactor: retain migration-compatible type/entity/filename contracts and application-facing ports.
- Exit: schema and saved collections remain compatible.

### P3-T10 — Extract server configuration
- Status: Complete
- Red: cover defaults, booleans/numbers, placeholders, invalid values, optional dependencies, and environment precedence.
- Green: move environment/CLI parsing into a dependency-light configuration module.
- Refactor: preserve every public environment variable and launcher argument.
- Exit: importing server configuration has no network/model side effect.

### P3-T11 — Extract server local-fact and Tavily adapters
- Status: Complete
- Red: cover local ranking/fallback, Tavily request/auth, timeout/error, cache, sanitation, and no-key behavior.
- Green: define a retrieval port and focused local/Tavily adapters.
- Refactor: application policy chooses fallback; adapters do not construct each other.
- Exit: retrieval adapters fail independently under tests.

### P3-T12 — Extract server MLX subprocess and heuristic adapters
- Status: Complete
- Red: cover command parsing, prompt/image files, timeout, exit status, stdout JSON, sanitation, missing command/model, and heuristic fallback.
- Green: move subprocess and heuristic behavior into focused adapters.
- Refactor: retain `mlx_vlm_runner.py` compatibility and shared `kida_policy` normalization.
- Exit: optional ML dependencies are not required by server tests/startup.

### P3-T13 — Extract server sticker adapter and cache
- Status: Complete
- Red: cover availability, warmup, request validation, cache hit/miss, generation failure, and optional-package absence.
- Green: move sticker backend/cache behind a focused adapter.
- Refactor: preserve endpoint payloads and warmup environment variables.
- Exit: sticker capability can be absent without breaking server import/startup.

### P3-T14 — Audit, validate, summarize, and request checkpoint
- Status: Complete
- [x] Audit catch-all files, duplicate compatibility declarations, imports, construction sites, and newly unused artifacts.
- [x] Run full server, Swift unit/UI, unsigned build, repository, warning, and launcher checks.
- [x] Compare all Phase 2 findings with Phase 3 outcomes.
- [x] Write summary, plan-versus-reality gap review, score movement, rollback, and Phase 4 recommendations.
- [x] Review/update `APP_ARCHITECTURE.md` as an interim snapshot; preserve mandatory final reconciliation.
- [x] Recommend exact commit scope/message; never stage or commit.
- Exit: technical Phase 3 gate passes and waits for a human checkpoint.

## Phase exit checklist

- [x] P3-T01 through P3-T14 completed strictly in order.
- [x] No catch-all iOS intelligence service owns multiple external providers.
- [x] Mac, Gemini, cascade, fact, chat/tool/validator, voice/playback, and persistence adapters test independently.
- [x] Server configuration, fact/Tavily, MLX/heuristic, and sticker adapters test independently.
- [x] Live external dependencies are created only by composition.
- [x] Transport failures map to typed errors without changing fallback behavior.
- [x] SwiftData schema, routes, environment variables, CLI, launchers, fixtures, and policy matrices remain compatible.
- [x] No confirmed-unused Phase 3 addition remains.
- [x] Full gates, summary, gap review, architecture review, and Phase 4 recommendations complete.
- [x] At least one human-created Phase 3 commit verified: `e2f21a9`.

## Commit policy

The executor never stages or commits. Suggested final message: `refactor: split external service adapters`.

