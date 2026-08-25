# Phase 1 Tasks — Establish test infrastructure and seams

## Phase status

- Status: Awaiting human checkpoint
- Goal: make current iOS and server behavior testable without restructuring business logic or changing runtime defaults.
- Active task: None; all technical tasks are complete.
- Previous-phase gate: Phase 0 is Complete; human checkpoint `9ada58a` verified.

## Carry-forward gates from Phase 0

- [x] GAP-0-01: characterize the actual committed baseline; do not copy assumptions from removed pre-baseline work.
- [x] GAP-0-02: make server policy and runner normalization tests discoverable without Pillow, MLX, torch, rembg, or a network.
- [x] GAP-0-03: preserve the Swift concurrency warning baseline and characterize SAM behavior before any isolation fix.
- [x] GAP-0-04: use exact Git spelling `kida.xcodeproj` in every command and document.
- [x] GAP-0-05: retain tracked `xcuserdata` for later reviewed cleanup; no Phase 1 deletion.
- [x] Retain all Phase 0 dead-code/resource candidates; Phase 1 may classify but must not delete them.

## Sequential task checklist

### P1-T01 — Revalidate baseline and open Phase 1 records

- Status: Complete
- Red: confirm the legacy server test still fails before discovery because of the eager Pillow import.
- Green: not applicable; this task records the baseline and task lock only.
- Refactor: convert Phase 0 findings into explicit Phase 1 acceptance gates.
- [x] Verify branch, SHA, one-worktree state, index, and working tree before starting.
- [x] Verify Phase 0 sign-off and checkpoint scope.
- [x] Re-run the legacy Python safety command and record exact failure.
- [x] Re-run unsigned app build and record warning baseline using `kida.xcodeproj`.
- [x] Create Phase 1 tasks/evidence and activate only P1-T01.
- Exit: actual baseline and all carry-forward findings are recorded.

### P1-T02 — Build a dependency-light structured server test harness

- Status: Complete
- Red: structured test discovery must initially demonstrate the missing harness/eager import problem.
- Green: all six existing assertions execute under structured tests without importing Pillow/model stacks during collection.
- Refactor: remove the obsolete script only after assertion parity is mechanically verified; no policy change.
- [x] Add dev-only pytest/coverage requirements.
- [x] Create `Server/tests` with deterministic import setup.
- [x] Port every existing assertion with readable Given/When/Then names.
- [x] Move Pillow imports to the image-processing boundary in the MLX adapter.
- [x] Prove the suite has no external network/model dependency.
- [x] Record exact assertion parity and commands.
- Exit: all legacy assertions run and pass through pytest.

### P1-T03 — Characterize server HTTP behavior

- Status: Complete
- Red: add loopback tests for health, authorization, unknown routes, malformed requests, heuristic fallback, retrieval validation, and unavailable sticker backend.
- Green: pass using an ephemeral local server and patched external boundaries only.
- Refactor: add the smallest server-construction seam if required; keep routes and payloads unchanged.
- [x] Test `/health` shape.
- [x] Test bearer and `X-Kida-Token` authorization plus unauthorized response.
- [x] Test 404 routes and 400 malformed/missing-input responses.
- [x] Test `/object/understand` heuristic fallback without VLM/network.
- [x] Test `/object/retrieve` local-only and unsafe/missing-query paths.
- [x] Test deterministic sticker-unavailable response without model loading.
- Exit: server policy/API characterization suite is green without external services.

### P1-T04 — Add shared client/server contract fixtures

- Status: Complete
- Red: add fixture validation tests before treating fixtures as accepted contracts.
- Green: Python validates all fixture request/response shapes and Swift decodes every object-card fixture.
- Refactor: keep fixtures fictional, sanitized, small, and capability-named.
- [x] Cover understand success, heuristic, high risk, contextual risk, retrieve with/without sources, sticker metadata, malformed optionals, flexible confidence, and error payloads.
- [x] Validate server serializer/sanitizer compatibility.
- [x] Record contract fields intentionally optional or lenient.
- Exit: shared fixtures exist and Python side is green; Swift decoding completes in P1-T06.

### P1-T05 — Add iOS unit and UI test targets

