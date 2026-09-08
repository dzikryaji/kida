# Phase 6 Evidence — Modularize the Python server

## P6-T01 — Checkpoint, baseline, findings, and ownership

- Date: 2026-09-01.
- Status: Complete.
- Previous checkpoint: `dbf5da0cdc82de67925217e6747813ccfb5ffef0`, subject `refactor: simplify AR and presentation structure`, human-authored/committed by Dzikry Aji Santoso on `current-main`, with parent `56ca018`.
- Phase 5 gate: complete server/iOS/build and user-confirmed physical checks are recorded; the current pre-Phase-6 diff contains only the expected post-checkpoint Phase 5 closure records plus Phase 6 planning/state records.
- Sequential lock: P6-T01 ran as the only active task. The index is empty, exactly one worktree exists, and no parallel phase, task, agent, or implementation stream was detected.

### Reproducible baseline

- Server: `/private/tmp/KidaPhase5Venv/bin/python -m pytest Server/tests -q` passed 75/75 in 5.16 seconds.
- Syntax/import: all server Python compiled successfully with bytecode directed outside the repository; `kida_vlm_server` imported successfully while `PIL`, `torch`, `rembg`, and `mlx_vlm` were blocked.
- Launchers: `bash -n` passed for the FastVLM, MLX, SmolVLM, and model-download scripts.
- iOS: the complete `Kida` scheme passed with parallel testing disabled, including Swift and XCUITest targets.
- Unsigned build: isolated generic-iOS Debug build exited 0 with `CODE_SIGNING_ALLOWED=NO`.
- Diagnostics: only carried SAM/Vision/logger Swift-concurrency warnings, `UIRequiresFullScreen` deprecation, and non-failing LLDB debugger-store messages appeared. These are outside Phase 6 production scope and remain assigned to later audit/work.
- Repository: `git diff --check` passes; index empty; one worktree; no bytecode, `__pycache__`, coverage, PBX, patch, temporary, or secret artifact was introduced.

### Current transport and composition ownership

`Server/kida_vlm_server.py` is 289 lines and currently combines four responsibilities:

1. module-import composition of `LocalFactStore`, `TavilyFactRetriever`, `FactRetrievalService`, `FastVLMSubprocessAdapter`, `HeuristicCardProvider`, and `StickerAdapter` as process globals;
2. sticker warm-up state, timing, background-thread launch, availability and stderr reporting;
3. `BaseHTTPRequestHandler` transport, route recognition, authentication, JSON/base64 parsing, public error mapping, and response writing;
4. object-understanding, question-retrieval and sticker orchestration plus CLI/server startup.

The compatibility surface is live:

| Method/path | Auth | Current owner | Contract owner |
| --- | --- | --- | --- |
| `GET /health` | none | `KidaVLMHandler.do_GET` | P6-T02/T03/T07/T08 |
| `POST /object/understand` | optional configured token | `do_POST` inline orchestration | P6-T02–T04/T07/T08 |
| `POST /object/retrieve` | optional configured token | `handle_question_retrieval` | P6-T02/T03/T05/T07/T08 |
| `POST /object/sticker` | optional configured token | `handle_sticker` | P6-T02/T03/T06/T07/T08 |
| CLI/startup | n/a | `main` plus launch scripts | P6-T09–P6-T13 |

Protected requests accept either exact `Authorization: Bearer <token>` or `X-Kida-Token: <token>`; an empty configured token disables auth. Unknown routes use the standard-library 404 response. Application exceptions become JSON `{"error": ...}` with status 400, while unavailable sticker tiers return 501. P6-T02 must lock malformed-body and method/status/header details that current tests do not yet exhaust.

### Existing focused boundaries to preserve

Phase 3 already reduced the original server monolith. Phase 6 must build on these modules rather than rewrite them:

| Module | Lines | Current responsibility | Ordered owner |
| --- | ---: | --- | --- |
| `kida_config.py` | 99 | environment/CLI parsing and placeholder rejection | P6-T09 |
| `kida_policy.py` | 147 | pure normalization/risk/safety policy | P6-T09 |
| `fastvlm_subprocess.py` | 152 | subprocess/temporary-file VLM adapter | P6-T10 |
| `heuristic_card_provider.py` | 388 | heuristic card plus sanitation | P6-T04/P6-T10 |
| `fact_retrieval.py` | 220 | query/fact policy, ports and retrieval service | P6-T05/P6-T11 |
| `local_fact_store.py` | 68 | curated JSON adapter | P6-T11 |
| `tavily_fact_retriever.py` | 200 | remote HTTP/cache adapter | P6-T11 |
| `sticker_adapter.py` | 64 | lazy optional-module boundary | P6-T06/P6-T12 |
| `sticker_cache.py` | 61 | thread-safe LRU | P6-T12 |
| `sticker_service.py` | 224 | optional BiRefNet/rembg image backend | P6-T12 |
| `mlx_vlm_runner.py` | 367 | MLX-compatible CLI adapter | P6-T10 |
| `kida_vlm_server.py` | 289 | mixed transport/application/composition | P6-T02–P6-T08/P6-T13/P6-T14 |

No `kida_server` package exists yet. Direct imports of the current top-level modules are used by tests, the compatibility script, and launch commands. Package normalization must therefore retain wrappers or migrate callers in evidence-backed slices; deletion waits for the two-source gate.

### External and dynamic boundaries

- Filesystem: local facts JSON, temporary VLM image/prompt files, MLX input preparation, optional model paths.
- Subprocess: configured FastVLM command and MLX CLI compatibility runner.
- Network: standard-library HTTP server, Tavily HTTPS adapter, client loopback tests.
- Threads/state: threaded HTTP server, sticker warm-up daemon, sticker model lock, sticker LRU lock, Tavily in-memory TTL cache.
- Dynamic imports: `StickerAdapter` imports `sticker_service` lazily; sticker and MLX modules import Pillow/model libraries only inside runtime functions.
- Optional profiles: ordinary server import/tests require no Pillow, MLX, torch, rembg, or live Tavily/model dependency.
- Configuration: public `KIDA_*` names and legacy `TAVILY_API_KEY` are spread across configuration, launch scripts, MLX runner, and sticker backend. Phase 7 owns removal of any obsolete key; Phase 6 preserves all names.
- Secrets: only `Server/.env.example` is tracked. Local `.env` and `Supporting/Secrets.xcconfig` remain untracked/ignored.

### Test ownership and missing characterization

The 75-test suite already covers loopback happy paths, basic auth, 404, missing image, heuristic fallback, unsafe retrieval, unavailable sticker, shared fixtures, configuration parsing, policy parity, safety, retrieval adapters/cache, sticker adapters/cache/warm-up, subprocess VLM, heuristic sanitation, and MLX runner compatibility.

