# Phase 7 dead-code and unused-artifact audit

Date opened: 2026-09-08  
Baseline: `current-main` at Phase 6 checkpoint `9c0cde96b9ab21e1c6b29eefdef621593e3204f7`

This is the authoritative Phase 7 candidate ledger. Search absence or analyzer output alone never authorizes deletion. Every Remove decision requires at least two practical evidence forms plus applicable focused/full gates. Dynamic, persisted, public, optional, and documented surfaces default to Retain/Deferred until proven otherwise.

## Decision vocabulary

- **Remove:** confirmed unused; deletion batch and post-removal evidence recorded.
- **Retain:** live or intentionally supported; evidence and revalidation trigger recorded.
- **Deprecate/migrate:** public/dynamic surface needs an explicit compatibility path before later removal.
- **Deferred:** product, schema, device, or external decision belongs to another approved task/phase.
- **False positive:** analyzer limitation with concrete contrary evidence.
- **Unresolved:** evidence conflict; blocks phase closeout.

## Candidate register

| ID | Candidate | Kind | Detection source | Production references | Dynamic/contract use | Characterization test | Decision | Evidence/owner |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P7-HIST-001 | former comment-only face/bubble factory files | Swift files | Phase 0/1 carried candidate | none after canonical factory split | unique comments/visual behavior compared in Phase 5 | complete AR factory tests, builds, and user physical checks | Removed before Phase 7 baseline | Phase 5 checkpoint `dbf5da0`; no further action |
| P7-SW-001 | `LocalPersonaFactory` | Swift type/file | Phase 0/1 plus Periphery/manual | declaration and self-references only | no composition, dynamic, persisted, or public use | persona/fallback suites and complete scheme | Remove | Removed P7-T03 |
| P7-SW-002 | historical commented implementations in `KidaModels.swift` | Swift comments | Phase 0/1 plus pattern/manual audit | none executable; duplicate current domain models plus stale SAM sample | stale sample referenced removed fields and incorrectly claimed target exclusion | model/math/image/scan tests | Remove | Removed P7-T09; active file reduced from 418 to 63 lines |
| P7-SW-003 | `HybridObjectSegmenter` | Swift type | no production composition in Phase 1 | implementation exists | Gap A dormant fallback | segmentation fallback tests/product decision pending | Deferred | Gap A; revalidate when fallback composition is implemented or retired |
| P7-SW-004 | `CharacterSceneControlling.preloadBaseFace()` requirement | Swift protocol method | Periphery | concrete factory is called by `AppDependencies`; protocol requirement had no caller | test-double conformance only | character visual tests and complete scheme | Remove | Requirement/fake stub removed P7-T03; live concrete method retained |
| P7-SW-005 | `ChatMessage.emotion` and `grounded` | Swift stored properties | Periphery assign-only | history renderer reads role/text/used facts only | internal non-Codable history shape | conversation focused/full suites | Remove | Removed P7-T03 |
| P7-SW-006 | `MouthShape`; `VoiceProfile.thoughtful`/`.excited` | Swift enum/cases | Periphery/manual | no live references after dormant factory removal | no persistence or decoded API use | persona/voice focused/full suites | Remove | Removed P7-T03 |
| P7-SW-007 | `ObjectRiskPolicy.isHighRisk`; `PersonalityMapper.explicitMapFromLabel`, `.isHighRisk`, `._selfCheck` | Swift wrappers/debug helper | Periphery/manual | no callers outside declarations | none found | personality/safety focused/full suites | Remove | Removed P7-T03 |
| P7-SW-008 | unused `ObjectVoice` overloads | Swift methods | Periphery | protocol persona preparation plus `play` are sole live paths | no public module boundary | voice focused/full suites | Remove | Removed P7-T03 |
| P7-SW-009 | `SpeechRecognitionService.locale` and `isListening` | Swift properties | Periphery | initializer input still constructs recognizer; stored members unread | speech runtime lifecycle preserved | complete build/scheme | Remove | Removed P7-T03 |
| P7-SW-010 | unused parameters in recovered-mouth/not-sure helpers | Swift parameters | Periphery | arguments were never read | none found | conversation focused/full suites | Remove | Removed P7-T03 |
| P7-SW-011 | `DetectedObject.boundingBox`/`.segmentation`; `ObjectSegmentation.areaFraction`/`.selectedInstanceIndex`/`.instanceCount` | Swift stored properties | Periphery assign-only | exact search found construction but no reads | internal, non-Codable, non-persisted result shapes | image-boundary, segmentation, orchestration, complete suites | Remove | Removed P7-T03; live bounding box/centroid/preview on `ObjectSegmentation` retained |
| P7-SW-012 | sticker `targetBox`/`focusPoint` parameters | Swift protocol/implementation/test parameters | Periphery | current server path does not read them | reserved Gap C on-device fallback seam | sticker tests | Deferred | Gap C; revalidate when fallback is implemented or contract is retired |
| P7-SW-013 | `ScanSessionCoordinator.SessionID.rawValue` | Swift stored property | Periphery assign-only | synthesized `Equatable`/`Hashable` consume stored identity | value-semantic session identity | session tests | False positive | Retain; revalidate if identity representation changes |
| P7-SW-014 | unused `CollectionViewModel` mutation/search methods | Swift methods | Periphery | no production callers | persistence protocol reviewed separately in P7-T06; Gap D must add UI/API test-first | collection focused/full suites | Remove | Removed P7-T03 |
| P7-SW-015 | `VisionObjectSegmenter` | Swift type | Periphery | not composed in production | Gap A fallback implementation | segmentation tests/product decision pending | Deferred | Gap A; retain with `HybridObjectSegmenter` |
| P7-XC-001 | four tracked `xcuserdata` files | Xcode user metadata | case-insensitive-path audit corrected P7-T01 assumption | none; per-user UI, breakpoint, and scheme-management state | ignored by repository policy and non-portable | project list, complete scheme, Debug/Release builds | Remove | Removed P7-T04; recoverable copies in `/private/tmp/KidaPhase7RemovedXcodeState` |
| P7-RES-001 | `mug.imageset`, `mug1.imageset`, `mug2.imageset` | asset resources | Phase 0/1 and fresh named-load/manual audit | no Swift, preview, test, documentation, or dynamic asset lookup | only packed into `Assets.car`; no product intent found | before/after asset catalog and unsigned build | Remove | Removed P7-T05; recoverable copies in `/private/tmp/KidaPhase7RemovedAssets` |
| P7-RES-002 | SAM Core ML packages | model resources | large bundled resources | all three exact names loaded by `SAM2ObjectSegmenter` | device-only segmentation contract | segmentation tests, build, prior physical evidence | Retain | Revalidate on model-name/composition change |
| P7-RES-003 | USDZ face/accessory assets | AR resources | runtime string-name inventory | all eight exact names map through character factory | device-only visual contract | factory tests, build, prior physical evidence | Retain | Revalidate on asset mapping change |
| P7-CFG-001 | `UIRequiresFullScreen` | plist setting | iOS 26 deprecation warning | live plist key | Gap F orientation/iPad behavior | product/UI/device decision required | Deferred | Gap F/P7-T06; not ordinary dead code |
| P7-PY-001 | twelve top-level Python compatibility modules | modules/exports | Phase 6 static unused candidates | tests/docs/launchers import them | public import, CLI, monkeypatch compatibility | explicit identity/CLI/full-suite tests | Retain | Removal requires approved migration; revalidate after documented import/launcher migration |
| P7-PY-002 | five `app.py` compatibility re-export imports | Python imports | naive AST unused scan | exposed through legacy whole-module alias | public monkeypatch/import compatibility | identity/composition/loopback tests | False positive | Retain; revalidate with compatibility entry-point migration |
| P7-PY-003 | unused `json` and `SimpleNamespace` imports in `test_vlm_adapters.py` | Python test imports | Ruff F401 plus exact search | no references | none | Ruff and full 192-test suite | Remove | Removed P7-T07 |
| P7-PY-004 | `daemon_threads`, `do_GET`, `do_POST`, `log_message` | Python attributes/methods | Vulture at 60% | invoked/inspected by `ThreadingMixIn` and `BaseHTTPRequestHandler` runtime | framework hooks | API handler/loopback tests | False positive | Retain; revalidate if HTTP server framework changes |
| P7-DEP-001 | five server requirements profiles | dependencies | Phase 0 plus fresh profile graph | mapped to dev, MLX, SmolVLM, sticker CPU, and sticker GPU tiers | optional platform/model behavior and transitive model requirements | dev clean install/full tests; manifest graph/import/documentation evidence | Retain | Revalidate when an optional backend/profile is retired or integration-tested in a clean host |
| P7-SCR-001 | four server launch/download scripts | scripts | Phase 0 plus fresh reference audit | README and scripts reference all | supported Qwen/MLX, FastVLM, SmolVLM, and model-download paths | syntax, CLI, command-construction/full server tests | Retain | Revalidate when a documented model family is retired |
| P7-WARN-001 | SAM/Vision/logger concurrency warnings | compiler findings | repeated Debug/Release warnings | live runtime code | Swift 6 migration risk, not dead code | focused behavior and complete builds pass | Deferred | Phase 8 or dedicated Swift 6 migration task; Gap F owns the plist warning |
| P7-TEST-001 | tests, doubles, and shared fixtures | test artifacts | repository inventory/reference map | all test files discover tests or provide referenced shared support; every contract fixture has a consumer | shared contracts and regression oddities | 145 iOS test baseline; 192 Python tests collected | Retain | Revalidate when owning behavior/contract is removed |
| P7-TEST-002 | `LegacyScanSnapshot` fields | test-only stored properties | Periphery assign-only | synthesized whole-value equality is used by characterization tests | test value semantics | scan state characterization suite | False positive | Retain; revalidate if snapshot comparison is replaced |
| P7-GEN-001 | root `.coverage`, `.pytest_cache`, and `.DS_Store` | generated/local artifacts | filesystem audit | none | local tool/OS output | repository status and ignore checks | Remove | Moved to `/private/tmp/KidaPhase7RemovedGenerated`; coverage/cache ignores added |
| P7-PERSIST-001 | unused collection repository operations (`fetch(matching:)`, `update`, bulk `delete`) and image `replace` | Swift persistence API | Periphery/manual | no production caller; exercised only by direct adapter tests | internal protocol behavior; stored `ScannedItem` schema unchanged; search is Gap D | live round-trip/add/load/delete tests | Remove | Removed P7-T06; Gap D must reintroduce search test-first when UI owns it |
| P7-CFG-002 | seven legacy ElevenLabs voice/model plist keys | iOS configuration | tracked-key/parser parity | no runtime parser or tracked template value; service owns pinned model/voice tables | no external/public configuration promise found | voice-service/config focused tests and plist lint | Remove | Removed P7-T06; `ElevenLabsAPIKey` retained |

