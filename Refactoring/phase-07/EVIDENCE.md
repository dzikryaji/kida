# Phase 7 Evidence — Remove dead code, unused resources, and obsolete dependencies

## P7-T01 — Checkpoint, plan, baseline, and toolchain

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T01 ran as the only active task. No other phase, task, agent, worktree, or repository implementation stream was active.
- Phase 6 checkpoint: `9c0cde96b9ab21e1c6b29eefdef621593e3204f7`, subject `refactor: modularize Python server`, human-authored/committed by Dzikry Aji Santoso, parent `dbf5da0`, with the expected 67-file Phase 6 scope.
- Repository preflight: branch `current-main`; tree/index clean; exactly one worktree.
- Plan expansion: P7-T01 through P7-T12 define strict candidate discovery, Swift declarations/files/resources/config, Python modules, server scripts/dependencies, test artifacts, final re-audit, device decision, and closeout. No deletion began during planning.
- Disposable environment: created `/private/tmp/KidaPhase7Venv` from tracked `Server/requirements-dev.txt`; pytest 8.4.2, pytest-cov 6.3.0, and Coverage.py 7.10.7 installed outside the repository.
- Server baseline: 192/192 tests passed in 14.77 seconds with branch coverage. Total `kida_server` branch-aware coverage is 87%; API/application and object/question/fact services remain 99–100%. Optional ML/image adapter paths account for most uncovered branches.
- iOS baseline: complete `Kida` scheme exited 0 on the iPhone 17 Pro simulator with parallel testing disabled.
- Build baseline: unsigned generic-iOS Debug and Release builds both exited 0 in isolated `/private/tmp/KidaPhase7*DerivedData` directories.
- Warning baseline: Debug repeats three `AIDebugLogger.maxCharacters` isolation warnings, SAM model/helper isolation warnings, Vision `CVPixelBuffer` sendability/implicit-await warnings, and `UIRequiresFullScreen` deprecation. Release omits Debug-only logger warnings and repeats SAM/Vision/deprecation warnings. Complete tests repeat only deprecation and non-failing LLDB debugger-store diagnostics. No new Phase 7 warning exists.
- Syntax/import/launcher baseline: Python compilation passed with bytecode redirected outside Git. Fresh base imports passed while Pillow, torch, transformers, rembg, ONNX runtime, and MLX were blocked; optional sticker backend stayed unloaded. All four shell scripts and legacy/package/MLX help commands passed.
- Project inventory: 280 tracked files: 123 Swift, 63 Python, 4 shell, and 22 JSON files. Xcode exposes Debug/Release, one `Kida` scheme, and `Kida`, `KidaTests`, `KidaUITests` targets. Repository is about 305 MB; three SAM packages total about 90 MB, eight USDZ files about 36 MB, and `mug2.imageset` about 8 MB.
- Hotspots: largest Swift files are `CharacterFaceFactory.swift` 621, `AppleGroundedChatService.swift` 573, `ScanViewModel.swift` 491, `SAM2ObjectSegmenter.swift` 476, and `VisionObjectSegmenter.swift` 457 lines. Largest production Python file remains 248 lines. Size alone is not deletion proof.
- Dynamic inventory: runtime lookup searches confirm all three SAM model families, all eight USDZ names, `Splashscreen`, SwiftData/Codable contracts, and Python optional/backend entry points require special handling. Built Debug app contains all three compiled ML models and all eight USDZ assets; catalog images are packed into `Assets.car`.
- Xcode metadata correction: Phase 0/1 described tracked `xcuserdata`, but current `git ls-files` finds none. Ignored local user state remains outside repository portability scope; P7-T04 must classify it without assuming deletion authority.
- Analyzer toolchain: installed Ruff 0.13.3 and Vulture 2.14 in disposable Phase 7 environment; installed Periphery 3.8.0 through Homebrew; Coverage.py is 7.10.7. Tools are report-only. Periphery upstream is archived and Homebrew marks formula deprecated as of 2026-08-12, so its output must be corroborated.
- Secret gate: only `Server/.env.example` is tracked. An overly broad local inventory command encountered ignored `Supporting/Secrets.xcconfig` and printed live-looking credentials to terminal output. No values were copied into repository records. Maintainer should rotate exposed credentials; later secret scans must operate on `git ls-files`/`git grep` only.
- Repository result: Phase 7 planning records are the only changes; index empty; one worktree; no bytecode, coverage, patch, reject, backup, or generated artifact exists in Git.

