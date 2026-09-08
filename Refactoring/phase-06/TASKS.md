# Phase 6 Tasks — Modularize the Python server

## Phase status

- Status: Awaiting human checkpoint
- Goal: turn the Python companion server into a package with explicit API, application-service, domain/configuration, adapter, and composition responsibilities while preserving every CLI, launcher, environment variable, endpoint, payload, fallback, and optional-dependency behavior.
- Active task: None; P6-T15 technical work is complete and the required human checkpoint is pending.
- Previous-phase gate: Phase 5 checkpoint `dbf5da0`, automated gates, architecture reconciliation, and physical-device checklist verified.
- Execution: every task runs in listed order. No task, phase, agent, worktree, or repository implementation stream may run in parallel.

## Phase checklist

### Prerequisites and lock

- [x] Verify Phase 5 checkpoint provenance, expected documentation-only closeout diff, empty index, one worktree, and no competing execution record.
- [x] Re-run the 75-test dependency-light server suite, complete iOS scheme, unsigned iOS build, repository gate, and launcher syntax/smoke baseline.
- [x] Inventory every server route, handler responsibility, global dependency, module, import edge, CLI option, environment variable, launcher, optional dependency, fixture, and dynamic import.
- [x] Map every Phase 5 finding and Phase 6 server responsibility to exactly one ordered task or later owner.

### Scope

- In scope: the Python server transport, request/response validation, authentication, routing, object-understanding orchestration, question retrieval, sticker orchestration/warm-up, configuration/package ownership, concrete adapter placement, safe diagnostics, composition/startup, compatibility entry points, launch scripts, and server tests.
- Regression-only iOS scope: preserve shared fixtures, client decoding, provider order, server URL/token use, scan/chat/sticker behavior, and the complete iOS gate.
- Explicitly out of scope: Swift concurrency warning fixes; repository-wide dead-code/dependency/resource deletion (Phase 7); CI and broad folder normalization (Phase 8); lower-priority product gaps unless one blocks characterized Phase 6 behavior.
- Preserve: `GET /health`; all three POST paths; auth headers and optional-token semantics; status codes; camelCase JSON; configuration names/defaults/precedence; Mac-first client behavior; heuristic, local-fact, Tavily, VLM and sticker fallbacks; cache/warm-up behavior; launch commands; optional dependency isolation; error strings covered by contracts.

### Risks and stop conditions

- Stop if another phase/task/worktree becomes active, the index contains unexplained staged work, or Git state conflicts with `STATE.md`.
- Stop and ask before changing an endpoint, status code, payload field, public error, auth rule, CLI flag, environment variable, launcher profile, model default, cache policy, safety rule, fallback order, or optional-dependency requirement.
- Do not move a module merely to match the target diagram. Require a dependency-direction or responsibility benefit and preserve compatibility imports where scripts/tests/users may depend on them.
- Keep the dependency-light suite importable without Pillow, MLX, torch, rembg, ONNX runtime, or live network/API credentials.
- No web framework migration, service locator, generalized container, async rewrite, deployment redesign, or product-gap implementation.
- Never stage or commit. Recommend a human checkpoint only after the technical exit gate.

### Validation commands

- Server focused/full: `/private/tmp/KidaPhase5Venv/bin/python -m pytest Server/tests -q` with paths or `-k` for focused work.
- Server coverage where relevant: same interpreter with `-m pytest --cov=Server --cov-report=term-missing Server/tests`.
- Syntax/import: `/private/tmp/KidaPhase5Venv/bin/python -m compileall -q Server` and dependency-light import probes with optional modules blocked.
- Launchers: `bash -n Server/run_fastvlm_server.sh Server/run_mlx_server.sh Server/run_smolvlm_server.sh Server/download_fastvlm_model.sh`; task-specific dry-run or patched-process smoke where safe.
- Complete iOS: `xcodebuild test -quiet -project Kida.xcodeproj -scheme Kida -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -parallel-testing-enabled NO`.
- Unsigned iOS: `xcodebuild -quiet -project Kida.xcodeproj -scheme Kida -configuration Debug -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/KidaPhase6BuildDerivedData CODE_SIGNING_ALLOWED=NO build`.
- Repository: `git diff --check`; empty index; one worktree; no PBX-only reorder, bytecode, coverage, patch, secret, or temporary artifact.

