# Phase 5 Summary — Refactor AR and presentation structure

- Date: 2026-09-01
- Status: Complete; human checkpoint and physical-device checklist verified.
- Completed tasks: P5-T01 through P5-T10 technical gates, strictly sequential.
- Starting checkpoint: `56ca018f2917aff3536292ef73da911b453a94c3` (`refactor: extract scan workflow coordinators`).
- Human-created Phase 5 checkpoint: `dbf5da0cdc82de67925217e6747813ccfb5ffef0` (`refactor: simplify AR and presentation structure`), verified.

## Delivered architecture

- `CharacterSceneController` remains the only RealityKit lifecycle owner and now delegates focused construction to `CharacterContainerFactory`, `CharacterFaceFactory`, and `CharacterBubbleFactory`.
- `CharacterContainerFactory` owns only the stable `kida.character`, `face`, and `bubble` hierarchy plus its single billboard component.
- `CharacterFaceFactory` owns base-face cache/preload, expressions, blinking, accessory assets, transforms, and wear animation behind `CharacterFaceBuilding`.
- `CharacterBubbleFactory` owns bubble mesh, material, text layout, wrapping, opacity, and visual animation behind `CharacterBubbleBuilding`; scene timing remains in the controller.
- `ScanView` fell from 711 to 216 lines and composes focused camera, status, message, confirmation, toolbar, and sent-message components under `Kida/Features/Scan/Components`.
- Local presentation state remains in `ScanView`; scan, understanding, reply, and save workflow state remains in `ScanViewModel` and application collaborators.
- `CollectionScene` is the SwiftData composition edge. Repository-free `CollectionView` composes focused feature components under `Kida/Features/Collection`.
- Stable accessibility identifiers cover onboarding, collection root, scan status, typed input, toolbar actions, and confirmation choices.
- A Debug-only typed launch seam makes the placed-character UI journey deterministic without changing production composition.

## TDD and validation

Every behavior-bearing task followed Red, Green, Refactor:

1. Characterization tests protected entity hierarchy, names, assets, transforms, expressions, accessories, bubble geometry/material/layout, generations, replacement, and cleanup.
2. Missing canonical face, bubble, and container APIs produced the expected compile-time Red before extraction.
3. Missing scan presentation state produced Red before the ordered component slices.
4. XCUITest journeys failed on absent identifiers and nondeterministic placement before the accessibility and Debug-only seam work.
5. Collection presentation tests failed on the absent injected rendering boundary before `CollectionScene` and repository-free `CollectionView`.

Final evidence:

- Server: 75/75 pytest cases passed in 5.16 seconds.
- iOS: the complete `Kida` scheme passed with parallel testing disabled, including all Swift tests and two critical XCUITest journeys.
- Build: isolated unsigned generic-iOS Debug build passed.
- Device: current source was test-signed with an untracked bundle override, installed, and launched on Aji's iPhone 17 running iOS 26.6.1.
- Physical: the user confirmed normal and blank-surface scans, `object` fallback, placement, face parts, neutral/thinking/final transitions, expressions, accessories, bubbles, text/voice chat, remove/reset, save, raw/sticker collection display, delete, and provider-unavailable behavior.
- Repository: `git diff --check` passes; index is empty; exactly one worktree exists; no PBX-only change or patch artifact remains.
- Diagnostics: carried SAM/Vision/logger Swift-concurrency warnings, `UIRequiresFullScreen` deprecation, and non-failing LLDB debugger-store messages remain visible and unsuppressed.

## Plan versus reality

- The planned canonical AR split was sufficient; no coordinator framework, service locator, or generalized factory layer was needed.
- The container received its own focused name instead of leaving a misleading reduced `CharacterEntityFactory`.
- Comment-only alternate factories and compatibility aliases proved fully superseded and were removed.
- P5-T05 initially emptied three superseded files instead of deleting them. The final audit caught the mismatch; the files are now actually deleted.
- `ScanView` decomposition needed six sequential slices to keep compile and behavior evidence local.
- Collection persistence adaptation moved to `CollectionScene`; collection rendering no longer constructs repositories. The existing `ScanView` model-context adaptation remains a UI composition boundary for the already extracted save use case.
- Search/filter buttons remain intentional inactive placeholders because enabling them would be a product behavior change outside this refactoring phase.
- Physical device work required three states—offline, installed-but-locked, then launched. Each blocker was documented without claiming unobserved behavior.