P6-T02 owns remaining pre-move coverage for malformed JSON/content length/base64 variants, wrong auth, unsupported methods, exact content headers, VLM exception/source suffix, card absent/present retrieval branches, sticker generation success/failure at the endpoint, and health warm-up variants. Later service tasks add transport-independent collaborator-failure contracts before moving each behavior.

### Finding and gap assignment

| Finding | Owner |
| --- | --- |
| Handler mixes transport, auth, validation, and three workflows | P6-T03–P6-T08 |
| Construction globals and per-request environment reads | P6-T09/P6-T13 |
| Existing focused top-level modules versus target package | P6-T09–P6-T13; preserve compatibility until proven removable |
| Ad hoc stderr prints may disclose uncontrolled exception text | P6-T14 safe diagnostics |
| Launchers/CLI are live compatibility entry points | P6-T02/P6-T13/P6-T15 |
| Optional dependency isolation | Every task; explicit P6-T06/P6-T10/P6-T12/P6-T15 gates |
| Development-grade HTTP stack, rate limiting, durable cache, production process manager | Lower-priority gap track; no Phase 6 framework/deployment change |
| Heuristic “a object” grammar | Lower-priority product gap; preserve contracts |
| Swift concurrency warnings | Phase 7 finding/owner review; outside server modularization |
| Repository-wide unused scripts/dependencies/config/resources | Phase 7 two-source audit |
| Hosted CI | Phase 8 |
| Final architecture reconciliation | Mandatory final initiative task; Phase 6 performs only an interim update |

### P6-T01 conclusion

The actual server is partly modular already, so Phase 6 will extract application/API ownership first and package existing focused modules only where dependency direction improves. The target diagram is guidance, not permission for churn. No production source changed in P6-T01.

P6-T01 passed. P6-T02 is the sole next legal task.

## P6-T02 — Endpoint and application-boundary characterization

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P6-T02 ran only after P6-T01 passed; no production movement or later-task work began.
- Characterization: existing behavior passed immediately, so this task used the plan's characterization path rather than manufacturing an implementation-coupled Red.
- Added endpoint evidence for exact JSON content type/length, complete health warm-up shape, wrong bearer/custom/plain auth variants, empty-token openness, GET/POST route mismatch, unsupported PUT behavior, malformed JSON, invalid Content-Length, invalid understand/sticker base64, VLM exception heuristic fallback, Tavily source suffix, child-question fallback with absent card, and sticker generation failure.
- Existing evidence continues to cover health dependency state, both valid auth headers, 404 routes, missing image, VLM-none heuristic fallback, missing/unsafe retrieval questions, sticker-unavailable 501, and sticker success metadata.
- Focused result: `Server/tests/test_api.py` now defines 17 test functions and executes 24 cases; all 24 passed.
- Full result: server suite increased from 75 to 90 tests; all 90 passed in 12.77 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. No fixture, endpoint, status, header, payload, public error, fallback, configuration, launcher, or production source changed.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, or temporary artifact.

## P6-T03 — Request and response schemas

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P6-T03 ran only after P6-T02 passed. No later Phase 6 task, phase, agent, worktree, or implementation stream ran concurrently.
- Red: `Server/tests/test_api_schemas.py` initially failed at collection with `ModuleNotFoundError: No module named 'kida_server'`, proving the requested package/schema boundary did not exist.
- Green: added the dependency-light `kida_server.api.schemas` module with frozen request models for understand, retrieval, and sticker requests plus pure builders for understanding, retrieval, sticker, health, and error responses.
- Handler migration: all three POST workflows and health now delegate base64 decoding, request field/default extraction, and response construction to schemas. Domain sanitation, retrieval safety/policy, orchestration, auth, transport, configuration reads, and status selection remain outside the schema module for their later ordered tasks.
- Purity: schema tests import no HTTP server, network client, model backend, configuration global, Pillow, MLX, torch, or rembg dependency.
- Focused result: schema plus loopback endpoint suites passed 34/34 in 12.19 seconds.
- Full result: server suite increased from 90 to 100 tests; all 100 passed in 12.77 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. The existing Xcode destination warning and `UIRequiresFullScreen` deprecation remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected to `/private/tmp/KidaPhase6Pycache`; fresh imports of `kida_server.api.schemas` and `kida_vlm_server` passed while `PIL`, `torch`, `rembg`, and `mlx_vlm` were actively blocked.
- Contract result: endpoint paths, methods, auth behavior, statuses, headers, camelCase keys, defaults, public errors, fallback order, environment variables, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T03 passed. P6-T04 is the sole next legal task.

## P6-T04 — Object-understanding application service

- Date: 2026-09-01.
- Status: Complete.
- Sequential lock: P6-T04 ran only after P6-T03 passed. No later Phase 6 task, phase, agent, worktree, or implementation stream ran concurrently.
- Red: the new focused suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.services'`, proving the application-service boundary did not exist.
- Green: added `ObjectUnderstandingService`, structural collaborator protocols, and an immutable result model. The service receives VLM, heuristic-card, scan-retrieval, VLM source, timeout, and failure-reporting dependencies explicitly.
- Behavior ownership: the service now owns configured VLM invocation, exception/none fallback, heuristic-card construction, sanitation, detector/card/alternative label candidates, scan retrieval, suggested-question separation, and `tavily+local` source suffix composition.
- Dependency direction: the service imports only Python standard-library modules. It imports no HTTP/API handler, concrete adapter, configuration module, network code, model package, or optional image dependency.
- Handler result: the understand branch decodes one `UnderstandRequest`, delegates it through one service call, maps the typed result through the P6-T03 response schema, and retains only existing 400 error mapping. Understanding policy no longer resides in the HTTP handler.
- Compatibility: composition remains temporarily in the compatibility entry point so current monkeypatch seams, per-request environment source, CLI-configured timeout, stderr text, and concrete adapter identities remain unchanged. P6-T13 owns final composition-root movement; P6-T14 owns safe diagnostics.
- Focused result: five service tests passed in 0.01 seconds. Combined service and loopback API suites passed 29/29 in 12.17 seconds.
- Full result: server suite increased from 100 to 105 tests; all 105 passed in 12.78 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh imports of the service and compatibility server passed while `PIL`, `torch`, `rembg`, and `mlx_vlm` were actively blocked.
- Hotspot result: `kida_vlm_server.py` fell from 290 post-P6-T03 lines to 280 lines; the new focused service is 114 lines. Remaining heuristic use in the handler belongs only to question retrieval and is assigned to P6-T05.
- Contract result: routes, methods, auth, statuses, headers, payload keys, public errors, fallback order, source strings, configuration names/precedence, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T04 passed. P6-T05 is the sole next legal task.

## P6-T05 — Question-retrieval application service