P7-T01 passed. P7-T02 is the sole next legal task.

## P7-T02 — Analyzer and manual candidate reports

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T02 ran only after P7-T01 completed and as the only active task. It made no production, test, resource, or build-setting change.
- Periphery 3.8.0: project/scheme scan with SwiftUI-preview, Codable, and Objective-C retention flags completed against an unsigned generic-iOS Debug build. It reported 56 rows: 38 production and 18 test rows. Every row is represented individually or in a same-risk group in `DEAD_CODE_AUDIT.md`.
- Ruff 0.13.3: `F401,F811,F821,F822,F823,F841` scan reported exactly two unused test imports, `json` and `SimpleNamespace`, in `Server/tests/test_vlm_adapters.py`; no production finding.
- Vulture 2.14: no finding at 80% confidence. Its five 60%-confidence findings are framework hooks: `daemon_threads`, `do_GET`, `do_POST`, and `log_message`; these are retained false positives because the standard-library HTTP runtime consumes them.
- Manual corroboration separated synthesized value semantics (`SessionID.rawValue`, `LegacyScanSnapshot` fields), framework/protocol hooks, dynamic resources, persisted/public shapes, dormant product-gap implementations, and deletion candidates. Gap A segmenters, Gap C sticker parameters, and Gap F full-screen policy are Deferred rather than silently removed.
- Compiler warning carry-over remains deferred because the warnings concern Swift concurrency migration or the Gap F plist decision, not unused declarations.
- No analyzer performed an automatic rewrite or deletion. No finding remains unrouted.

P7-T02 passed. P7-T03 is the sole next legal task.

## P7-T03 — Swift declaration cleanup

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T03 began only after P7-T02 completed and was the only active task.
- Characterization gate before deletion: 26 tests across conversation, voice, scan frame, persona, character visuals, and collection presentation passed.
- Removed the uncomposed 159-line `LocalPersonaFactory` file; the unused `MouthShape` type and two voice-profile constants; unused risk/personality wrappers and Debug self-check; three unused voice methods; unread speech-service state; two unused helper parameters; unused conversation-history fields; five unused scan-result metadata fields; five unused collection-presentation methods; and the unused face-builder protocol requirement/test stub.
- Boundary decisions: retained the concrete `CharacterFaceFactory.preloadBaseFace()` because the composition root calls it; retained synthesized identity/snapshot fields as false positives; retained `HybridObjectSegmenter`/`VisionObjectSegmenter` for Gap A and sticker geometry parameters for Gap C.
- Post-removal focused gate: 32 tests across eight suites passed, including image boundary and scan orchestration coverage added to the pre-removal set.
- Complete iOS gate: 145 Swift Testing tests and both UI tests passed. Simulator-only RealityKit/Core ML diagnostics and the existing LLDB store messages remained non-failing and unchanged in ownership.
- No persisted/Codable/API schema was changed. The remaining repository persistence methods are owned by P7-T06.

P7-T03 passed. P7-T04 is the sole next legal task.