## Dynamic-use allowlist

| Surface | Why static tools may miss it | Current evidence | Owner/revalidation trigger |
| --- | --- | --- | --- |
| SwiftData `ScannedItem` fields | persisted schema accessed through framework | persistence round-trip tests and live collection | P7-T06; revalidate before schema migration |
| Codable request/response fields | decoded by names rather than direct reads | shared Swift/Python fixtures | P7-T06; revalidate on contract version change |
| SwiftUI app/previews and Objective-C delegates | framework/runtime entry points | Xcode target discovery and complete scheme | P7-T02/P7-T03; smallest analyzer exclusions only |
| Asset, USDZ, and Core ML names | bundle/string lookup | factory/model source maps and physical evidence | P7-T05; revalidate on resource deletion |
| Python compatibility modules/exports | external imports, monkeypatching, executable scripts | identity tests, launchers, README commands | P7-T07; explicit migration required |
| Optional Python imports | loaded only when feature tier runs | lazy-import tests and requirements profiles | P7-T07/P7-T08; revalidate per optional profile |

## Gate status

- P7-T01 baseline: Passed. 192 server tests; 87% branch coverage; complete iOS scheme; unsigned Debug and Release builds; syntax/import/launcher/project/repository gates green.
- Analyzer versions: Periphery 3.8.0, Ruff 0.13.3, Vulture 2.14, Coverage.py 7.10.7. Periphery upstream is archived and Homebrew deprecated its formula on 2026-08-12; use it as one signal only.
- Analyzer reports: Complete. Periphery reported 56 rows (38 production, 18 test); Ruff reported two test-only F401 imports; Vulture reported zero rows at 80% and five framework-hook false positives at 60%. Manual reference checks routed all findings above.
- Final analyzer reports: Ruff zero; Vulture zero at 80% and five documented framework hooks at 60%; Periphery reduced from 56 to 18 rows. Its seven production rows are the synthesized session identity, two Gap A segmenters, and four Gap C parameter rows. Its eleven test rows are synthesized snapshot equality and Gap C conformance parameters.
- Confirmed removals: all Remove rows above completed and passed their owner gates.
- Unresolved blockers: None.