- Dates: 2026-09-01 through 2026-09-02.
- Status: Complete.
- Sequential lock: P6-T05 ran only after P6-T04 passed. No later Phase 6 task, phase, agent, worktree, or implementation stream ran concurrently.
- Red: the new focused suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.services.question_retrieval'`, proving the service boundary did not exist.
- Test-harness corrections: after the intended Red was resolved, pytest exposed `request` as a reserved parametrization name; it was renamed without changing production intent. Two test questions initially assumed `What can it hold?` was accepted, but direct policy evidence showed current `is_safe_fact_snippet` rejects it solely because it is under 18 characters. Tests switched to the already characterized safe question `What is this used for?` rather than changing behavior.
- Green: added `QuestionRetrievalService`, structural collaborator protocols, and an immutable result model. Heuristic-card, fact-retrieval, text-cleaning, and safety decisions are injected.
- Behavior ownership: the service now owns present-card sanitation, absent-card fallback, detector construction, search-over-child precedence, 160-character cleaning, exact missing/unsafe errors, label candidates, question retrieval, source, and Tavily-readiness reporting.
- Dependency direction: the service imports only Python standard-library modules. It imports no HTTP/API handler, concrete adapter, configuration module, network code, model package, or optional image dependency.
- Handler result: `handle_question_retrieval` decodes one `RetrievalRequest`, delegates through one service call, maps the typed result through the P6-T03 response schema, and retains only existing 400 error mapping. Retrieval policy no longer resides in the HTTP handler.
- Focused result: seven service cases passed in 0.01 seconds. Combined service and loopback API suites passed 31/31 in 12.18 seconds.
- Full result: server suite increased from 105 to 112 tests; all 112 passed in 12.77 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh imports of the service and compatibility server passed while `PIL`, `torch`, `rembg`, and `mlx_vlm` were actively blocked.
- Hotspot result: `kida_vlm_server.py` fell from 280 post-P6-T04 lines to 262 lines; the new focused service is 103 lines.
- New gap: safe-looking short questions can be rejected because fact-snippet validation is reused for questions. Added Gap J to the lower-priority post-Phase-8 track with test-first acceptance and explicit instruction not to weaken fact sanitation.
- Interruption: final compile/import documentation paused when the execution approval service hit its usage limit. The user resumed the same task with `continue` on 2026-09-02; no repository action, task, phase, agent, or worktree ran during the pause.
- Contract result: routes, methods, auth, statuses, headers, payload keys, public errors, current safety decisions, source strings, fallback order, configuration, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T05 passed. P6-T06 is the sole next legal task.

## P6-T06 — Sticker-generation and warm-up application service

- Date: 2026-09-02.
- Status: Complete.
- Sequential lock: P6-T06 ran only after P6-T05 passed. No later Phase 6 task, phase, agent, worktree, or implementation stream ran concurrently.
- Red: the new focused suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.services.sticker_generation'`, proving the sticker application-service boundary did not exist.
- Green: added `StickerGenerationService`, a structural backend port, immutable generation result, application-owned availability errors, injected model/warm-up configuration providers, clock, logger, and thread starter.
- Availability ownership: module-missing and backend-absent adapter errors now map inside the service to exact public 501 messages. `sticker_adapter.py` imports and re-exports the same error types, preserving existing import compatibility.
- Generation ownership: the service owns adapter generation, PNG bytes, dimensions, and dynamic model source. P6-T03 schemas remain the single owner of JSON/base64 response encoding; this preserves API-to-service dependency direction instead of making the service depend on API schemas.
- Ordering compatibility: the handler calls `ensure_available` before reading/validating the body, preserving the existing unavailable-backend 501 precedence. Generation-time and validation failures remain 400.
- Warm-up ownership: the service owns idle/disabled/running/ready/unavailable/failed state, timing rounded to three decimals, exact error/log text, inference warm-up, and background target lifecycle. The compatibility entry point retains only concrete thread creation, environment providers, logging sink, and startup call.
- Concurrency: warm-up state writes use a lock and all reads return snapshots. A deterministic blocking-backend test performed 32 concurrent reads during active warm-up and proved callers cannot mutate internal state.
- Test migration: health and compatibility tests now read service-owned status rather than the removed mutable `STICKER_WARMUP_STATUS` global. Public health payload shape remains exact.
- Focused result: 12 service cases passed in 0.01 seconds. Combined service, adapter, and loopback API suites passed 48/48 in 12.84 seconds.
- Full result: server suite increased from 112 to 124 tests; all 124 passed in 12.84 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh imports of the service, adapter, and compatibility server passed while `PIL`, `torch`, `rembg`, `mlx_vlm`, and `sticker_service` were actively blocked.
- Hotspot result: `kida_vlm_server.py` fell from 262 post-P6-T05 lines to 236 lines; the new focused service is 171 lines.
- Gap review: no new product gap was created. Gap C still owns future on-device sticker fallback; P6-T12 owns final sticker adapter placement; P6-T13 owns composition; P6-T14 owns safe diagnostics.
- Contract result: routes, methods, auth, statuses, headers, payload keys, public errors, unavailable-before-validation ordering, source strings, warm-up states, configuration, thread name/daemon behavior, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T06 passed. P6-T07 is the sole next legal task.

## P6-T07 — Authentication and route dispatch

- Date: 2026-09-02.
- Status: Complete.
- Sequential lock: P6-T07 ran only after P6-T06 passed. No later Phase 6 task, phase, agent, worktree, or implementation stream ran concurrently.
- Red: the new focused suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.api.auth'`, proving the pure auth/route boundary did not exist.
- Green: added a 20-line pure token-auth module and 36-line exact-route module. No middleware, framework, router library, request object, or speculative abstraction was introduced.
- Route ownership: one table now owns the exact four method/path pairs and the `Route` identity used for health, understanding, retrieval, and sticker dispatch. Wrong methods, wrong paths, trailing slashes, query-bearing paths, and case changes remain unmatched.
- Protection ownership: health is explicitly open; all three object routes are explicitly protected. Unknown POST routes still return 404 before auth. Unsupported methods remain standard-library 501 because no additional HTTP method handler was added.
- Auth ownership: empty configured token remains open. Exact `Authorization: Bearer <token>` and `X-Kida-Token: <token>` remain equivalent. Missing, wrong, lowercase bearer, plain token, and whitespace-altered values remain rejected.
- Handler result: `do_GET` and `do_POST` delegate route selection, protection, and token decisions. Duplicate route tuples, path comparisons, handler-local token logic, and the unused `authorized` method were removed. Header extraction, HTTP status emission, and endpoint invocation remain transport concerns.
- Focused result: 29 pure auth/route cases passed in 0.01 seconds. Combined pure and loopback API suites passed 53/53 in 12.28 seconds.
- Full result: server suite increased from 124 to 153 tests; all 153 passed in 12.82 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh imports of auth, routes, and compatibility server passed while `PIL`, `torch`, `rembg`, `mlx_vlm`, and `sticker_service` were actively blocked.
- Hotspot result: `kida_vlm_server.py` is 237 lines, one line above post-P6-T06 because explicit route/auth calls replaced hidden inline decisions; responsibility and duplication decreased despite neutral size movement.
- Gap review: no new product gap was found. Production-grade auth, TLS, rate limiting, and deployment remain Gap H and are intentionally outside this local-prototype refactor.
- Contract result: endpoint paths, exact matching, method statuses, health openness, unknown-route precedence, auth headers, optional-token semantics, unauthorized JSON, payloads, errors, configuration, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T07 passed. P6-T08 is the sole next legal task.

