# Phase 8 ownership and unused-artifact audit

## Result

The post-migration tree has one physical owner for every active client capability and mirrors those capabilities in tests. No confirmed-unused file, class, property, resource, configuration key, endpoint, script, or dependency was introduced or left unclassified by Phase 8.

This conclusion carries forward Phase 7's two-source dead-code audit and applies fresh Phase 8 evidence:

- all production changes before documentation/tooling are mechanical path moves;
- the filesystem-synchronized Xcode target compiled every moved Swift file and resource;
- the complete scheme still discovers 145 Swift tests and two UI tests;
- the built product contains the asset catalog, eight USDZ assets, and three compiled SAM models under unchanged runtime names;
- every new Python function is directly covered by the seven repository-tool tests, and both tools are called by CI;
- the one new dependency, Ruff, is executed by local documentation and CI;
- ignored local configuration is excluded from secret discovery by a tested Git candidate boundary;
- `git ls-files -ci --exclude-standard` is empty, so no ignored generated/local file remains tracked;
- no empty legacy source folder remains.

Phase 7's narrow analyzer allowlist remains authoritative for dynamic asset lookup, protocol/conformance entry points, SwiftData, and Xcode-discovered lifecycle symbols. Phase 8 added no production declaration requiring a new analyzer exception. `HybridObjectSegmenter` is tested but not selected by production composition; it is intentional Gap A implementation, not an unclassified orphan.

## Physical ownership

| Path | Responsibility |
|---|---|
| `Kida/App` | lifecycle, root navigation, and concrete dependency composition |
| `Kida/Domain/Models` | platform-independent app data and segmentation contracts |
| `Kida/Domain/Policy` | deterministic risk, safety, persona, and label rules |
| `Kida/Domain/Ports` | narrow application-facing capabilities |
| `Kida/Features/Scan` | scan presentation plus scan/conversation/save orchestration |
| `Kida/Features/Collection` | collection presentation and composition edge |
| `Kida/Infrastructure/*` | AR, audio, conversation-model, image, intelligence, networking, persistence, segmentation, sticker, and diagnostic adapters |
| `Kida/Resources/*` | asset catalog, AR USDZ models, and Core ML packages |
| `KidaTests/*` | production-mirrored App, Domain, Feature, Infrastructure, Contract, and TestSupport suites |
| `Server/kida_server/*` | API transport, application services, domain policy, adapters, configuration, composition, and diagnostics |
| `Tools` | CI-used repository safety and simulator-selection utilities |

## File responsibility and hotspots

Most files are comfortably scoped: 75 of 83 Swift production files (90.4%) are at or below the plan's 300-line soft limit; all 30 package-owned Python files are below it. Large does not automatically mean multi-responsibility, but these eight Swift files need explicit monitoring:

| File | Lines | Assessment |
|---|---:|---|
| `CharacterFaceFactory.swift` | 620 | One cohesive AR face/accessory construction and animation concern. Large because geometry and RealityKit animation are colocated; split only when a tested independent change axis appears. |
| `AppleGroundedChatService.swift` | 573 | One provider adapter, but structured generation, output recovery, and mapping create the clearest remaining split candidate. Not a cross-app god object. |
| `ScanViewModel.swift` | 491 | Presentation state/intent adapter plus UI effect mapping. Long, but scan, conversation, persona, save, timing, and scene work are delegated to focused collaborators. |
| `SAM2ObjectSegmenter.swift` | 473 | One segmentation adapter family containing hybrid selection, SAM runtime, and small Core ML helpers. Gap A wiring may justify separating hybrid composition later. |
| `VisionObjectSegmenter.swift` | 454 | One alternate segmentation implementation plus mask statistics. Also owns recorded Swift 6 isolation debt. |
| `ConversationSafetyPolicy.swift` | 427 | Cohesive deterministic child-safety policy; many variants are intentionally centralized to prevent transport bypass. |
| `PersonaPolicy.swift` | 311 | Cohesive persona mapping policy, barely above the soft limit. |
| `CharacterBubbleFactory.swift` | 304 | Cohesive RealityKit bubble construction/layout/animation, barely above the soft limit. |

No file currently performs the entire application. `AppDependencies` constructs the graph; `ScanViewModel` maps presentation intent; coordinators own workflows; domain policies own deterministic decisions; infrastructure adapters own platform/provider work. This is MVVM with application coordinators and ports/adapters, not textbook folder-only MVVM.

## Naming and simplicity

- Capability names replace generic `Model`, `Service`, `View`, and `ViewModel` buckets.
- There is no `Utils`, `Helpers`, or catch-all `Services` production file.
- GoF patterns are used only where useful: Strategy through provider/port implementations, Adapter around Apple/cloud/server APIs, Factory for RealityKit construction, Repository for persistence, and Facade/Coordinator for workflows.
- KISS remains protected: one app target, one generated scheme, standard Apple frameworks, direct HTTP adapters, a dependency-light Python base server, and no module/package per tiny Swift type.

## Remaining classified work, not unused ambiguity

- Product Gaps A–J remain lower-priority behavior work or explicit product decisions.
- Swift 6 actor/sendability warnings and deprecated `UIRequiresFullScreen` remain migration debt.
- The direct client-secret and development-grade server boundaries remain production-hardening debt.
- The eight Swift soft-limit exceptions above are monitored readability debt, not evidence of an application-wide god file.
