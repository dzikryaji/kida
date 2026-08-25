# Phase 1 Evidence — Test infrastructure and seams

## P1-T01 — Baseline revalidation

- Date: 2026-08-25
- Branch/SHA: `current-main` / `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49`.
- Worktrees: exactly one authoritative worktree reported by Git; no competing task/workstream detected.
- Starting index: unstaged; executor did not stage or commit.
- Starting working tree: four intentional Phase 0 closeout-record edits (`DECISIONS.md`, `STATE.md`, `phase-00/TASKS.md`, `phase-00/SUMMARY.md`), all documenting the already verified human checkpoint and sign-off.
- Phase 0 review: summary explicitly carries GAP-0-01 through GAP-0-05 and requires no Phase 1 deletion of inventory candidates.

### Carry-forward disposition

| Finding | Phase 1 action | Forbidden shortcut |
|---|---|---|
| GAP-0-01 removed pre-baseline work | Tests assert behavior from current SHA only | Recreating remembered behavior without a current failing test |
| GAP-0-02 eager Pillow import | P1-T02 structured dependency-light harness and lazy boundary import | Installing full ML/model stacks merely to collect policy tests |
| GAP-0-03 SAM isolation warnings | Preserve warning log and characterize behavior before later fix | Treating warnings as harmless or changing isolation without tests |
| GAP-0-04 lowercase project path | Every Xcode command/document uses `kida.xcodeproj` | Creating a case-variant project |
| GAP-0-05 tracked user state | Add to later dead-code/hygiene audit only | Deleting it during test-infrastructure work |

### Sequential audit

- Phase 0 was complete/inactive before Phase 1 activation.
- Only P1-T01 is active.
- No subagent, second thread, second phase, or parallel task is in use.

### Baseline commands and results

- Legacy server command: `python3 Server/test_safety_policy.py` exited 1 before test discovery. Importing `mlx_vlm_runner` raised `ModuleNotFoundError: No module named 'PIL'` at its module-level Pillow import. This reproduces GAP-0-02 on the actual SHA.
- Unsigned build: `xcodebuild -project kida.xcodeproj -scheme Kida -configuration Debug -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/KidaPhase1BaselineDerivedData CODE_SIGNING_ALLOWED=NO build` exited 0 with `BUILD SUCCEEDED`.
- Baseline Swift warnings: `ScanViewModel.swift` default arguments synchronously call main-actor-isolated `ARPlacementService.init()` and `SAM2ObjectSegmenter.init()`; these become errors in Swift 6 mode. This refines GAP-0-03 to include both default dependencies, not SAM alone.
- Baseline plist warning: `UIRequiresFullScreen` is deprecated from iOS 26 and will be ignored later; retain as a later hygiene/gap item.
- Baseline informational warning: App Intents metadata extraction is skipped because the app has no AppIntents dependency.
- P1-T01 exit: passed. Actual committed behavior/tooling was revalidated and the previous findings were converted to enforceable Phase 1 gates.

## P1-T02 — Structured server harness

- Status: Complete.
- Red baseline: no `Server/tests` suite exists, `pytest` is not installed in system Python, and the only safety command fails before discovery on Pillow.
- Green: a temporary isolated Python 3.9 virtual environment installed only `Server/requirements-dev.txt`; `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests/test_safety_policy.py -q` reports `10 passed in 0.03s`.
- Assertion parity: all 26 original assertions are retained. The two original subtest loops are pytest parameters, producing ten collected cases from six named behaviors.
- Production seam: `mlx_vlm_runner.py` imports Pillow locally inside `prepare_image_for_mlx`; importing the JSON normalizer with system Python succeeds and leaves `PIL` absent from `sys.modules`.
- Removed obsolete duplicate: `Server/test_safety_policy.py` was deleted only after the structured port passed; Git retains its history.
- Network/model proof: tests exercise pure sanitation/normalization only; no HTTP calls, subprocesses, image decoding, or optional model dependencies are invoked.
- Environment note: the first pip attempt was network-blocked in the sandbox; the approved retry installed dev dependencies into `/private/tmp`, not the repository or runtime requirements.
- `git diff --check`: passed.
- P1-T02 exit: passed; GAP-0-02 is closed for policy/normalizer collection.

## P1-T03 — Server HTTP characterization

- Status: Complete.
- Red intent: current routes have no endpoint tests. New tests will use an ephemeral loopback server and replace only external VLM/Tavily/sticker boundaries.
- Red result: nine collected API cases initially failed at loopback bind with sandbox `PermissionError`, demonstrating an execution restriction rather than an app defect.
- Green: the approved loopback-only retry `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests/test_api.py -q` reports `9 passed in 4.60s`.
- Coverage: health dependency flags; GET/POST 404; JSON 401; bearer and custom-token auth; missing image 400; deterministic VLM-to-heuristic fallback; local retrieval; missing/unsafe question 400; sticker backend 501.
- Isolation: only `127.0.0.1` ephemeral sockets are used. VLM, Tavily, and sticker boundaries are replaced; no public network or model is used.
- Production changes: none. The existing `ThreadingHTTPServer` and handler are directly characterizable, so no speculative server-construction abstraction was added.
- P1-T03 exit: passed.