## Sequential task checklist

### P6-T01 — Verify checkpoint, baseline, findings, and ownership

- Status: Complete
- Objective: establish the immutable Phase 5 baseline and an evidence-backed server responsibility/import map before Phase 6 production edits.
- Prerequisites: verified `dbf5da0`; only expected Phase 5 checkpoint-reconciliation documents may differ; empty index; one-worktree lock.
- [x] Verify checkpoint SHA, author/committer/message/parent/scope and the user-confirmed physical result.
- [x] Verify every current worktree change is an intended Phase 5 close record; stop on unrelated work.
- [x] Run server, complete iOS, unsigned build, syntax/import, launcher, repository, and optional-dependency baselines.
- [x] Inventory handler methods, globals, module responsibilities, imports, cycles, package candidates, configuration reads, route contracts, dynamic imports, caches, threads, subprocesses, network/filesystem boundaries, and test seams.
- [x] Measure files and map each Phase 6 responsibility to one task; record existing focused modules that should be retained rather than rewritten.
- [x] Record known-gap ownership: Swift warnings to Phase 7 unless revised, server production hardening to the gap track, dead dependencies/scripts to Phase 7, and product wording/fallback gaps below refactoring.
- Acceptance: reproducible green baseline, complete ownership/contract/risk map, no unmapped Phase 6 responsibility, and no production source change.
- Artifacts: `EVIDENCE.md`, `STATE.md`, and this checklist only.
- Stop: baseline regression, unexplained diff, missing optional-dependency isolation, ambiguous public contract, or competing execution.
- Rollback: P6-T01 documentation can be reverted as one task-local batch.

### P6-T02 — Strengthen endpoint and application-boundary contracts

- Status: Complete
- Objective: lock transport-independent and loopback behavior before extraction.
- Red/characterization: cover all routes/methods, auth variants, content type/length, malformed JSON/base64, empty fields, VLM exception/none fallback, local/remote retrieval outcomes, unsafe/missing queries, sticker unavailable/failure/success, health/warm-up states, and stable public errors/statuses.
- Green: add only fixtures, fakes, and test helpers needed to express current behavior; no production movement.
- Refactor: remove duplicated test setup while preserving explicit contract intent.
- Acceptance: every handler branch that will move has executable behavior evidence; shared Swift/Python fixtures remain green.

### P6-T03 — Extract request/response schemas

- Status: Complete
- Objective: make decoding, validation, base64 handling, and response construction pure and transport-independent.
- Red: require typed or focused schema functions for understand, retrieval, sticker, health, success, and error payloads.
- Green: add `kida_server/api/schemas.py` and migrate validation one endpoint at a time without changing JSON or messages.
- Refactor: centralize only repeated JSON/base64 validation; keep domain sanitation outside schemas.
- Acceptance: schema tests run without HTTP, network, models, or optional sticker packages; loopback contracts stay green.

### P6-T04 — Extract object-understanding service

- Status: Complete
- Objective: own VLM selection/fallback, sanitation, scan retrieval, suggested-question separation, and source composition outside HTTP.
- Red: cover configured VLM success, exception/none heuristic fallback, detector candidates, Tavily source suffix, sanitation, and collaborator failures.
- Green: add `kida_server/services/object_understanding.py` with injected VLM, heuristic, retrieval, and configuration values.
- Refactor: handler delegates one request model to one service call and sends its unchanged response.
- Acceptance: service runs without a real server or optional ML packages; handler contains no understanding policy.

### P6-T05 — Extract question-retrieval service

