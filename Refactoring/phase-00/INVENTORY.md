# Phase 0 read-only repository and dead-code inventory

Snapshot: `current-main` at `ba775da78666f2a188afe15837d7bd2d67b43cb9`, inspected 2026-08-25.

This is a candidate inventory, not deletion authorization. A text search or warning alone cannot prove an item unused. Later removal requires characterization coverage, project/build and dynamic-use checks, at least two evidence sources where practical, and validation after each small batch.

## Coverage and tools

| Category | Baseline inventory |
|---|---|
| Tracked files | 94 |
| Swift | 35 files, 10,279 lines |
| Python | 4 files, 1,967 lines |
| Shell launch/download scripts | 4 |
| Requirements profiles | 4 |
| Xcode targets/schemes | One app target and one scheme, both `Kida`; no iOS test target |
| Python tests | One script-style `Server/test_safety_policy.py`; blocked before discovery under system Python by missing Pillow |
| Core ML packages | 3 packages, approximately 90 MB total |
| USDZ resources | 8 files, approximately 36 MB total |
| Asset catalog | 6 sets, approximately 9.5 MB total |
| Whole-program analyzers | `periphery`, `ruff`, and `vulture` are not installed/available in the Phase 0 shell |

## Responsibility and size hotspots

These are decomposition/test candidates, not unused-code claims.

| File | Lines | Initial concern |
|---|---:|---|
| `FoundationPersonaGenerator.swift` | 1,516 | Policy, model transport, tools, validation, recovery, and mapping coexist |
| `CharacterEntityFactory.swift` | 1,002 | Loading, composition, expression, animation, accessories, and bubbles coexist |
| `ObjectIntelligenceServices.swift` | 902 | Contracts, DTOs, cascade, providers, networking, and facts coexist |
| `ScanViewModel.swift` | 880 | Owns most scan/conversation/save orchestration and platform entities |
| `ScanView.swift` | 719 | Main feature layout plus substantial components |
| `kida_vlm_server.py` | 1,244 | Transport, auth, policy, VLM, retrieval, sanitation, cache, and sticker routing coexist |

Additional large files requiring responsibility review include `SAM2ObjectSegmenter.swift` (474), `VisionObjectSegmenter.swift` (456), `AIModels.swift` (447), `KidaModels.swift` (418), and `ObjectPersonality.swift` (306).

## Initial unused/duplicate candidates

| Candidate | Evidence observed | Dynamic/contract caution | Current classification and later proof |
|---|---|---|---|
| `Kida/AR/FaceEntityFactory.swift` | All 541 lines are comments; no live declaration; active compatibility name is a typealias in `CharacterEntityFactory.swift`; unsigned build succeeds | Review comments for unique historical behavior before deletion | Strong removal candidate; characterize active face behavior and compare history first |
| `Kida/AR/BubbleEntityFactory.swift` | All 282 lines are comments; no live declaration; active compatibility name is a typealias in `CharacterEntityFactory.swift`; unsigned build succeeds | Review comments for unique bubble behavior before deletion | Strong removal candidate; characterize active bubble behavior and compare history first |
| Commented implementation blocks in `KidaModels.swift` | 327 of 418 lines begin as comments, including older segmentation material | Some comments may be valuable invariants/docs rather than dead implementation | Split documentation from historical code; delete confirmed historical blocks after characterization |
| `LocalPersonaFactory` / `LocalPersonaFactory.swift` | One declaration hit in the entire Swift tree and no call-site hit | Static analyzer and behavior comparison are still required | Strong candidate; verify no preview/test/generated use and preserve any unique fallback behavior with tests |
| `HybridObjectSegmenter` | One declaration hit; production default constructs `SAM2ObjectSegmenter` directly | It represents the explicitly planned SAM-to-Vision known gap, so absence from the current path is intentional evidence, not automatic dead code | Retain pending Gap A decision/TDD; remove only if product rejects fallback |
| `mug.imageset`, `mug1.imageset`, `mug2.imageset` | No `Image`, `UIImage(named:)`, or generated asset-symbol reference found; textual “mug” domain labels are unrelated to asset loading | Check previews, bundle lookups, UI tests, and built asset catalog before deletion | Removal candidates; verify built-bundle use and product fixture intent |
| Tracked `kida.xcodeproj/**/xcuserdata` | Four personal UI-state/scheme/breakpoint paths remain tracked despite ignore rules | Confirm no shared scheme/build behavior relies on personal files | Repository-hygiene removal candidate with before/after `xcodebuild -list` and build |
| Ignored `Kida 2.xcodeproj` | Contains five user-state files only; no `project.pbxproj` or workspace contents | It is untracked local state, not production source | Confirmed disposable local residue; do not delete without an explicit cleanup action |
| `UIRequiresFullScreen` | Xcode reports it deprecated from iOS 26.0 | Product must decide iPad/orientation support before removal | Configuration migration candidate, not ordinary dead code |

## Resources and dynamic-use checks

- All three SAM model package base names are loaded by string from `SAM2ObjectSegmenter.swift`; they are runtime resources and not unused candidates.
- All eight USDZ names map to face parts or personality accessories in `CharacterEntityFactory.swift`; bundle/device verification is required before any removal.
- `Splashscreen.imageset` is loaded by `SplashScreen`; `AppIcon` and `AccentColor` are build-setting/catalog conventions.
- The three mug asset sets remain candidates because only the word “mug” appears in domain label/fact data, not in an asset-loading API.
- Files under the filesystem-synchronized `Kida/` root participate in the target unless excluded. Comment-only files can therefore be present in the target without providing declarations.

## Server routes, scripts, configuration, and dependencies

- Active handlers: `GET /health`; `POST /object/understand`, `/object/sticker`, and `/object/retrieve`.
- The client documents/uses the three object capabilities, while `/health` is an operator readiness endpoint.
- All four scripts are referenced by `Server/README.md`: FastVLM download, FastVLM launch, MLX launch, and SmolVLM launch.
- All four requirements profiles have a documented/source relationship: MLX base, SmolVLM extending MLX, CPU sticker, and GPU sticker referenced by `sticker_service.py`.
- No script or dependency profile is classified unused in Phase 0. Clean-environment installs, import tracing, and per-profile smoke tests are still required before retention/removal is proven.
- Server environment usage includes VLM host/port/token/source, MLX model/runtime/generation settings, FastVLM command/timeout, Tavily settings, and sticker backend/model/provider/warm-up settings. Documentation/template parity needs a later configuration audit.
- Client plist/build configuration includes provider keys/voice IDs, VLM URL/token/timeout, privacy usage descriptions, local-network transport, orientation, launch, version, and bundle metadata. Removing any key requires code/build lookup plus behavior or product evidence.

## Initial gap dispositions

- Phase 1 must add a dependency-light server test harness before server refactoring.
- Phase 1 must record the Swift warning baseline and characterize SAM isolation/cancellation behavior before changing it.
- Phase 1 characterization must reverify claims that originated from the removed pre-baseline working tree.
- The later dead-code phase must evaluate every candidate above with compiler/analyzer, reference/project/build, tests, and dynamic-use evidence; it must not treat this inventory as proof by itself.
- The final architecture reconciliation must update counts, paths, active implementations, gaps, and replication instructions from the post-refactoring tree.