## P1-T04 — Shared contract fixtures

- Status: Complete (Python validation; Swift decoding is explicitly completed in P1-T06).
- Red intent: contract examples currently exist only implicitly in Swift/Python DTO code; Python tests will validate fictional shared JSON before Swift target integration.
- Red result: the first fixture run failed because the heuristic fixture omitted fields that `sanitized_card` always materializes.
- Green: after representing the actual serializer output, `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests/test_contract_fixtures.py -q` reports `8 passed in 0.02s`.
- Fixtures: eleven fictional JSON documents cover understand request/success/heuristic/high/contextual/lenient, retrieve request/with sources/without sources, sticker metadata, and server error.
- Safety/privacy: no keys, real images, child data, reachable source URLs, or service output is present; the only URL uses the reserved `.invalid` domain.
- Optional/lenient contract: retrieval `sources` may be absent; optional card fields may be null/absent; confidence may be a numeric string; unknown risk/personality/emotion/voice enums degrade to safe server defaults and Swift nil characterization.
- New gap GAP-1-01: current heuristic sanitation says `It looks like a object.` and `...as a object.`. The fixture intentionally preserves it; grammatical correction belongs to later policy gap work with a failing test.
- P1-T04 exit: passed for server validation; fixture decoding remains a mandatory P1-T06 gate.

## P1-T05 — iOS test targets

- Status: Complete.
- Red baseline: `xcodebuild -list -project kida.xcodeproj` exposes only the `Kida` target/scheme; `KidaTests` and `KidaUITests` folders/targets do not exist.
- Green project validation: `plutil -lint kida.xcodeproj/project.pbxproj` reports OK; Xcode lists `Kida`, `KidaTests`, and `KidaUITests` targets under the generated `Kida` scheme.
- Green compile: generic simulator `build-for-testing` reports a three-target dependency graph and `TEST BUILD SUCCEEDED`; both arm64 and x86_64 test bundles compile.
- Test styles: Swift Testing for deterministic unit tests; XCTest/XCUITest for UI navigation.
- UI smoke path: wait for onboarding by element existence, tap Get Started, then navigate Collection → Scan → Collection. No fixed sleep was added to the test; the app's existing splash delay remains characterized behavior.
- Isolation: the test code itself does not request permissions, create frames, contact a server, or invoke model APIs. Full launch execution is validated separately because current app composition eagerly prepares SAM after launch.
- Scheme note: Xcode's generated `Kida` scheme automatically includes both test targets in `build-for-testing`; no duplicate hand-authored scheme file was needed.
- P1-T05 exit: passed.

## P1-T06 — iOS domain and contract characterization

- Status: Complete.
- Red intent: replace the smoke-only unit suite with matrices for current normalization, DTO sanitation, risk/personality, SAM math, fact ranking, and every shared object-card fixture.
- Red result: the first simulator execution passed 12 tests and failed two assertions. One assumed exact `CGRect` floating-point equality after normalized-coordinate conversion; the other accidentally expressed `Optional.none` instead of the domain value `ObjectRiskLevel.none`.
- Green: after correcting those two test specifications without changing production behavior, `xcodebuild ... test -only-testing:KidaTests` reports `TEST SUCCEEDED` with 14 tests passed.
- Contract coverage: Swift decodes all six shared JSON documents containing `objectIntelligence`, including numeric-string confidence, absent optionals, unknown enum values, retrieval responses, and the intentionally preserved heuristic grammar in GAP-1-01.
- Domain coverage: label normalization, card sanitation, risk/personality policy, normalized SAM rectangles/centroids, and fact-store ranking are characterized.
- Warning refinement for GAP-0-03: broader simulator compilation also reports non-Sendable `CVPixelBuffer` crossings in `VisionObjectSegmenter`, actor-isolation calls in `AIDebugLogger`, and multiple SAM2 model/helper isolation warnings in addition to the baseline `ScanViewModel` default-initializer warnings. Phase 1 records these; it does not mix concurrency migration into characterization.
- P1-T06 exit: passed.

## P1-T07 — Substitution seams and scan orchestration