## Unused-code audit

Two independent evidence forms were applied:

1. Reference/ownership searches confirm every Phase 5 production type is referenced by composition, another focused component, or tests. Old factory names, aliases, helpers, and superseded view locations have no live references.
2. The filesystem-synchronized target compiled in the complete scheme and generic-device build; focused tests and physical checks exercised the canonical AR and presentation paths.

Removed:

- Comment-only `FaceEntityFactory.swift` and `BubbleEntityFactory.swift`.
- Superseded `CharacterEntityFactory.swift`.
- Uncalled `makeEyePair`, `currentFace`, and `currentBubble` helpers.
- Compatibility typealiases and task-created patch artifacts.

No confirmed-unused Phase 5 code, class, file, property, attribute, import-owned file, or generated artifact remains. Repository-wide historical cleanup remains Phase 7 and must still use the same two-source proof.

## Gap review

| Finding | Phase 5 disposition |
| --- | --- |
| Duplicate/catch-all AR factories | Closed with one controller and three focused factories |
| Monolithic 711-line `ScanView` | Closed for presentation scope; now 216 lines |
| Collection repository construction in rendering | Closed through `CollectionScene` |
| Critical controls coupled to visible text in UI tests | Closed for the two main permission-independent journeys |
| Physical AR/presentation regression risk | Closed for current source by user-confirmed device checks |
| Search/filter placeholders | Open; lower-priority product gap |
| Onboarding persistence | Open; lower-priority product gap |
| Production SAM lacks Vision fallback | Open; behavior/documentation decision required |
| Remote-only sticker and silent TTS fallback | Open product gaps |
| Swift 6 concurrency warnings | Open; Phase 6/7 owner must be assigned |
| Hosted CI | Open for Phase 8 |
| Heuristic “a object” grammar | Open at lower priority |
| Large focused face factory (621 lines) | Monitor; cohesive now, split only if future changes reveal a stable seam |

## Quality score after Phase 5

Scores use the initiative rubric and assess the whole client/server product.

| Aspect | After Phase 4 | After Phase 5 | Evidence and remaining work |
| --- | ---: | ---: | --- |
| Product architecture | 8.5 | 8.8 | Canonical AR and presentation composition are explicit; server modularization and product gaps remain |
| Folder organization | 8.5 | 9.0 | Scan and Collection components have feature homes; later repository-wide normalization remains |
| MVVM adherence | 8.0 | 8.7 | Views compose and retain only ephemeral state; ViewModels/use cases own presentation workflow |
| SOLID adherence | 8.5 | 9.0 | Focused injectable AR builders and composition edges replace catch-all construction |
| Readability | 8.0 | 8.8 | Main scan view is 216 lines and collection/AR ownership is named; a few focused large files remain |
| Prototype practicality | 8.5 | 8.8 | Production defaults remain simple and full physical behavior passed; CI and fallbacks remain open |

All requested dimensions remain at least 8/10. The scores are evidence-based, not a claim that later phases or known product gaps are complete.

## Phase 6 recommendation

1. Verify the human Phase 5 checkpoint, empty index, one worktree, and no parallel task before activating Phase 6.
2. Re-read this summary, Phase 5 evidence, Phase 4 findings, master plan, and reconciled architecture guide.
3. Create the detailed Phase 6 task checklist before production edits.
4. Characterize every Python route, DTO, provider order, configuration rule, optional dependency, cache behavior, and error mapping before moving code.
5. Modularize the server one responsibility at a time with focused Red/Green/Refactor gates and the complete 75-test regression after each slice.
6. Keep known product gaps below server refactoring unless one blocks characterized behavior.
7. Continue the two-source unused-code rule and record a phase summary/gap review before recommending the next human checkpoint.

## Recovery and checkpoint

No external route, payload, provider order, environment variable, persistence schema, filename behavior, asset mapping, AR transform, animation timing, scan/chat/save behavior, or visible product wording was intentionally changed. The Phase 5 work can be reviewed or reverted as one human checkpoint.

Recommended human commit:

`refactor: simplify AR and presentation structure`

Include the Phase 5 client source moves/additions/deletions, tests, refactoring records, and `APP_ARCHITECTURE.md` reconciliation. Codex did not stage or commit anything.
