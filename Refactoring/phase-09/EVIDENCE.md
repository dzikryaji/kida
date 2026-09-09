# Phase 9 Evidence — Local safety and segmentation reliability

## P9-T01 — Unlock, inventory, and baseline

- Date: 2026-09-09.
- Status: Complete.
- Branch/checkpoint: `refactor` at human Phase 8 checkpoint `f3ae3ab6c8387833bf9e17a62ed21d38103973a9` (`chore: finish folder migration, docs and CI`), tracking `origin/refactor`.
- Sequential lock: exactly one worktree exists; index is empty; no parallel phase/task/agent stream exists. Modified files at activation are explained Phase 8 checkpoint-acceptance records created after the human commit; no production source is modified.
- Hosted baseline: Quality run `34298268174` passed. `server-and-repository` passed in 29 seconds; `ios` passed in 8 minutes 25 seconds. The run covers repository-tool tests, tracked-secret scan, Ruff, 192 server tests with coverage, complete iOS scheme, and unsigned Debug/Release builds.
- Hosted maintenance warning: GitHub forced Node.js 20-based `actions/checkout@v4` and `actions/setup-python@v5` onto Node.js 24. This does not fail Phase 9 and is retained as later CI maintenance debt.
- Gap J inventory: `QuestionRetrievalService` receives `is_safe_fact_snippet` from `kida_server.app`; fact policy rejects every string shorter than 18 characters. Direct baseline proves `What can it hold?` is `False` while `A cup can safely hold water for drinking.` is `True`. Search-question precedence, 160-character cleanup, and `Missing searchQuestion` / `Unsafe searchQuestion` errors are already characterized.
- Gap A inventory: `HybridObjectSegmenter` already calls SAM first, checks cancellation before primary and fallback, then calls Vision once after nil primary output. `ScanDependencies.live` still injects `SAM2ObjectSegmenter` directly, and composition tests explicitly preserve that missing-fallback baseline. `ScanFrameProcessor` converts nil segmentation to center-guide placement after a cancellation check.
- Focused server baseline: question service, retrieval package, and policy parity suites pass 23/23; correctness Ruff and tracked-secret scan pass.
- Focused iOS baseline: `AppCompositionTests` and `ScanFrameProcessorTests` pass on the iPhone 17 Pro / iOS 26.5 simulator. Carried `UIRequiresFullScreen` and SAM/Vision/logger concurrency warnings remain unchanged.
- Full baseline source: hosted Quality run covers the canonical full server, complete iOS scheme, Debug build, and Release build at exact checkpoint `f3ae3ab`.
- Physical plan: P9-T06 requires a new device run because production segmentation fallback behavior will change. Measure SAM-success and forced/observed Vision-fallback paths, cancellation, placement, and latency; no prior device result can close that task.

P9-T01 passed. P9-T02 is the sole next legal task.

## P9-T02 — Separate question safety policy

- Date: 2026-09-09.
- Status: Complete.
- Red: `python3 -m pytest -q Server/tests/test_question_retrieval_service.py` failed only `test_safe_short_question_is_accepted`; 8 tests passed. The exact failure was `ValueError: Unsafe searchQuestion` for `What can it hold?`.
- Green: introduced independently named `is_safe_search_question`; production composition and service tests now use it. `is_safe_fact_snippet` retains its 18-character minimum and remains unchanged.
- Safety: short `Buy it?`, longer violent input, URLs, shopping terms, currency, and strings shorter than four characters remain rejected. Unsafe input never reaches retrieval transport.
- Boundary behavior retained: `searchQuestion` still wins over `childQuestion`; Markdown/whitespace cleanup and the 160-character limit remain service-owned.
- Verification: focused service, parity, domain, and composition suites pass 31/31.

P9-T02 passed. P9-T03 is the sole active task.

## P9-T03 — Prove retrieval API and fixture parity