## P6-T08 — HTTP transport adaptation

- Date: 2026-09-02.
- Status: Complete.
- Sequential lock: P6-T08 ran only after P6-T07 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Red: the new focused transport suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.api.handler'`, proving the injected HTTP transport boundary did not exist.
- Green: added `HTTPRequest`, `HTTPResponse`, JSON-response construction, an `HTTPApplication` protocol, and `make_handler` in the dependency-light `kida_server.api.handler` module.
- Request forwarding: the handler forwards exact method, path including query text, case-insensitive header access, and a lazily loaded raw body. Lazy loading preserves the existing route/auth/unavailable-backend precedence before malformed `Content-Length` or body parsing.
- Response forwarding: the handler emits the application's exact status, headers, and body. Standard-library `send_error` behavior remains available for existing 404 responses; unsupported methods remain the standard-library 501 response.
- Application boundary: `KidaApplication` now owns route/auth decisions, schema conversion, service invocation, and known 400/401/501 mappings. The generated `KidaVLMHandler` contains only GET/POST transport dispatch, request-body reading, response writing, and access logging.
- Compatibility: `KidaVLMHandler.token`, `KidaVLMHandler.fastvlm_timeout`, `KIDA_APPLICATION`, existing construction globals, launchers, monkeypatch seams, and per-request configuration reads remain in the compatibility entry point. P6-T13 still owns final composition and entry-point thinning.
- Test-harness correction: the first Green run passed application behavior but one lazy-body test failed because its fake raw response omitted `Content-Length`, causing the HTTP client to wait on a persistent connection. Adding the exact fake response length corrected the test without changing production behavior.
- Focused result: two transport cases plus 24 loopback API cases passed 26/26 in 13.20 seconds.
- Full result: the server suite increased from 153 to 155 tests; all 155 passed in 13.83 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh imports of the new handler and compatibility server passed while `PIL`, `torch`, `rembg`, `mlx_vlm`, and `sticker_service` were actively blocked.
- Boundary result: the 116-line handler module contains no risk, personality, retrieval, sticker, configuration, model, or global-collaborator reference. `kida_vlm_server.py` fell from 237 to 216 lines.
- Gap review: no new product gap was found. Remaining construction globals and application placement are already assigned to P6-T13; production HTTP hardening remains lower-priority Gap H.
- Contract result: endpoint paths, exact matching, method statuses, health openness, unknown-route precedence, auth semantics, payloads, headers, error text/statuses, malformed-body handling, unavailable-before-body-validation ordering, fallback order, configuration, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T08 passed. P6-T09 is the sole next legal task.

## P6-T09 — Configuration and domain package ownership

- Date: 2026-09-02.
- Status: Complete.
- Sequential lock: P6-T09 ran only after P6-T08 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Red: the new package-ownership suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.config'`, proving configuration and domain behavior still lacked stable package paths.
- Configuration ownership: the unchanged `ConfigurationError`, `ServerConfiguration`, and `parse_server_configuration` implementations now live in `kida_server.config`. Tests cover all server-configuration environment keys, defaults, trimming, Tavily key precedence, placeholder rejection, warm-up false values, typed numeric failures, and non-mutating CLI overrides.
- Domain ownership: normalization, risk classification, generic text cleaning, short-text sanitation, and fact safety now live in `kida_server.domain.policy`; personality, naming, voice, and descriptive fallbacks live in `kida_server.domain.personality`; card fallback and sanitation live in `kida_server.domain.object_card`.
- Refactor: the first package move exposed a 343-line mixed domain hotspot. It was split into 210-line personality and 163-line card modules while the focused suite stayed green. Risk/safety policy remains 147 lines.
- Duplication removal: `clean_text` now has one definition in domain policy. Retrieval code reuses it instead of maintaining an identical local implementation.
- Dependency direction: production configuration consumers import `kida_server.config`; production policy consumers import `kida_server.domain`. Domain modules import no HTTP, subprocess, urllib, concrete adapter, legacy compatibility module, Pillow, torch, rembg, or MLX package.
- Compatibility: `kida_config.py` is now a 13-line façade, `kida_policy.py` a 35-line façade, and `heuristic_card_provider.py` a 50-line façade plus the still-live `HeuristicCardProvider` adapter. Existing top-level imports resolve to the identical package-owned objects.
- Deferred ownership: `HeuristicCardProvider` adapter placement remains P6-T10. MLX-only environment values remain with the MLX runner for P6-T10; sticker-backend/provider/model environment values remain with sticker infrastructure for P6-T12. No environment key was renamed or removed.
- Focused result: five new package/boundary cases plus existing configuration, policy-parity, safety, fixture, and VLM contracts passed 54/54 in 0.05 seconds.
- Full result: the server suite increased from 155 to 160 tests; all 160 passed in 13.84 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Package modules, compatibility façades, and server entry point imported while `PIL`, `torch`, `rembg`, `mlx_vlm`, and `sticker_service` were actively blocked.
- Launcher result: all three server shell launchers passed `bash -n`; both `kida_vlm_server.py --help` and `mlx_vlm_runner.py --help` passed through the new import paths.
- Gap review: no new product gap was found. Adapter-specific configuration remains explicitly assigned to P6-T10 and P6-T12; obsolete-key proof remains Phase 7.
- Contract result: environment names/defaults/precedence, CLI flags, label aliases, risk rules, personality precedence, safety decisions, sanitation, card payloads, entry-point imports, launchers, endpoints, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T09 passed. P6-T10 is the sole next legal task.

## P6-T10 — VLM adapter package ownership