- Status: Complete
- Objective: own card fallback/sanitation, query selection/safety, fact retrieval, source, and readiness reporting outside HTTP.
- Red: cover card present/absent, search-versus-child question precedence, cleaning, missing/unsafe rejection, local/Tavily paths, and collaborator failures.
- Green: add `kida_server/services/question_retrieval.py` with focused injected ports.
- Refactor: remove retrieval policy from the handler after service and loopback suites pass.
- Acceptance: service is HTTP-independent; public response and error behavior remain exact.

### P6-T06 — Extract sticker-generation and warm-up service

- Status: Complete
- Objective: own availability mapping, image generation, base64 response metadata, model source, warm-up state, timing, and background lifecycle outside HTTP globals.
- Red: cover module unavailable, backend absent, malformed/empty image, generation failure/success, disabled/running/ready/unavailable/failed warm-up, and concurrent status reads.
- Green: add `kida_server/services/sticker_generation.py` with injected sticker adapter, clock, logger, and thread starter where needed.
- Refactor: preserve lazy optional imports and current public status/error payloads.
- Acceptance: service tests use fakes; importing/running ordinary server tests loads no optional sticker/ML package.

### P6-T07 — Extract authentication and route dispatch

- Status: Complete
- Objective: make protected-route recognition, token checks, and route selection explicit without embedding application policy.
- Red: cover health openness, unknown methods/paths, protected routes, bearer/custom header equivalence, missing/wrong/empty configured token, and exact unauthorized JSON.
- Green: add focused `kida_server/api/auth.py` and `routes.py`.
- Refactor: handler delegates auth and route decisions; do not introduce framework-style middleware.
- Acceptance: routing/auth are pure, small, and independently tested; endpoint behavior stays green.

### P6-T08 — Reduce the HTTP handler to transport adaptation

- Status: Complete
- Objective: leave the handler responsible only for HTTP read/write, route dispatch, and mapping known application errors.
- Red: add a fake application dispatcher and prove method/path/headers/body are forwarded and returned status/headers/body are emitted.
- Green: add `kida_server/api/handler.py` with a handler factory or narrowly scoped injected application.
- Refactor: remove server policy, retrieval, sticker, configuration, and global collaborator access from handler code.
- Acceptance: HTTP handler contains no risk/personality/retrieval/sticker policy; loopback contracts stay green.

### P6-T09 — Normalize configuration and domain package ownership

- Status: Complete
- Objective: place configuration and pure policy/models under stable package ownership without breaking public compatibility imports.
- Red: characterize every environment key, default, placeholder rule, CLI override, normalization, risk, personality, safety, and sanitizer import used by launchers/tests.
- Green: move focused code to `kida_server/config.py` and `kida_server/domain` in small compile/tested slices; retain thin compatibility modules only where live callers require them.
- Refactor: eliminate cycles and duplicated policy; do not redesign validated contracts.
- Acceptance: domain imports no HTTP, subprocess, Tavily, Pillow, rembg, torch, MLX, or configuration globals.

### P6-T10 — Normalize VLM adapter package ownership

- Status: Complete
- Objective: place subprocess and heuristic VLM implementations behind focused service-facing ports while retaining runner/legacy import compatibility.
- Red: preserve command parsing, temporary-file cleanup, timeout/error/partial output behavior, heuristic sanitation, and MLX runner contracts.
- Green: migrate or wrap `fastvlm_subprocess.py`, `heuristic_card_provider.py`, and relevant runner ownership under `kida_server/adapters`.
- Refactor: keep `mlx_vlm_runner.py` as a compatibility entry point; remove duplicate logic only with reference plus test evidence.
- Acceptance: VLM adapters fail independently under tests; no real model is loaded.

### P6-T11 — Normalize retrieval adapter package ownership

- Status: Complete
- Objective: place local fact and Tavily implementations behind retrieval ports without changing merge, cache, safety, or source semantics.
- Red: preserve JSON path/loading, label candidates, query construction, timeout/cache keys/TTL, unsafe-card short circuit, source filtering, and local fallback.
- Green: migrate or wrap local/Tavily adapters and retrieval service under package ownership in ordered slices.
- Refactor: dependency direction becomes service/domain ports toward concrete adapters; compatibility imports remain only when proven used.
- Acceptance: no live network required; existing retrieval and API contracts pass.