- Date: 2026-09-09.
- Status: Complete.
- Contract: the shared retrieval request fixture now uses `What can it hold?`; schema decode and response encode preserve it exactly, and both package/compatibility policy entry points accept it.
- HTTP: `/object/retrieve` returns 200 and invokes retrieval once for the safe short question; both `Buy it?` and the longer violent question return the existing 400 `Unsafe searchQuestion` contract.
- Compatibility: `kida_policy` and the legacy server facade expose the independently named question policy. Fact-only `fact_retrieval` remains narrow and unchanged.
- Verification: focused service, policy, fixture, API and composition suites pass 60/60. Initial sandbox run had 35 passes and 25 socket-binding permission failures; the approved localhost-capable rerun passed 60/60, proving those failures environmental rather than product failures.

P9-T03 passed. P9-T04 is the sole active task.

## P9-T04 — Characterize segmentation cascade

- Date: 2026-09-09.
- Status: Complete.
- Characterization: SAM success returns immediately and skips Vision; SAM nil calls Vision exactly once with the same pixel buffer, target point, and preview flag; nil target skips SAM and lets Vision choose the foreground instance.
- Red: focused simulator run passed all three new hybrid tests and failed only `AppCompositionTests.liveScanDefaults` and `uiSmokeDefaults`, because production still injected `SAM2ObjectSegmenter` while the desired contract requires `HybridObjectSegmenter`.
- Existing warnings: carried logger, SAM/Vision actor-isolation, and `UIRequiresFullScreen` warnings were observed. No new warning came from the Phase 9 tests.

P9-T04 passed with the intended Red proof. P9-T05 is the sole active task.

## P9-T05 — Activate SAM-to-Vision composition

- Date: 2026-09-09.
- Status: Complete.
- Production change: `ScanDependencies.live` now injects the existing `HybridObjectSegmenter`; `ScanViewModel` and `ScanFrameProcessor` remain unchanged, so segmentation policy has one owner.
- Behavior: SAM success skips Vision; SAM nil calls Vision once with the identical pixel buffer, target point, and preview choice; dual nil remains a nil segmentation and `ScanFrameProcessor` retains guide-center placement.
- Green: focused `AppCompositionTests` and `HybridObjectSegmenterTests` passed. Xcode emitted only the carried `UIRequiresFullScreen` warning on the incremental rerun.

P9-T05 passed. P9-T06 is the sole active task.

## P9-T06 — Cancellation, performance and device proof

- Date: 2026-09-09.
- Status: Complete.
- Red: `HybridObjectSegmenterTests.cancellationDiscardsLatePrimarySuccess` failed because the hybrid returned a SAM result produced after cancellation.
- Green: a post-SAM cancellation gate now discards late success and prevents Vision fallback. Pre-start cancellation also prevents both model calls. Hybrid, scan-frame, and composition tests pass.
- Physical-test plan correction: the original plan required a forced Vision run but defined no deterministic way to select it. A DEBUG-only `-kida-force-vision-segmentation` launch argument now composes the real `VisionObjectSegmenter`; Release ignores this seam and always composes the hybrid. The new composition test failed before the seam and passes after it.
- Performance budget: run three warm scans per path and record the slowest. SAM/hybrid tap-to-placement must be at most 3 seconds; forced Vision tap-to-placement at most 5 seconds; cancel/reset must visibly settle within 1 second with no late placement.
- Automated verification: focused hybrid/composition/frame suites pass; unsigned Debug and Release builds pass; a signed Debug device build passes and installs on paired `Aji's iPhone` (`iPhone 17`). Only carried SAM/Vision/logger isolation and `UIRequiresFullScreen` warnings appear.
- Physical result: after trusting the developer profile, the signed Debug build launched on `Aji's iPhone`. The user passed normal hybrid scans, cancellation/no-late-placement behavior, forced real-Vision scans, blank-surface stability, and the final restored-normal scan. No exact timing values were supplied beyond confirmation that the checklist budgets passed.

### Completed physical checklist