- Status: Complete.
- Red intent: deterministic tests require capability seams for placement, segmentation, understanding, persona/chat, voice, sticker, persistence, HTTP, time, and phrase choice without loading models or reaching the network.
- First red result: the initial test compile fails in `ProviderSeamTests` because nested Swift Testing `#require` macros recursively expand. This is a test-construction issue, not production behavior; the test will use an explicit fixture-response guard.
- Green: the explicit fixture guard compiles, and the simulator unit command reports `TEST SUCCEEDED` with 21 tests passed: the prior 14 plus four scan-orchestration and three provider/seam tests.
- Orchestration coverage: immediate duplicate intents produce one segmentation; a segmentation centroid becomes the screen placement point; nil segmentation uses the tap while nil placement resets scanning; cancellation invalidates an in-flight result before placement.
- Provider coverage: cascading understanding providers are called in order, and the Mac provider decodes a fixture response through an injected transport while using no real socket.
- Capability seams: placement, segmentation, understanding, persona/chat, voice, sticker, persistence, HTTP, clock, and phrase choice now have injectable capability boundaries. Production convenience initialization retains the prior concrete defaults.
- Minimal safety correction: `ScanViewModel` now uses a generation token so an explicitly cancelled scan cannot place a stale segmentation result. This closes the race exposed by the required test without restructuring later persona/business workflows.
- Deferred seam use: persistence, chat-response, voice-playback, and sticker fakes prove substitutability but are not driven end-to-end by the initial-placement tests because those workflows occur after placement/persona enrichment; their orchestration remains assigned to later focused phases.
- Isolation: test construction injects a no-op model-preparation closure and fake segmenter; no production model, public network, camera, or microphone is invoked.
- Environment note: the first rerun could not access CoreSimulator under the filesystem sandbox. The approved CoreSimulator execution passed; this is an environment constraint, not an app failure.
- P1-T07 exit: passed.

## P1-T08 — Local verification gate

- Status: Complete.
- Red intent: commands now exist in task evidence, but the repository has no single documented dependency-light path for a human or AI executor to reproduce the server, iOS unit/UI, and unsigned-build gates.
- Green documentation: `TESTING.md` provides ordered server setup/tests, simulator selection, iOS unit/contracts, permission-independent UI smoke, unsigned device build, gate interpretation, and explicit physical-device/service exclusions. A wrapper script was intentionally not added because the direct commands remain short and make the selected simulator visible.
- Server gate: `/private/tmp/KidaPhase1Venv/bin/python -m pytest Server/tests -q` reports `27 passed in 4.61s`.
- iOS unit/contract gate: the final incremental command reports exit 0 with 21 tests passed. The provider transport is fake, scan dependencies are injected, and `shouldPrepareDependencies: false` prevents model preparation.
- UI gate: `KidaLaunchNavigationTests` reports one test passed in 12.195 seconds. Its `-kida-ui-smoke-test` argument skips eager SAM/character preparation only for this smoke launch; normal app launches keep prior preparation behavior.
- Unsigned build gate: generic iOS Debug build exits 0.
- Warning baseline: SAM2 actor/model/helper isolation warnings, Vision `CVPixelBuffer` Sendable/await warnings, `AIDebugLogger` actor-isolated constant warnings, and deprecated `UIRequiresFullScreen` all reproduce. They are recorded work, not suppressed. The earlier test-only ambiguous optional warning was removed with an explicit domain enum value.
- Network/model proof: server tests use pure functions or ephemeral loopback with VLM/Tavily/sticker patches; iOS units inject all invoked boundaries; UI launch skips model preparation and does not enter Scan camera content; no public endpoint or production model is invoked.
- P1-T08 exit: passed.

## P1-T09 — Closeout audit and checkpoint

- Status: Technical work complete; awaiting human checkpoint.
- Scope: classify every earlier unused-code candidate and new Phase 1 seam, reconcile gaps and documentation, then stop before staging or committing.
- Dead-code result: `DEAD_CODE_AUDIT.md` accounts for every Phase 0 candidate and every new Phase 1 seam/double/fixture/dependency. No production candidate was deleted; only the assertion-equivalent obsolete Python script test was removed.
- Architecture review: an update was required now. `APP_ARCHITECTURE.md` now reflects three Xcode targets, structured tests, shared fixtures, new seams, current onboarding behavior, current counts, warning/gap state, and the successful Phase 1 gate. A final reconciliation remains mandatory after the entire plan.
- Gap reconciliation: GAP-0-01/02/04 are closed for this phase; GAP-0-03 and GAP-0-05 remain explicitly owned later. GAP-1-01 grammar, GAP-1-02 onboarding persistence, GAP-1-03 expanded Swift isolation surface, GAP-1-04 UI eager-model testing, and GAP-1-05 hosted enforcement are recorded with dispositions; GAP-1-04 is closed by the scoped UI launch seam.
- Summary: `SUMMARY.md` records changes, compatibility, exact gates, quality score movement, plan deviations, and sequential Phase 2 recommendations.
- Final repository audit: branch `current-main` remains at `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49`; Git reports one worktree; the index is empty; `git diff --check` passes; `plutil` validates the project; no generated build output, environment, credential, or unrelated path appears in status.
- Commit boundary: index remains empty; executor created no commit. Recommend one human checkpoint containing the intentional Phase 1 working tree with message `test: establish client and server characterization harnesses`.
- P1-T09 exit: technical work passed. Phase 1 must remain inactive for implementation and cannot advance to Phase 2 until the human commit/review is verified.

## Evidence log

Subsequent task evidence is appended here only after its task becomes active.