- Date: 2026-09-02.
- Status: Complete.
- Sequential lock: P6-T10 ran only after P6-T09 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Red: the new package-ownership suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.adapters'`, proving concrete VLM implementations still lacked package ownership.
- Subprocess ownership: `FastVLMSubprocessAdapter`, prompt construction, and JSON extraction now live in the 152-line `kida_server.adapters.vlm_subprocess` module.
- Heuristic ownership: the 21-line `kida_server.adapters.heuristic_vlm` adapter delegates card construction and sanitation to the package-owned pure domain from P6-T09.
- MLX ownership: process execution, CLI/environment parsing, lazy image preparation, unsupported-flag retries, and temporary lifecycle live in the 136-line `kida_server.adapters.mlx_runner` module. Dependency-light output extraction and normalization live separately in the 231-line `kida_server.adapters.mlx_output` module.
- Refactor: the initial 367-line packaged MLX runner mixed process execution and output normalization. Splitting those responsibilities removed the new hotspot while focused tests stayed green; package-internal compatibility-only aliases were also removed.
- Temporary-file behavior: tests prove FastVLM image/prompt files exist during subprocess invocation and are removed after both success and `TimeoutExpired`. Configured timeout forwarding, missing-command behavior, placeholder insertion, nonzero exit mapping, empty output, malformed output, and nested JSON remain covered.
- MLX behavior: tests preserve all five `KIDA_MLX_*` defaults, the `--prompt-file`/`--prompt` alias, missing-model error, partial JSON recovery, plain-text fallback, Qwen thinking default, and retries for unsupported `--thinking-mode`, `--no-verbose`, and `--temperature` flags.
- Compatibility: `fastvlm_subprocess.py` is now a 15-line façade, `mlx_vlm_runner.py` a 48-line executable façade, and `heuristic_card_provider.py` a 64-line adapter/domain façade. Existing imports resolve to identical package-owned objects. The live launcher and README command continue to execute `Server/mlx_vlm_runner.py`.
- Dependency direction: server composition imports package adapters directly. No production module imports legacy VLM modules. Ordinary imports load no Pillow, MLX model package, torch, rembg, or sticker backend; Pillow remains lazy inside image preparation.
- Focused result: nine new package/failure cases plus existing adapter, policy-parity, and safety contracts passed 37/37 in 0.05 seconds.
- Full result: the server suite increased from 160 to 169 tests; all 169 passed in 13.89 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed after the package migration. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Package adapters, compatibility façades, and server entry point imported while `PIL`, `torch`, `rembg`, `mlx_vlm`, and `sticker_service` were actively blocked.
- Launcher result: all three server shell launchers passed `bash -n`; both legacy-script and package-module MLX `--help` invocations passed without loading a model.
- Gap review: no new product gap was found. The known fallback grammar issue remains intentionally preserved; product correction stays in its lower-priority gap task.
- Contract result: command formatting, environment names/defaults, CLI aliases, timeout/error behavior, temporary cleanup, output normalization, heuristic sanitation, runner retries, launcher paths, server responses, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed; index empty; one worktree; no bytecode, cache, coverage, patch, reject, backup, secret, or temporary artifact remains.

P6-T10 passed. P6-T11 is the sole next legal task.

## P6-T11 — Retrieval adapter package ownership

