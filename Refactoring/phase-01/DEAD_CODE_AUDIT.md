# Phase 1 dead-code and unused-item audit

Date: 2026-08-25  
Baseline: `current-main` at Phase 0 checkpoint `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49`, plus the unstaged Phase 1 working tree.

This is a classification audit, not deletion authorization. Phase 1 establishes tests and seams; it must not delete Phase 0 candidates before the later capability-specific proof required by the plan. No candidate below was deleted.

## Evidence method

- Re-read every candidate in `Refactoring/phase-00/INVENTORY.md`.
- Searched production, tests, fixtures, project data, configuration, scripts, and documentation for static references.
- Confirmed filesystem-synchronized target behavior and reran server tests, iOS unit/UI tests, and the unsigned build.
- Checked each new protocol, default adapter, test double, fixture, launch flag, and development dependency added in Phase 1.
- Did not infer deletion from text search alone. Periphery, Ruff, and Vulture remain unavailable and dynamic/bundle/device checks are still required where noted.

## Phase 0 candidates

| Candidate | Phase 1 evidence | Classification | Required later action |
|---|---|---|---|
| `Kida/AR/FaceEntityFactory.swift` | Still comment-only; live compatibility name is the `FaceEntityFactory` typealias in `CharacterEntityFactory.swift`; app/tests/build pass | Confirmed non-executable file, retained pending documentation comparison | In the dead-code phase, compare unique comments/history, delete the comment-only file in its own small batch, then run unit/UI/build and device face checks |
| `Kida/AR/BubbleEntityFactory.swift` | Still comment-only; live compatibility name is the `BubbleEntityFactory` typealias in `CharacterEntityFactory.swift`; app/tests/build pass | Confirmed non-executable file, retained pending documentation comparison | Same proof/deletion batch discipline as the face file, including bubble device behavior |
| Historical commented blocks in `KidaModels.swift` | No Phase 1 behavior depends on commented code; active DTO decoding is now characterized | Strong cleanup candidate, but comments may contain invariants | Extract any enduring invariant into concise documentation, then remove historical implementation blocks after the owning DTO/model tests exist |
| `LocalPersonaFactory` | Declaration remains with no production/test call site found | Strong unused-symbol/file candidate | Compare its fallback output with current `FoundationPersonaGenerator`/safe fallback, add coverage for unique behavior if needed, run analyzer/reference checks, then retain one path only |
| `HybridObjectSegmenter` | Declaration remains unconstructed by the production composition; tests characterize SAM result/failure but not the hybrid fallback | Dormant known-gap implementation, not dead code yet | Resolve product Gap A first. Wire it with a failing fallback test or delete it if fallback is rejected; do not leave it indefinitely dormant |
| `mug.imageset`, `mug1.imageset`, `mug2.imageset` | Domain/test text uses “mug,” but no asset-loading reference was found; all three remain in the asset catalog | Likely unused resources | Verify compiled asset-catalog contents, previews, product intent, and device UI before one asset-only deletion batch |
| Tracked `kida.xcodeproj/**/xcuserdata` | Still tracked; generated/shared target discovery does not rely on it | Confirmed repository-hygiene candidate (GAP-0-05) | Compare `xcodebuild -list` and build before/after a separately reviewed removal; preserve shared scheme behavior |
| Ignored `Kida 2.xcodeproj` | Not part of Git or Phase 1 changes; contains only local user state per Phase 0 | Local disposable residue, outside production tree | Delete only through an explicit local-cleanup instruction; it cannot affect the portable app snapshot |
| `UIRequiresFullScreen` | Still referenced in `Supporting/Info.plist`; Xcode repeats the iOS 26 deprecation warning | Live deprecated configuration, not dead code | Decide iPad/orientation behavior, add UI/device coverage, then migrate/remove as a product configuration change |

## New Phase 1 production seams

| Item | Production use | Test use | Classification |
|---|---|---|---|
| `HTTPTransport` and `URLSession` conformance | Injected by Mac understand/retrieve and Gemini providers | `FakeHTTPTransport` proves request/response behavior without network | Intentional platform port; used |
| `ScannedItemStoring` | Consumed by `CollectionViewModel`; implemented by `ScannedItemRepository` | `FakeScannedItemStore` verifies substitutability | Intentional persistence port; used |
| `StickerProviding` | Consumed by `ScanViewModel`; implemented by `StickerService` | Fake invoked in seam/orchestration tests | Intentional service port; used |
| `ObjectVoicing` | Consumed by `ScanViewModel`; implemented by `ObjectVoice` | Fake invoked without audio | Intentional audio port; used |
| `ScanClock` / `SystemScanClock` | All `ScanViewModel` delays use the injected clock | Immediate clock removes real-time sleeps | Intentional nondeterminism port; used |
| `ScanPhraseChoosing` / `RandomScanPhraseChooser` | `ScanViewModel` routes random phrase selection through it | Deterministic chooser verifies selection | Intentional randomness port; used |
| `shouldPrepareDependencies` | Default production initialization remains true; UI smoke sets false through a scoped launch argument | Unit and UI tests prevent eager model/asset preparation | Intentional test/composition seam; used; revisit when a dedicated composition root replaces ViewModel construction |
| Scan generation token / `cancelActiveScan()` | Invalidates stale asynchronous scan results and is called by removal | Required stale-result test | Live behavior/safety state; used |

## New Phase 1 test and fixture inventory

- All doubles in `KidaTests/TestDoubles.swift` have at least one call site in provider or scan tests. `ControllableSegmenter` is specifically required for stale-result ordering.
- All Swift test files are discovered by `KidaTests`; the smoke import test remains a low-cost target/module wiring sentinel even though richer tests now exist.
- `KidaLaunchNavigationTests` is discovered by `KidaUITests`; its launch argument has a matching production check and documentation entry.
- All eleven `Contracts/Fixtures/*.json` files are loaded by the Python fixture suite, Swift fixture suite, or both. Request-only/error fixtures intentionally validate server-side contract shapes even when they contain no Swift `objectIntelligence` payload.
- `pytest` is required by the server suite. `pytest-cov` is intentionally retained because the optional coverage command in `TESTING.md` invokes it; it is not a runtime dependency.
- The removed `Server/test_safety_policy.py` is not an accidental deletion: all 26 assertions were ported before removal and the structured replacement is collected by the 27-test server suite.

## Result and carry-forward rule

- Confirmed Phase 1 unused additions: none.
- Production/test items deleted in Phase 1: only the obsolete script-style Python test after assertion parity; no product code, class, property, asset, configuration, endpoint, script, or dependency was deleted.
- Confirmed pre-existing cleanup candidates remain: comment-only face/bubble files, historical comments, `LocalPersonaFactory`, likely unused mug assets, tracked user state, and deprecated full-screen configuration.
- Ambiguous/dormant item: `HybridObjectSegmenter` must be resolved as a known-gap decision, not silently removed as dead code.
- Every later phase must add its new seams/helpers to this audit or its successor and remove test-only helpers when their owning tests are removed. The final phase must reach zero confirmed dead code and maintain a documented allowlist for legitimate dynamic resources.