- Status: Complete
- Red: record that `KidaTests`/`KidaUITests` schemes do not exist.
- Green: add filesystem-synchronized test targets that compile against the app using the existing Swift 5 settings.
- Refactor: keep target/project changes minimal and use canonical lowercase project path.
- [x] Add `KidaTests` target and shared scheme visibility.
- [x] Add `KidaUITests` target and test-host settings.
- [x] Add a permission-independent UI launch/navigation smoke test.
- [x] Confirm tests contain no camera, microphone, model, network, or arbitrary sleep dependency.
- Exit: both targets are discoverable and compile.

### P1-T06 — Characterize iOS domain behavior and shared contracts

- Status: Complete
- Red: add tests for actual committed normalization, card decoding/sanitation, risk/personality mapping, SAM coordinate math, and fact ranking.
- Green: preserve current behavior without production restructuring.
- Refactor: extract only test fixture loading support; no domain extraction yet.
- [x] Decode every shared object-card fixture from Swift.
- [x] Cover flexible numeric confidence and missing/corrupt optional fields.
- [x] Cover label, risk, personality, coordinate, and fact-ranking matrices.
- [x] Record any surprising current behavior as characterization, not silently correct it.
- Exit: deterministic domain characterization tests are green.

### P1-T07 — Add substitution seams and initial scan orchestration tests

- Status: Complete
- Red: write tests that require deterministic segmentation, placement, understanding, chat, voice, sticker, persistence, HTTP, clock, and phrase-choice substitutes.
- Green: introduce the smallest capability-specific protocols/default constructor injection needed while retaining runtime defaults.
- Refactor: centralize test doubles under the test target; do not extract business layers in Phase 1.
- [x] Cover duplicate-scan guard, segmentation success centroid, segmentation failure tap fallback, placement failure reset, cancellation/stale-result behavior, and provider cascade order.
- [x] Ensure initialization tests do not load real assets/models or contact services.
- [x] Document any seam intentionally deferred because its owning workflow is not invoked by initial scan.
- Exit: initial scan orchestration and provider-cascade characterization tests are green.

### P1-T08 — Document and run the local test/build gate

- Status: Complete
- Red: demonstrate there is no single documented dependency-light verification path.
- Green: add the simplest local commands and run server, iOS unit/UI compile/tests, contract tests, and unsigned build.
- Refactor: avoid a complex build system; keep environment/device-only checks clearly separated.
- [x] Add local CI/test instructions and optional thin script only if it improves reproducibility.
- [x] Use `kida.xcodeproj` exactly.
- [x] Record Swift warning baseline including GAP-0-03.
- [x] Confirm no test contacts network or loads production models.
- Exit: complete Phase 1 technical gate is reproducible.

### P1-T09 — Audit unused candidates, close gaps, summarize, and request checkpoint

- Status: Complete
- Red/Green/Refactor: closeout task; no production behavior change.
- [x] Create initial `DEAD_CODE_AUDIT.md` covering every Phase 0 candidate plus new test seams; delete nothing.
- [x] Re-run Git/index/worktree/sequential-state checks.
- [x] Write `SUMMARY.md` with completed work, test evidence, gaps, deviations, score update, and Phase 2 recommendations.
- [x] Compare implementation against all Phase 0 findings and Phase 1 exit gates.
- [x] Review `APP_ARCHITECTURE.md` and record whether an update is needed now or after the full plan.
- [x] Recommend exact Phase 1 commit scope/message; do not stage or commit.
- Exit: technical work is complete and Phase 1 waits only for the required human-created checkpoint/sign-off.

## Phase exit checklist

- [x] Every task P1-T01 through P1-T09 completed sequentially.
- [x] Domain characterization tests green.
- [x] Initial scan orchestration tests green.
- [x] Server policy/API characterization tests green.
- [x] Shared contracts validated by Swift and Python.
- [x] Suite has no external network/model dependency.
- [x] App unsigned build passes; warnings documented.
- [x] No Phase 0 dead-code candidate deleted.
- [ ] At least one human-created Phase 1 commit verified.
- [x] Phase summary, gap review, architecture-doc review, and Phase 2 recommendations completed.

## Commit policy

The executor never stages or commits. Recommended checkpoints may be offered after coherent green tasks, but the required Phase 1 checkpoint occurs only after P1-T09. Suggested final message: `test: establish client and server characterization harnesses`.