## P7-T04 — Swift files, duplicates, target membership, and Xcode metadata

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T04 began only after P7-T03 completed and was the only active task.
- File audit: after the P7-T03 factory deletion, every remaining tracked Swift file contains an active declaration/function responsibility; content hashes found no duplicate Swift file; no `.orig`, `.rej`, editor-backup, or second project bundle exists.
- Metadata correction: an exact case-insensitive Git-path query found four tracked personal files that P7-T01's case-sensitive query missed: one binary Xcode UI state file, two per-user scheme-management plists, and one per-user breakpoint list. `.gitignore` already rejects all four paths, proving repository policy treats them as local state.
- Removal: moved only those four files to recoverable `/private/tmp/KidaPhase7RemovedXcodeState` copies. Their Git deletions remain unstaged. Shared project configuration and scheme behavior were untouched.
- Project discovery after removal: one `Kida` scheme, `Kida`/`KidaTests`/`KidaUITests` targets, and Debug/Release configurations remain discoverable.
- Validation: the complete iOS gate immediately before metadata removal passed 145 Swift Testing tests and two UI tests. Unsigned generic-iOS Debug and Release builds after removal both passed.

P7-T04 passed. P7-T05 is the sole next legal task.

## P7-T05 — Assets, USDZ, Core ML, and fixtures

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T05 began only after P7-T04 completed and was the only active task.
- Three mug image sets had repeated Phase 0/1 search evidence plus a fresh exact audit showing no `Image`, `UIImage(named:)`, generated-symbol, preview, test, documentation, or dynamic bundle lookup. Before removal, `assetutil` proved their only build effect was packing `mug`, `mug1`, and `mug2` into `Assets.car`.
- Removal: moved the three exact image-set directories to recoverable `/private/tmp/KidaPhase7RemovedAssets` copies. This removes six tracked files and about 8 MB from the unsigned app product; deletions remain unstaged.
- Post-removal asset catalog contains only the live `AccentColor`, `AppIcon`, and `Splashscreen` names. The splash screen remains directly loaded by SwiftUI.
- Retained resources: all three compiled SAM models remain in the built app and match exact runtime loader strings. All eight USDZ files remain in the built app and match the character-factory asset map.
- Validation: unsigned generic-iOS Debug build passed after deletion. This batch touched no referenced AR/model/camera/audio/persistence resource, so it requires no new physical-device checklist; prior device validation remains applicable to retained resources.

P7-T05 passed. P7-T06 is the sole next legal task.

## P7-T06 — Configuration, build settings, persistence, and schemas

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T06 began only after P7-T05 completed and was the only active task.
- Persistence characterization already covered live add, sorted fetch, image load, single-item deletion, file cleanup, and SwiftData round trip. Exact reference and Periphery evidence showed search, update, batch deletion, and image replacement were called only by direct adapter tests and unused test doubles.
- Removed those unused operations from `ScannedItemStoring`, `ImageStoring`, concrete repositories, fakes, and obsolete assertions. The five persisted `ScannedItem` fields and live add/read/delete behavior remain unchanged. Gap D remains a lower-priority product gap and must reintroduce search only when a UI/use-case test needs it.
- Configuration parity found seven legacy ElevenLabs plist keys with no runtime parser: calm, cheerful, energetic, gentle, generic, and wise voice IDs plus model ID. Removed them; retained the live `ElevenLabsAPIKey`. Gemini and Mac VLM keys remain one-to-one with runtime parsers.
- Retained all OS-owned bundle/version, permission, launch, orientation, ATS, and indirect-input keys. `UIRequiresFullScreen` remains Deferred to Gap F because removing it changes iPad/orientation product behavior.
- `plutil` passed. Twenty-one focused persistence, saving, collection, voice, and configuration tests passed. No persisted schema, Codable contract, HTTP route, permission, or auth behavior changed.

P7-T06 passed. P7-T07 is the sole next legal task.