- Date: 2026-09-03.
- Status: Complete.
- Sequential lock: P6-T11 ran only after P6-T10 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Earlier findings reviewed: the mixed top-level retrieval module, concrete adapter placement, package dependency direction, compatibility-import use, optional-dependency isolation, and local JSON resource ownership were checked before movement.
- Red: the new package-ownership suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.adapters.local_facts'`, proving local and Tavily retrieval implementations lacked the planned package boundary.
- Domain ownership: fact-candidate splitting, quality/relevance/safety filtering, label-aware query construction, question query construction, and local/remote merge rules now live in the 157-line `kida_server.domain.retrieval` module.
- Service ownership: local and remote structural ports plus scan/question orchestration now live in the 68-line `kida_server.services.fact_retrieval` module. This service depends on the domain merge rule, not concrete adapters.
- Adapter ownership: JSON loading, candidate scoring, alias matching, and generic local fallback now live in the 68-line `kida_server.adapters.local_facts` module. Tavily configuration, request construction, timeout, route-prefixed cache key, TTL, risk short circuit, response sanitation, source filtering, and failure fallback now live in the 200-line `kida_server.adapters.tavily_facts` module.
- Resource compatibility: the packaged local adapter deliberately resolves `Server/object_facts.json`, preserving the existing data file and default loading behavior. A test loads that default path and proves `coffee mug` still resolves to `cup`.
- Cache/source compatibility: deterministic fake-clock/fake-opener tests prove repeated scan requests cache, scan and question cache namespaces remain separate, TTL expiry re-fetches, no live network is needed, local-only scan responses remain source-free, and local-only question responses still report `local`.
- Safety/filter compatibility: existing tests continue to prove unsafe or high-risk input avoids remote access, timeouts return local fallback, irrelevant/web-style snippets are rejected, result sources are bounded, and Tavily/local facts preserve existing merge/source semantics.
- Compatibility: `fact_retrieval.py` is now a 41-line façade, `local_fact_store.py` a 5-line façade, and `tavily_fact_retriever.py` a 15-line façade. Package tests prove the legacy service, adapters, and query function resolve to identical package-owned objects.
- Dependency direction: server composition imports package service and adapters directly. No production module imports a legacy retrieval module, and only one concrete definition remains for each service, adapter, and query/merge function.
- Focused result: new ownership tests plus retrieval adapters, question service, object-understanding service, and loopback API contracts passed 46/46 in 12.20 seconds.
- Full result: the server suite increased from 169 to 174 tests; all 174 passed in 13.82 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` passed after the retrieval migration. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all changed retrieval and composition modules compiled with bytecode redirected outside the repository. Package modules, compatibility façades, and server entry point imported while `PIL`, `torch`, `rembg`, `mlx_vlm`, and `sticker_service` were actively blocked.
- Launcher result: all four server/download shell scripts passed syntax validation; both compatibility server and MLX runner `--help` paths passed.
- Gap review: no new product or architecture gap was created. The previously recorded short-question safety-policy coupling remains lower priority and intentionally unchanged; production retrieval/network hardening remains outside this prototype refactor.
- Contract result: JSON location/loading, label candidates, queries, timeouts, cache keys/TTL, safety short circuits, filtering, sources, merge limits, local fallback, environment configuration, endpoint payloads, launchers, and optional-dependency profiles are unchanged.
- Repository: `git diff --check` passed during the task; the index remained empty; one worktree remained active; no bytecode, coverage, patch, reject, backup, secret, or task temporary artifact was introduced into the repository.

P6-T11 passed. P6-T12 is the sole next legal task.

## P6-T12 — Sticker adapter package ownership

- Date: 2026-09-03.
- Status: Complete.
- Sequential lock: P6-T12 ran only after P6-T11 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Earlier findings reviewed: the lazy top-level adapter, thread-safe LRU, optional BiRefNet/rembg backend, construction import, dynamic module seam, image metadata contract, model/profile defaults, and optional-dependency isolation were checked before movement.
- Red: the new package-ownership suite failed during collection with `ImportError: cannot import name 'sticker_backend' from 'kida_server.adapters'`, proving the optional sticker implementation lacked package ownership.
- Adapter ownership: lazy module loading, availability checks, exact missing-module/backend errors, warm-up forwarding, and generation forwarding now live in the 62-line `kida_server.adapters.sticker` module. Its default dynamic target is the package-owned backend and remains unloaded until first sticker availability/use.
- Cache ownership: the dependency-light, lock-protected 64-entry LRU implementation now lives in the 61-line `kida_server.adapters.sticker_cache` module. Existing hit/miss/eviction tests remain green, and a new eight-worker test proves bounded concurrent put/get behavior and observable counters.
- Backend ownership: backend detection/selection, rembg session and provider fallback, torch model/device selection, torch-to-rembg inference fallback, SHA-256 option-sensitive cache keys, lazy image imports, resizing, matting, outline, crop, PNG encoding, and dimensions now live in the focused package backend. Model-loading rationale and optional-profile documentation moved with the implementation.
- Defaults preserved: tests prove forced `torch|rembg` handling, automatic torch preference, `birefnet-general-lite`, `CPUExecutionProvider`, provider-list trimming/fallback, `ZhengPeng7/BiRefNet`, trusted remote model loading, and MPS-over-CUDA-over-CPU selection.
- Image/cache behavior preserved: existing fake-image tests prove cache lookup precedes image loading/cutout; option changes produce distinct cache keys; existing endpoint tests preserve PNG base64, width, height, and dynamic `KIDA_STICKER_MODEL` source metadata.
- Failure behavior preserved: missing module, absent backend, generation failure, unavailable warm-up, warm-up failure, and torch inference fallback remain covered without loading a real model. Endpoint availability still precedes request-body validation and keeps exact 501/400 messages.
- Compatibility: `sticker_adapter.py` is now a 21-line façade, `sticker_cache.py` a 5-line façade, and `sticker_service.py` a 10-line public-backend façade. Identity tests prove legacy public names resolve to package-owned objects. These façades remain because focused tests plus integration/architecture records still reference the top-level paths; P6-T15 owns their final two-source retention audit.
- Dependency direction: server composition imports the package adapter directly. No production module imports a legacy sticker module; service code depends only on its structural adapter port; cache and backend have one concrete definition each.
- Focused result: nine new package/default/fallback/concurrency tests passed in 0.02 seconds. The package migration's sticker/service/API set passed 56/56 before the final additional fallback characterization.
- Full result: the server suite increased from 174 to 183 tests; all 183 passed in 13.89 seconds after final refactor/test additions.
- Cross-stack result: focused Swift `ContractFixtureTests` exited 0 after production migration. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Package modules, compatibility façades, and server entry point imported while `PIL`, `torch`, `transformers`, `rembg`, `onnxruntime`, and `mlx_vlm` were actively blocked; the adapter backend remained unloaded after ordinary server import.
- Launcher result: all four server/download shell scripts passed syntax validation; both compatibility server and MLX runner `--help` paths passed.
- Gap review: no new product gap was created. On-device sticker fallback remains lower-priority Gap C; production model deployment/observability remains outside this ownership task. No optional profile, endpoint, or public result changed.
- Contract result: lazy loading, public errors, backend order/fallback, environment names/defaults, provider behavior, cache capacity/key/LRU/thread safety, warm-up, PNG generation metadata, routes, launchers, and dependency-light operation remain intact.
- Repository: `git diff --check` passed during the task; the index remained empty; one worktree remained active; no bytecode, coverage, patch, reject, backup, secret, or task temporary artifact was introduced into the repository.

P6-T12 passed. P6-T13 is the sole next legal task.

## P6-T13 — Application composition and compatibility entry point

- Date: 2026-09-03.
- Status: Complete.
- Sequential lock: P6-T13 ran only after P6-T12 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Earlier findings reviewed: construction globals, per-request configuration reads, handler-class token/timeout compatibility, launch-script paths, CLI flags, service test seams, optional imports, startup output, warm-up ordering, interrupt behavior, and remaining mixed entry-point responsibility were checked first.
- Red: the new composition suite failed during collection with `ImportError: cannot import name 'app' from 'kida_server'`, proving the package had no application/composition owner.
- Application boundary: `kida_server.api.application` now owns HTTP-shaped route dispatch and response mapping. `KidaApplication` receives configuration, retrieval status, understanding-service factory, question service, sticker service, token, timeout, and sticker-availability providers through explicit structural ports.
- Composition ownership: `kida_server.app` is the sole concrete construction root for local facts, Tavily, VLM, heuristic, sticker adapter, application services, handler binding, configuration providers, and warm-up threading. API/application code imports no concrete adapter.
- Startup ownership: `run_server` accepts injected handler, server factory, warm-up callback, and output sink. Tests prove exact host/port binding, token and timeout assignment, two startup messages, warm-up-before-serve ordering, `serve_forever`, and existing `KeyboardInterrupt` stop message without opening a real port.
- CLI ownership: `main` parses the same environment plus `--host`, `--port`, `--token`, and `--fastvlm-timeout` overrides, then forwards one immutable configuration to `run_server`. Both direct package-module and historical script `--help` paths pass.
- Compatibility: `Server/kida_vlm_server.py` fell from 216 lines to a 15-line executable compatibility alias. Normal imports resolve to the identical `kida_server.app` module, preserving mutable handler/service/global seams used by current tests; direct script execution delegates to package `main`. Existing launcher and README commands remain unchanged.
- Hotspot refactor: the first Green composition module was 323 lines and mixed application dispatch with process construction. It was split while green into a 192-line injected API application and a 182-line composition/startup module. One concrete `KidaApplication`, `build_application`, `run_server`, and server `main` definition remains.
- Characterization result: five new tests cover legacy/package identity, transport-free injected health, injected auth, bind/settings/output/warm-up/interrupt behavior, and CLI forwarding. All five passed in 0.03 seconds.
- Focused result: composition, loopback API, transport, fixtures, policy, safety, and sticker adapter suites passed 72/72 after the move.
- Full result: the server suite increased from 183 to 188 tests; all 188 passed in 13.90 seconds after final refactor.
- Cross-stack result: focused Swift `ContractFixtureTests` exited 0. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh package/legacy composition imports passed while `PIL`, `torch`, `transformers`, `rembg`, `onnxruntime`, and `mlx_vlm` were actively blocked; optional sticker backend stayed unloaded.
- Launcher result: all four server/download shell scripts passed syntax validation. Historical server, package server, and MLX runner help commands passed without loading models.
- Gap review: no new product gap was created. Remaining ad hoc diagnostics are exactly P6-T14 scope; production HTTP/TLS/rate-limit/process-manager work remains lower-priority Gap H. Existing interrupt behavior was preserved rather than adding unplanned lifecycle semantics.
- Contract result: routes, auth, handler class attributes, per-request environment reads, service fallbacks, status/error payloads, CLI/environment names and precedence, bind address, startup text/order, warm-up, interrupt text, launcher paths, and optional profiles remain intact.
- Repository: `git diff --check` passed during the task; the index remained empty; one worktree remained active; no bytecode, coverage, patch, reject, backup, secret, or task temporary artifact was introduced into the repository.

P6-T13 passed. P6-T14 is the sole next legal task.

## P6-T14 — Safe structured diagnostics

- Date: 2026-09-03.
- Status: Complete.
- Sequential lock: P6-T14 ran only after P6-T13 passed. No later Phase 6 task, phase, agent, worktree, or repository implementation stream ran concurrently.
- Earlier findings reviewed: raw HTTP access logs, VLM fallback exception text, sticker warm-up exception text, Tavily HTTP bodies/exceptions, sticker provider/model exceptions, backend selection, CLI stdout, and MLX JSON stdout were classified before edits.
- Red: the new diagnostic suite failed during collection with `ModuleNotFoundError: No module named 'kida_server.observability'`, proving no safe structured logging boundary existed.
- Diagnostic boundary: added a 116-line standard-library `SafeDiagnostics` module. It emits deterministic single-line JSON through an injected sink and exposes only request, provider-fallback, dependency-failure, warm-up, and backend-selection methods.
- Allowlist/redaction: diagnostics serialize controlled identifiers, integer statuses, rounded durations, sanitized URL paths, and exception type names only. They never serialize exception messages, HTTP query strings, headers, request/response bodies, image bytes, base64, tokens, API keys, child questions, model output, Tavily response bodies, or provider strings from environment configuration.
- HTTP integration: handler emits one `http_request` event with method, query-free sanitized path, and status. Standard-library raw request-line logging is disabled, including its query/header exposure risk. Unknown-route `send_error` behavior and response contracts remain unchanged.
- Provider/failure integration: FastVLM exceptions map to a `fastvlm` to `heuristic` fallback event without raw error text. Tavily SSL/search failures emit component, operation, error type, and optional HTTP status while reading but never logging an HTTP error body. Sticker backend selection and torch/provider fallbacks use controlled structured events.
- Warm-up integration: existing sticker service messages still satisfy focused service contracts, but production composition maps them to controlled `ready`, `unavailable`, `failed`, or `unknown` warm-up states without emitting appended exception text or model paths.
- Intentional stdout: startup listening/configured lines remain user-facing CLI output. MLX runner JSON remains its required subprocess protocol output. Source audit found no other direct runtime-package print except the centralized stderr sink.
- Redaction tests: four new tests prove exact stable event shape, exception-message omission, query/header/body omission, child/base64/token/key omission, Tavily safe failures, and composition mapping for VLM and sticker events.
- Focused result: diagnostics plus API, transport, object-understanding, retrieval, sticker, and composition suites passed 71/71 after integration. The standalone observability suite passed 4/4 with localhost permission.
- Full result: the server suite increased from 188 to 192 tests; all 192 passed in 14.38 seconds.
- Cross-stack result: focused Swift `ContractFixtureTests` exited 0. Existing Xcode destination and `UIRequiresFullScreen` warnings remained non-failing.
- Syntax/import result: all server Python compiled with bytecode redirected outside the repository. Fresh diagnostics/package/legacy imports passed while `PIL`, `torch`, `transformers`, `rembg`, `onnxruntime`, and `mlx_vlm` were actively blocked; optional sticker backend stayed unloaded.
- Size/dependency result: observability is dependency-light; handler is 127 lines; composition is 203 lines; Tavily is 221 lines; sticker backend remains below the 250-line hotspot threshold at 248 lines. Observability imports no API, service, adapter, domain, configuration, model, or network client.
- Launcher result: all four server/download shell scripts passed syntax validation; historical server `--help` passed without loading models.
- Gap review: no new product gap was created. Structured diagnostics improve local diagnosis but do not claim durable aggregation, metrics, tracing, production TLS, rate limiting, or process management; those remain lower-priority Gap H.
- Contract result: endpoints, auth, status/header/body behavior, public error strings, fallback order, cache/model/provider behavior, warm-up states, CLI output, launchers, and optional profiles remain intact. Only operational stderr format intentionally changed from uncontrolled text to safe JSON metadata.
- Repository: `git diff --check` passed during the task; the index remained empty; one worktree remained active; no bytecode, coverage, patch, reject, backup, secret, or task temporary artifact was introduced into the repository.

P6-T14 passed. P6-T15 is the sole next legal task.

## P6-T15 — Final audit, validation, summary, and checkpoint request

- Date: 2026-09-08.
- Status: Technical work complete; awaiting the human-created Phase 6 checkpoint.
- Sequential lock: P6-T15 ran only after P6-T14 passed. No later phase, parallel task, agent, worktree, or repository implementation stream ran concurrently.

### Architecture and responsibility audit

- Package size: 3,257 Python lines. Largest package files are sticker backend 248, MLX output 231, Tavily adapter 221, personality domain 210, and composition 203 lines. The HTTP handler is 127 lines; no package file exceeds the 250-line review threshold.
- AST import graph: zero internal cycles, zero domain-outward violations, zero service-to-API/adapter violations, zero API-to-concrete-adapter violations, and zero package imports of legacy top-level modules.
- Direction: API application dispatch depends on services/configuration/schema/transport value types; services depend on standard-library protocols and domain only; domain depends only on domain/standard library; `app.py` owns concrete construction. The sticker adapter's dependency on service-owned availability types is intentional dependency inversion, not service-to-adapter coupling.
- Handler: source search finds no risk, personality, retrieval, VLM, sticker, sanitation, or configuration policy in `api/handler.py`. It reads/writes HTTP, delegates one request, and emits safe request metadata.
- Services: object understanding, question retrieval, fact retrieval, and sticker generation have direct fake-driven tests and import no HTTP server. Their statement coverage is 99–100%.
- Globals: process-lifetime concrete instances and handler compatibility attributes exist only in `app.py`; mutable sticker warm-up state is synchronized inside `StickerGenerationService`; adapter caches retain their focused locks.
- Dynamic/optional boundaries: the sticker backend is imported by its package path only on first adapter use. Pillow, torch, transformers, rembg, ONNX runtime, and MLX are absent from the dependency-light import path. Subprocess, filesystem, HTTP, clocks, threads, and loaders remain injected or confined to concrete adapters/composition.

### Compatibility and unused-code evidence

No compatibility surface was removed. Every retained group has two independent evidence forms:

| Surface | Reference/search evidence | Test/runtime evidence |
| --- | --- | --- |
| `kida_vlm_server.py` | referenced by three server launchers, README/integration commands, and server tests | exact module/application identity tests, loopback routes, legacy/package `--help`, and full suite pass |
| `mlx_vlm_runner.py` | referenced by `run_mlx_server.sh`, README commands, and VLM tests | identity, CLI alias, retry, output, help, and full-suite tests pass |
| `kida_config.py`, `kida_policy.py`, `heuristic_card_provider.py` | existing tests and established import paths use them | identity-preservation plus domain/configuration/policy/VLM suites pass |
| retrieval facades | adapter/service tests import `fact_retrieval`, `local_fact_store`, and `tavily_fact_retriever` | identity-preservation plus local/Tavily/cache/service tests pass |
| sticker facades | adapter/package tests and integration/requirements documentation reference them | identity-preservation plus lazy-loader/backend/cache/warm-up tests pass |
| `app.py` compatibility exports | the legacy server aliases the complete package module; callers patch/read historical globals and helpers | explicit identity, composition, loopback, CLI, and complete suite pass |

- A simple AST unused-import scan reports only five `app.py` compatibility exports (`KidaApplication`, `sanitized_card`, `normalize_label`, `risk_level_for`, `sanitize_short_text`). They are deliberately re-exported through `__all__` and the legacy whole-module alias; tests prove their identities. They are not dead imports.
- Reference counts found at least two external test/launcher/document files for every top-level compatibility module and nine for the server entry point.
- Ruff and Vulture are not installed or declared in the Phase 6 development profile. Their absence is recorded rather than replaced by a false clean claim. Phase 7 owns pinned whole-repository static analysis plus manual dynamic-use proof.
- Reference, AST, identity, compilation, complete-test, CLI, and artifact evidence found no confirmed-unused Phase 6 code, class, file, property, attribute, import, configuration, wrapper, or generated artifact. No P6-T15 production deletion was justified.

### Complete validation

- Environment repair: `/private/tmp/KidaPhase5Venv` survived but its pytest packages did not. Reinstalling only tracked `Server/requirements-dev.txt` restored pytest 8.4.2, pytest-cov 6.3.0, and coverage 7.10.7 outside the repository.
- Server and coverage: `pytest --cov=Server/kida_server --cov-report=term-missing Server/tests -q` passed 192/192 in 14.76 seconds. Package coverage is 89%; API/application is 100%; object, question, and fact services are 100%; sticker service is 99%. Optional ML/image backend paths account for most uncovered lines.
- Shared contracts/iOS: the complete `Kida` scheme exited 0 on the iPhone 17 Pro simulator with parallel testing disabled, covering the Swift contract suite and both UI journeys.
- Unsigned build: isolated generic-iOS Debug build at `/private/tmp/KidaPhase6BuildDerivedData` exited 0 with signing disabled.
- Syntax/import: `compileall` passed with bytecode redirected to `/private/tmp`; fresh package/legacy imports passed while all heavy optional packages were blocked; the sticker backend remained unloaded.
- Launchers/CLI: all four shell scripts passed `bash -n`; legacy server, package server, and MLX runner help commands passed without loading a model.
- Configuration/routes: source and tests account for all preserved server and MLX `KIDA_*`/`TAVILY_API_KEY` names, exact four-route table, token headers, defaults, precedence, and fallback states.
- Warnings: the complete iOS test/build gates emitted only carried `UIRequiresFullScreen`, SAM/Vision/logger actor/sendability, and non-failing LLDB debugger-store diagnostics. No new Phase 6 warning appeared.
- Secrets: only `Server/.env.example` is tracked; no private config diff or common credential/private-key signature was found outside documentation/example data.
- Repository: `git diff --check` passed; index empty; branch `current-main` remains at starting checkpoint `dbf5da0`; exactly one worktree exists; no bytecode, `__pycache__`, coverage, patch, reject, backup, PBX-only, secret, or repository temporary artifact exists.

### Plan, findings, and gaps

- Phase 5's server-modularization recommendation was completed: behavior was characterized first, movement occurred in small ordered slices, optional imports stayed isolated, and all 75 baseline tests remained covered within the final 192-case suite.
- The target package diagram was refined where measured cohesion required it: MLX execution/output and domain card/personality/policy/retrieval became smaller named modules instead of catch-all files.
- The Phase 5 warning, product-gap, CI, and repository-wide cleanup findings remain assigned to Phase 7, Phase 8, or the lower-priority gap track.
- Gap J is the only new product finding: short safe-looking questions can be rejected by fact-snippet minimum-length policy. It remains lower priority and requires its own Red/Green/Refactor change without weakening fact sanitation.
- Safe structured diagnostics close the uncontrolled server stderr concern but do not close production-hardening Gap H: TLS, rate limiting, durable cache, supervision, metrics, and tracing remain absent.

### Documentation and next gate

- Updated `APP_ARCHITECTURE.md` to the package-owned server, compatibility entry points, safe diagnostics, validation counts, and Gap J. It explicitly remains an interim snapshot; final initiative reconciliation is still mandatory.
- Added `Refactoring/phase-06/SUMMARY.md` with baseline/final state, completed tasks, sequential audit, verification, compatibility/dead-code evidence, plan deviations, score movement, gap review, rollback, and Phase 7 recommendations.
- Technical Phase 6 exit criteria pass. The human-commit exit item remains intentionally unchecked.
- Recommended exact human commit: `refactor: modularize Python server`.
- Recommended scope: all Phase 6 package/facade/test changes; Phase 6 task/evidence/summary/state records; carried Phase 5 closure records; master-plan/decision/index updates; and the interim architecture reconciliation.
- Authorization boundary: Codex did not stage or commit. Phase 7 remains locked until the human checkpoint is created and verified.

P6-T15 technical work passed. Await the human Phase 6 checkpoint; do not start Phase 7 yet.

## Phase 6 human checkpoint verification

- Date: 2026-09-08.
- Checkpoint: `9c0cde96b9ab21e1c6b29eefdef621593e3204f7`, subject `refactor: modularize Python server`.
- Provenance: authored and committed by Dzikry Aji Santoso; parent is Phase 5 checkpoint `dbf5da0cdc82de67925217e6747813ccfb5ffef0`.
- Scope: 67 files and the expected Phase 6 package, compatibility facades, tests, architecture/plan updates, and phase records.
- Gate: branch `current-main`; clean tree/index before Phase 7 records; exactly one worktree.
- Authorization: user's instruction to continue to the next phase accepts Phase 6 sign-off. Phase 7 may begin only at P7-T01. Codex did not create, stage, amend, or commit the checkpoint.