### P6-T12 — Normalize sticker adapter package ownership

- Status: Complete
- Objective: place lazy backend loading, cache, and BiRefNet/rembg implementation behind the sticker service without changing optional profiles.
- Red: preserve dynamic import errors, backend selection, cache LRU/thread safety, image output metadata, and model/profile defaults.
- Green: migrate or wrap sticker adapter/cache/backend modules under `kida_server/adapters` one file at a time.
- Refactor: ordinary package import remains dependency-light; compatibility modules are retained or removed through two-source evidence.
- Acceptance: dependency-light suite passes with optional modules blocked; focused fake-backend tests pass.

### P6-T13 — Assemble the application and thin compatibility entry point

- Status: Complete
- Objective: create one composition owner and reduce `kida_vlm_server.py` to compatible CLI/startup behavior.
- Red: require `kida_server/app.py` to build an injectable application/server and characterize main output, bind address, warm-up, serve/interrupt shutdown, CLI overrides, and import names used by tests/launchers.
- Green: compose schemas, services, routes, handler, configuration, and adapters in `app.py`; keep `kida_vlm_server.py` as a thin re-export/CLI entry point.
- Refactor: remove construction globals and migrated logic after reference/launcher/full tests pass.
- Acceptance: application services run without HTTP; entry point is thin; all launch scripts and environment names remain compatible.

### P6-T14 — Add safe structured diagnostics

- Status: Complete
- Objective: provide consistent useful server diagnostics without exposing images, base64, tokens, child questions, or secrets.
- Red: capture logs for request method/path/status, provider fallback, warm-up, and failures; assert sensitive values and bodies are absent.
- Green: add minimal `kida_server/observability.py` and inject it at composition/adapter boundaries.
- Refactor: replace ad hoc prints only where the safe logger provides equal operational evidence.
- Acceptance: logs are structured/stable enough for development diagnosis and contain no request payload or credential content.

### P6-T15 — Audit, validate, summarize, and request checkpoint

- Status: Complete
- [x] Audit package dependency direction, handler/service responsibilities, globals, imports/cycles, file sizes, compatibility wrappers, references, launchers, dynamic imports, optional dependencies, configuration, routes, tests, and newly unused artifacts.
- [x] Require two evidence forms for every removed or retained compatibility module/symbol.
- [x] Run complete server/coverage, shared contracts, complete iOS, unsigned build, syntax/import, launcher, repository, warning, and secret gates.
- [x] Compare Phase 5 findings and Phase 6 plan with actual outcomes.
- [x] Update `APP_ARCHITECTURE.md` as an interim snapshot and retain the initiative-final reconciliation.
- [x] Write `SUMMARY.md` with score movement, plan-versus-reality, gaps, rollback, and Phase 7 recommendations.
- [x] Recommend exact human commit scope/message; never stage or commit.
- Exit: technical Phase 6 gate passes and waits for a human checkpoint.

## Phase exit checklist

- [x] P6-T01 through P6-T15 completed strictly in order.
- [x] Compatibility CLI and launch scripts preserve arguments, environment names, defaults, and startup behavior.
- [x] All four HTTP routes preserve auth, statuses, headers, JSON, errors, and fallback order.
- [x] HTTP handler contains no risk, personality, retrieval, VLM, or sticker policy.
- [x] Object-understanding, question-retrieval, and sticker services run without HTTP.
- [x] Package dependency direction is API → services → domain, with app composition owning concrete adapters.
- [x] Domain/configuration and ordinary tests import without optional ML/sticker packages.
- [x] Safe diagnostics expose no tokens, base64, images, child content, or secrets.
- [x] No confirmed-unused Phase 6 addition, wrapper, import, file, configuration, or artifact remains.
- [x] Server, shared contract, iOS regression, unsigned build, launcher, import, repository, summary, gap, and architecture gates pass.
- [ ] At least one human-created Phase 6 commit verified.

## Commit policy

Codex never stages or commits. Suggested final human message: `refactor: modularize Python server`.