## P7-T07 — Python declarations, modules, imports, and compatibility facades

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T07 began only after P7-T06 completed and was the only active task.
- Removed the only two confirmed Python findings: unused `json` and `SimpleNamespace` test imports. Ruff now passes the pinned unused/redefinition rule set; Vulture has zero findings at 80% confidence.
- Retained the standard-library HTTP handler and threading hooks reported only at Vulture's 60% confidence because runtime dispatch consumes them and loopback tests execute them.
- Retained all top-level compatibility modules and `app.py` re-exports. Exact identity/import smoke, documented launchers, monkeypatch tests, legacy/package server help, and MLX runner help prove these are compatibility surfaces rather than dead modules.
- The first complete suite attempt inside the restricted sandbox produced 28 localhost-bind failures and 164 passes; this was an execution-environment denial, not a code regression. Re-running with localhost permission passed all 192 tests in 14.64 seconds with 87% branch coverage.
- No production Python declaration, module, public export, route, CLI, dynamic optional import, or compatibility façade was removed.

P7-T07 passed. P7-T08 is the sole next legal task.

## P7-T08 — Server scripts, requirements, and optional profiles

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T08 began only after P7-T07 completed and was the only active task.
- Inventory correction: the repository has five, not four, requirements files: dev, MLX, SmolVLM-over-MLX, sticker CPU, and sticker GPU. Their include graph parsed successfully; the clean Phase 7 dev environment was already created from the dev profile and passed 192 tests.
- Every optional dependency maps to a documented backend/profile. Direct runtime imports cover MLX-VLM, torch/transformers, and rembg; torchvision, num2words, timm, einops, kornia, and ONNX runtime belong to the supported model/backend dependency stacks rather than being ordinary application imports.
- All four shell scripts pass `bash -n`. README references every launcher/download script and every optional requirements profile. The FastVLM and SmolVLM wrappers delegate to the live MLX launcher; server and MLX CLI/help paths plus command-construction tests passed in P7-T07.
- Pip 21.2.4 in the Python 3.9 disposable environment does not support `--dry-run`; optional ML/model installs would download large packages/models and were not required to prove manifest ownership. This limitation is recorded, not treated as absence evidence.
- Decision: retain all five profiles and all four scripts. No supported launcher/profile had sufficient compatibility evidence for removal, and no dependency upgrade belongs to Phase 7.

P7-T08 passed. P7-T09 is the sole next legal task.

## P7-T09 — Tests, doubles, fixtures, comments, and generated artifacts

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T09 began only after P7-T08 completed and was the only active task.
- Comment audit found one obsolete executable-code block: `KidaModels.swift` duplicated domain models and a stale SAM usage implementation, referenced removed metadata, and incorrectly claimed the file was outside the app target. Removed the block while retaining the active detected-object, segmentation, and coordinate-math declarations; the file fell from 418 to 63 lines.
- No other commented-out Swift/Python implementation declaration remains. Eight focused SAM math, image-boundary, and scan-frame tests passed after cleanup.
- Test inventory: Python discovery still collects 192 tests. Swift test files either declare discovered tests or are the referenced shared `TestDoubles.swift`; Python `conftest.py` remains discovered support. All eleven shared JSON contract fixtures have at least one external consumer.
- Periphery's `LegacyScanSnapshot` rows remain false positives because characterization compares the synthesized whole value. Protocol-conformance test parameters retained for Gap C remain deferred.
- Removed local `.coverage`, `.pytest_cache`, and `.DS_Store` artifacts recoverably into `/private/tmp/KidaPhase7RemovedGenerated`. Added `.coverage`, `.pytest_cache/`, `coverage.xml`, and `htmlcov/` to `.gitignore` so repeat validation stays outside Git.

P7-T09 passed. P7-T10 is the sole next legal task.

## P7-T10 — Final analyzer reconciliation

- Date: 2026-09-08.
- Status: Complete.
- Sequential lock: P7-T10 began only after P7-T09 completed and was the only active task.
- Ruff 0.13.3 reports zero findings for the pinned F401/F811/F821/F822/F823/F841 rules.
- Vulture 2.14 reports zero findings at 80% confidence. At 60%, it repeats only the five documented standard-library HTTP/thread framework hooks.
- Periphery 3.8.0 fell from 56 rows to 18. All seven production rows are resolved: synthesized `SessionID` identity is a false positive; two segmenters are Deferred Gap A implementations; four sticker parameters are the Deferred Gap C seam. Eleven test rows are synthesized snapshot equality or Gap C protocol conformance.
- Every audit candidate is now Remove-completed, Retain, Deferred with owner/revalidation trigger, or False positive. There is no Unresolved row and zero confirmed-unused item remains.