- [x] Trust the developer profile under Settings > General > VPN & Device Management.
- [x] Standard hybrid mode: scan a clear foreground object three times; object placement tracks the tapped object; slowest tap-to-placement is at most 3 seconds.
- [x] Standard hybrid mode: cancel/reset during processing; UI settles within 1 second and no character appears later.
- [x] Forced Vision mode (launched with `-kida-force-vision-segmentation`): scan a clear foreground object three times; placement tracks the object; slowest tap-to-placement is at most 5 seconds.
- [x] Forced Vision mode: scan a blank surface; app remains stable with graceful fallback/no-result behavior.
- [x] Return to standard mode and confirm one final scan succeeds.

P9-T06 passed. P9-T07 is the sole active task.

## P9-T07 — Regression, gap review and checkpoint request

- Date: 2026-09-09.
- Status: Technical work complete; awaiting human checkpoint.
- Sequential execution: P9-T01 through P9-T07 ran in order. One plan task, one worktree, and no agent/parallel repository stream were active.
- Repository gates: `python3 -m unittest discover -s Tools/tests -p 'test_*.py'` passed 7/7; `python3 Tools/check_tracked_secrets.py` passed; `git diff --check` passed; index is empty and exactly one worktree exists on `refactor`.
- Environment correction: system Python lacked Ruff. `/private/tmp/KidaPhase9Venv` was created from `Server/requirements-dev.txt`; its first install attempt was denied network access, and the approved rerun installed the pinned test toolchain. No repository dependency or generated file changed.
- Server gates: Ruff `E4,E7,E9,F` passed. Full `pytest Server/tests -q --cov=Server/kida_server --cov-branch --cov-report=term-missing` passed 197/197 in 15.08 seconds with 87% package branch coverage and 100% question-service coverage.
- iOS gate: canonical complete scheme passed 151 Swift Testing cases across 38 suites plus both XCUITest journeys on iPhone 17 Pro / iOS 26.5 with parallel testing disabled. The xcresult is `/tmp/KidaPhase9TestsDerivedData/Logs/Test/Test-Kida-2026.09.09_14-57-59-+0800.xcresult`.
- Build gate: final isolated unsigned generic-iOS Debug and Release builds passed after all production changes.
- Physical gate: signed Debug build installed and launched on paired Aji's iPhone. The user confirmed normal hybrid scans, cancellation/no-late-placement, forced real-Vision scans, blank-surface stability, and a final restored-normal scan passed the documented budgets.
- Python unused gate: Vulture 2.14 reports zero findings at 80%. Its five 60% rows are the already classified `do_GET`, `do_POST`, `log_message`, and two `daemon_threads` standard-library runtime hooks.
- Swift unused gate: Periphery 3.8.0 reports 10 rows. The only production row is synthesized `ScanSessionCoordinator.SessionID.rawValue`; nine rows are synthesized `LegacyScanSnapshot` equality fields. All are prior false positives. No unresolved production symbol exists, and Hybrid/Vision are no longer dormant Gap A findings.
- Warning reconciliation: only carried SAM/Vision/logger actor/sendability warnings, `UIRequiresFullScreen`, run-destination, simulator RealityKit material, and non-failing LLDB diagnostics remain. No new Phase 9 compiler warning appeared.
- Architecture reconciliation: `APP_ARCHITECTURE.md`, `README.md`, `INTEGRATION_NOTES.md`, `TESTING.md`, `Server/README.md`, and the master plan now describe the live hybrid, separate question/fact policies, current counts, closed Gaps A/J, and remaining risks.
- Plan-versus-reality: forced physical Vision proof needed a missing Debug seam; it was added test-first. Device trust paused the task and was documented. The user confirmed timing budgets but did not provide numeric measurements; no numbers were invented.
- Gap review: Gap A and Gap J are technically closed. No new product gap was created. Node action-runtime maintenance, Swift 6 warnings, and remaining Gaps B–I stay outside Phase 9.
- Rollback: revert the eventual Phase 9 checkpoint as one unit; no data/schema/public-payload migration exists.
- Checkpoint boundary: Codex did not stage, commit, or push. Recommended human commit: `fix: close safety and segmentation fallback gaps`.

P9-T07 passed. Phase 9 technical work is complete. Phase 10 remains locked until the human checkpoint is verified.