P7-T10 passed. P7-T11 is the sole next legal task.

## P7-T11 — Physical-device decision

- Date: 2026-09-08.
- Status: Complete; no new physical-device run required.
- Sequential lock: P7-T11 began only after P7-T10 completed and was the only active task.
- Phase 7 did not change any referenced USDZ/Core ML asset, AR placement/rendering path, camera/SAM implementation, speech/audio behavior, network endpoint, persistence schema, or migration behavior.
- Removed image assets had no source, preview, test, documentation, generated-symbol, or dynamic lookup and disappeared only from `Assets.car`. Removed plist entries had no runtime parser. Persistence changes removed uncalled internal operations while retaining the stored schema and live add/read/delete paths.
- The prior user-confirmed physical checks from Phases 4–6 therefore remain valid for all device-dependent behavior retained by Phase 7. Repeating camera/AR/audio/network checks would not exercise a changed code path.

P7-T11 passed. P7-T12 is the sole next legal task.

## P7-T12 — Final validation, architecture snapshot, summary, and checkpoint request

- Date: 2026-09-08.
- Status: Technical work complete; awaiting human-created Phase 7 checkpoint.
- Sequential lock: P7-T12 began only after P7-T11 completed. P7-T01 through P7-T12 ran in order with no parallel phase, task, agent, worktree, or repository implementation stream.
- Analyzer gate: Ruff reports zero; Vulture reports zero at 80% and only five recorded framework hooks at 60%; Periphery reports 18 fully resolved false-positive/deferred rows versus 56 at baseline.
- Server gate: Python compileall with bytecode outside Git and all four shell syntax checks passed. The complete suite passed 192/192 in 14.55 seconds with 87% branch-aware `kida_server` coverage; API/application and services remain 99–100%.
- iOS gate: the complete scheme passed 145 Swift Testing cases and both UI journeys on the iPhone 17 Pro simulator with parallel testing disabled.
- Build gate: final isolated unsigned generic-iOS Debug and Release builds passed. Warning inventory contains only carried `UIRequiresFullScreen`, SAM/Vision/logger Swift-concurrency warnings, and Xcode's no-AppIntents metadata notice; no Phase 7 regression warning appeared.
- Resource gate: final catalog contains only AccentColor, AppIcon, and Splashscreen. All three compiled SAM models and all eight USDZ assets remain in the app bundle under their runtime names.
- Contract/config/persistence gate: shared fixtures remain consumed; live plist values map to parsers or OS contracts; `plutil` passes; SwiftData fields and live add/read/delete semantics remain intact; server routes/CLIs/compatibility imports remain intact.
- Repository gate: `git diff --check` passes; index is empty; branch is `current-main` at starting checkpoint `9c0cde9`; exactly one worktree exists. Final generated `.coverage`/`.pytest_cache` and regenerated personal Xcode state were removed after validation; no bytecode, coverage, cache, patch, reject, backup, or macOS artifact remains.
- Secret gate: inspection is restricted to tracked filenames/content. No private configuration file is staged or included in the Phase 7 scope. Previously exposed local credentials still require maintainer rotation; no credential value is reproduced in these records.
- Documentation: `APP_ARCHITECTURE.md` now reflects Phase 7 cleanup, real bundle identifier, current resource/config/persistence truth, known gaps, and validation. `SUMMARY.md` records removals, scores, deviations, rollback, and Phase 8 recommendations.
- Commit boundary: Codex did not stage or commit. Recommended human message: `refactor: remove confirmed unused code and resources`.

P7-T12 technical work passed. Await the human Phase 7 checkpoint; do not start Phase 8 yet.
