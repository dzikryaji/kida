# Kida Refactoring and Quality Improvement Plan

> Status: planning document only. This document does not authorize or include production-code refactoring. It defines how humans and AI agents should raise the iOS client and Python server to at least 8/10 in product architecture, folder organization, MVVM adherence, SOLID adherence, readability, and prototype practicality while preserving behavior through test-driven development.

## 1. Objective

Refactor Kida into a codebase that is:

- easy for a new contributor to navigate;
- safe to change without a physical device, live model, paid API, or Mac server for most tests;
- explicit about dependencies and runtime fallbacks;
- divided by responsibility rather than by file size alone;
- faithful to MVVM at the presentation boundary;
- aligned with SOLID without introducing unnecessary abstraction;
- simple enough to remain useful as a prototype;
- contract-compatible across the Swift client and Python server;
- protected against regressions in child safety, grounding, persistence and asynchronous scan behavior.

The expected result is not “perfect clean architecture.” The result should be a practical, testable architecture where each layer has a clear reason to change and contributors can add behavior without extending a god object.

## 2. Current baseline

The audit in `APP_ARCHITECTURE.md` rated the current system approximately:

- Accepted human-created baseline commit: `ba775da78666f2a188afe15837d7bd2d67b43cb9` (`docs: add architecture and sequential TDD refactoring plan`).
- Baseline scope: the two architecture/planning documents only; production source matches parent `ecd14bc1d1ba487acd361cbd82a2952e648b10d9`.
- Provenance caution: the initial audit observed local app changes that were restored before this baseline. Phase 0 inventory and Phase 1 characterization must reverify affected structural/behavior claims rather than treating the earlier working tree as committed behavior.

| Aspect | Current | Target |
|---|---:|---:|
| Product architecture | 7/10 | 8.5/10 |
| Folder organization | 7/10 | 8.5/10 |
| MVVM adherence | 5/10 | 8/10 or better |
| SOLID adherence | 5/10 | 8/10 or better |
| Readability | 6/10 | 8.5/10 |
| Prototype practicality | 8/10 | Maintain at least 8/10 |

Primary structural problems:

- `ScanViewModel` coordinates scanning, segmentation, AR entities, object understanding, persona creation, conversation, audio, sticker generation, saving and cancellation.
- `FoundationPersonaGenerator` combines persona policy, safety policy, grounding, tool use, Apple Foundation Models, output validation and error recovery.
- `ObjectIntelligenceServices` combines contracts, configurations, DTOs, provider cascade, Mac networking, Gemini networking and a local fact store.
- `CharacterEntityFactory` combines asset loading, entity composition, expressions, blinking, accessory animation and bubble rendering.
- `ScanView` contains the main screen plus numerous substantial UI components.
- `kida_vlm_server.py` combines HTTP routing, authentication, configuration, risk policy, VLM execution, card sanitation, local retrieval, Tavily retrieval and sticker dispatch.
- Active and older/alternate face and bubble implementations coexist.
- The iOS project has no unit or UI test target. The server has one script-style safety test rather than a structured test suite.

## 3. What “8/10 or better” means

The scores are qualitative, so this plan defines observable exit criteria.

### 3.1 Product architecture: at least 8/10

Required:

- The scan, conversation, saving and collection flows have named application-level use cases or coordinators.
- Platform details are behind explicit ports: AR, segmentation, visual understanding, language model, speech, voice, sticker and persistence.
- Cross-layer dependency direction is documented and enforced by imports and code review.
- Runtime fallback order is represented in code and covered by tests.
- Client/server JSON contracts have shared fixtures and contract tests.
- Safety policy is separated from generative-model transport and cannot be bypassed by changing a prompt.
- The composition root is the primary place where concrete implementations are constructed.

### 3.2 Folder organization: at least 8/10

Required:

- A contributor can locate scan, collection, domain policy and infrastructure code from folder names alone.
- Test folders mirror production capabilities.
- Files that implement one provider or adapter do not share a catch-all service file.
- Legacy/experimental code is removed or explicitly isolated and excluded from production ambiguity.
- No duplicate project differing only by filename case is treated as canonical.
- Folder movement is performed after tests exist, in small independently buildable commits.

### 3.3 MVVM adherence: at least 8/10

Required:

- SwiftUI views render state and emit user intents; they do not perform domain, persistence or network work.
- ViewModels expose presentation state and call application use cases.
- ViewModels do not construct networking, persistence, AR or AI concrete services.
- ViewModels do not own raw `AnchorEntity` or other RealityKit entity graphs as presentation state.
- Long-running workflows and cancellation belong to coordinators/controllers rather than view layout code.
- UI tests verify high-value navigation and state changes; unit tests cover ViewModels with fakes.

### 3.4 SOLID adherence: at least 8/10

Required:

- No central type has unrelated reasons to change across UI, networking, persistence, AR and AI.
- Provider additions normally require a new implementation and composition-root registration, not edits across the application.
- Protocol contracts state semantic expectations, not only method signatures.
- Interfaces remain capability-specific and small.
- High-level application code depends on protocols/domain contracts rather than `URLSession`, `ARView`, `ModelContext` or concrete model sessions.
- Unit tests demonstrate substitutability of primary/fallback implementations where practical.

### 3.5 Readability: at least 8/10

Required:

- The primary scan path can be understood by reading one coordinator plus its small dependencies.
- Public types have short responsibility comments when their role is not obvious.
- Names distinguish domain concepts, application use cases and platform adapters.
- Most production files remain below a soft limit of 300 lines. Exceptions require a comment in the pull request explaining why splitting would reduce clarity.
- Most functions remain below a soft limit of 40 lines and one abstraction level.
- Commented-out historical implementations are deleted and recoverable through Git.
- Documentation is updated in the same change as contract or architecture changes.

### 3.6 Prototype practicality: maintain at least 8/10

Required:

- The app still builds and can be run without a production backend.
- Local facts and safe generic behavior remain available when external providers are absent.
- Developers can use fakes and fixtures instead of downloading all models for most tests.
- Architecture does not require separate modules/packages for every small type.
- Abstractions are introduced at actual variation, platform or testing boundaries.
- Each migration step keeps the app buildable and behaviorally equivalent unless it is a separately approved gap-closing step.
- Production contains no confirmed-unused symbols, properties, files, assets, configuration keys, endpoints, scripts or dependencies. Dynamically referenced exceptions are documented and verified instead of being silently ignored.

## 4. Non-negotiable working rules

These rules apply to humans and AI agents executing this plan.

### 4.1 Repository and scope rules

1. Before refactoring, review the existing working tree and prepare it for an intentional human-created baseline commit. Do not silently mix unknown local edits with architecture work.
2. Work from the canonical Git path `kida.xcodeproj`. A case-insensitive macOS checkout may display it as `Kida.xcodeproj`; do not create or modify a second case-variant project.
3. One pull request or commit series should have one primary purpose: tests, mechanical move, behavior-preserving extraction, or gap closure.
4. Do not combine refactoring with a behavior change. If a behavior change is unavoidable, isolate and document it with a failing test first.
5. Preserve public client/server JSON contracts until cross-stack contract tests explicitly approve a versioned change.
6. Do not delete legacy code until production references are proven absent and equivalent behavior is covered.
7. Never put real API keys, tokens, private images or child data in tests or fixtures.

### 4.2 TDD rules

1. Every behavior-preserving extraction starts with characterization tests that pass against current behavior.
2. Every new behavior or known-gap fix starts with a failing test demonstrating the missing behavior.
3. Follow Red → Green → Refactor:
   - Red: add the smallest failing test for one behavior.
   - Green: make the smallest change that passes.
   - Refactor: improve structure while all tests remain green.
4. Run the narrowest affected test suite during development and the complete suite before merging.
5. A test must have one behavioral reason to fail. Avoid tests that reproduce internal implementation line by line.
6. Unit tests must not call live Gemini, ElevenLabs, Tavily, MLX models, microphones, cameras or the public internet.
7. Unit tests must not depend on real time, random values or arbitrary sleeps. Inject a clock, scheduler and deterministic phrase/name chooser where needed.
8. Network tests use stub transports or a loopback test server. Device-only tests are labeled and kept out of ordinary CI.
9. Test names use a readable Given/When/Then shape, for example `givenSAMFailure_whenScanning_thenUsesCenterFallback`.
10. A refactor is incomplete if tests pass only after weakening or deleting meaningful assertions.

### 4.3 Architecture rules

1. Dependency direction for iOS is Presentation → Application → Domain. Infrastructure implements Domain/Application ports and is assembled by App composition.
2. The Domain layer must not import SwiftUI, UIKit, ARKit, RealityKit, AVFoundation, Speech, SwiftData or Foundation Models.
3. `URLSession`, `ModelContext`, `ARView`, `AnchorEntity`, `AVAudioPlayer`, `SFSpeechRecognizer` and `LanguageModelSession` remain inside infrastructure adapters.
4. Protocols are owned near the code that consumes them, not automatically beside their implementations.
5. Use concrete types by default. Introduce a protocol when there are multiple implementations, a platform boundary, a nondeterministic dependency, or a test seam.
6. The composition root may know all concrete implementations; feature ViewModels may not.
7. Domain policies such as risk resolution and label normalization must be pure and deterministic.
8. Safety enforcement must exist outside generative prompts and be unit-testable without a model.
9. Avoid global mutable state and hidden singletons. Explicit caches must have ownership and reset behavior.
10. Prefer typed state machines over combinations of booleans that can represent impossible states.

### 4.4 Readability rules

1. Prefer one primary public type per file; tightly related private DTOs may stay with their adapter.
2. File names match the primary type or capability.
3. Comments explain why, invariants, coordinate systems or platform constraints; they should not narrate obvious code.
4. Remove commented-out implementations once Git preserves them.
5. Avoid generic buckets such as `Helpers.swift`, `Utils.swift` or another large `Services.swift`.
6. Prefer domain names such as `ScanSessionCoordinator`, `ObjectRiskPolicy` and `CollectionSaving` over technical names such as `Manager`.
7. Errors crossing a boundary use typed errors with actionable cases.
8. Keep fallback order visible in one place and test it explicitly.

### 4.5 Dead-code and unused-resource rules

1. The final production tree has a zero-confirmed-dead-code policy. “Confirmed” means static analysis plus reference/behavior evidence, not a single tool warning.
2. Audit all of the following, not only unused functions:
   - types, protocols, extensions, enum cases and type aliases;
   - functions, methods, initializers and overloads;
   - stored/computed properties, published state, bindings and model attributes;
   - files and Xcode target membership;
   - asset-catalog entries, USDZ files and Core ML packages;
   - Info.plist keys, xcconfig variables and environment variables;
   - Codable fields and client/server request/response fields;
   - Python modules, imports, functions, constants and branches;
   - HTTP endpoints, launcher/download scripts and requirements entries;
   - test doubles, fixtures and helper code used only by deleted tests.
3. Never auto-delete based only on Periphery, compiler warnings, Ruff, Vulture, coverage or text search. Each result is a candidate requiring confirmation.
4. A symbol used only by tests is not automatically production-used. Decide whether it is an intentional test seam or obsolete production API.
5. A symbol with no direct textual reference may still be dynamically used. Check these mechanisms explicitly:
   - `@main`, SwiftUI previews and property wrappers;
   - `@objc` selectors, delegates, notifications and reflection;
   - SwiftData schema fields and migration history;
   - `Codable`/JSON keys and server contract compatibility;
   - `Bundle` lookups for USDZ, Core ML and asset names;
   - Info.plist and xcconfig expansion;
   - Python subprocess entry points, shell launchers and optional imports.
6. Dynamically used or intentionally reserved items must be listed in a small dead-code allowlist with evidence, owner/reason and review condition. “Might be useful later” is not a valid reason; Git preserves removed code.
7. Before deleting a candidate, search production code, tests, Xcode project data, scripts, documentation and contract fixtures. Record the result in the dead-code audit.
8. If a candidate may contain unique behavior, write or locate characterization tests before deletion.
9. Delete in small capability-based batches. After every batch, run the narrow tests, full suites and unsigned build. Asset/AR/model deletions also require a physical-device or bundle-content check.
10. Removing a SwiftData attribute or public JSON field is a schema/contract migration, not ordinary dead-code cleanup. Follow compatibility rules and stop for approval.
11. Do not keep duplicate implementations merely because both compile. Identify the production path, preserve unique tested behavior and remove the unused path.
12. CI must reject newly introduced unused imports/variables and must run the agreed dead-code checks. Broader whole-program analyzer findings are reviewed periodically because dynamic Swift features can produce false positives.

### 4.6 Strict sequential-execution and clarification rules

1. Phases execute strictly in numeric order: Phase 0, then Phase 1, through Phase 8. Phase N+1 must not start until Phase N is marked complete and its exit gate, evidence, summary, gap review and required sign-off are finished.
2. Exactly one phase may be active. It is forbidden to implement, prepare production changes for, or mark tasks active in two phases at the same time.
3. Exactly one task may be active inside the active phase. Tasks execute sequentially in their approved order unless the task list is formally revised and documented.
4. Do not delegate active implementation tasks to parallel agents, threads or workstreams. No human/AI pair may work on two plan tasks concurrently in the same checkout or separate worktrees as part of this initiative.
5. Before starting or resuming any task, inspect the global execution state, phase checklist, task statuses, Git status and latest summary. If another phase/task is active, stop immediately; do not edit production or test files.
6. If accidental parallel execution is detected:
   - stop all affected task work;
   - do not merge, rebase or combine the competing changes automatically;
   - record both workstreams, branches/worktrees, files and commits in evidence;
   - mark the active phase blocked;
   - ask the user which workstream is authoritative and how to reconcile it;
   - resume only after the decision is documented in `DECISIONS.md` and execution state is repaired.
7. Read-only inspection may support the single active task, but it must not become a second independently scoped task. Test runners may use their own internal concurrency; this does not authorize parallel plan tasks or concurrent repository mutations.
8. A blocked task blocks the phase. Do not skip ahead to another task or phase merely because it appears independent.
9. If an executor has doubt, lacks context, encounters ambiguous intent, cannot prove behavior, or needs a product/contract/persistence/safety decision, it may and should pause immediately.
10. On clarification pause:
    - mark the active task and phase `Blocked — awaiting clarification`;
    - return the working tree to a safe, understandable state without discarding user work;
    - record the question, evidence, options, recommendation and exact stopping point;
    - ask the user a concise decision question;
    - perform no further plan task while waiting.
11. On resume:
    - record the user's answer verbatim or accurately summarized in `DECISIONS.md`;
    - update the task scope/checklist and affected plan section if necessary;
    - record any code/commit/environment changes that occurred while paused;
    - re-run the relevant baseline because repository state may have changed;
    - mark the same task active and continue from the recorded stopping point.
12. Every pause, clarification, user decision, interruption, resume and sequential-state correction must appear in phase evidence and the final phase summary.

### 4.7 Human-controlled commit gates

1. Every phase must contain at least one commit created by the user/human maintainer. A phase may require several commits when task boundaries produce independently verified, reviewable changes.
2. The AI/executor must **never create a commit by itself**. It must not run `git commit`, `git commit --amend`, create tags, rewrite commit history, or represent uncommitted work as committed.
3. By default, the executor also leaves staging under user control. It may recommend exact files to stage, but must not stage files for a commit unless the user separately gives explicit staging instructions.
4. After each coherent task or group of tightly related tasks, evaluate whether a commit checkpoint is appropriate. Recommend a checkpoint when:
   - the task has a complete, tested outcome;
   - a behavioral characterization baseline has been established;
   - a dependency seam or extraction is independently buildable;
   - a mechanical move is complete and verified;
   - a dead-code deletion batch is independently reviewable;
   - continuing would make rollback or review materially harder.
5. A commit recommendation must include:
   - why this is a good checkpoint;
   - exact intended scope and files/capabilities;
   - tests/build/static checks that passed;
   - known exclusions or remaining work;
   - a recommended commit message;
   - whether it is required to close the task or phase.
6. Use concise imperative commit messages, preferably Conventional Commit style when it fits, for example:
   - `test: characterize object risk and persona policies`
   - `refactor: extract Mac visual understanding client`
   - `refactor: move scan lifecycle into session coordinator`
   - `chore: remove verified legacy face factory`
   - `docs: record phase 3 verification and decisions`
7. The executor presents the recommendation and waits for the user to create the required commit. It may continue within the same phase only when the user explicitly chooses to defer an optional intermediate checkpoint and the working tree remains safe and reviewable.
8. A required phase-closing checkpoint cannot be deferred past the phase boundary. If the phase has no human-created commit, mark it `Blocked — awaiting user commit` and do not begin the next phase.
9. After the user commits, verify and record the actual SHA and subject. Do not assume the user used the recommended message or included the recommended files.
10. If the actual commit scope differs materially from the recommendation, stop and document the difference before continuing.
11. Phase summaries list every commit created during the phase, which tasks it covers, and any uncommitted intentional remainder.
12. Documentation-only planning before implementation may remain uncommitted until the user chooses a checkpoint; however, Phase 0 cannot close until its baseline/planning commit exists and is recorded.

## 5. Target iOS architecture

Use a pragmatic feature-first layout with a shared domain and infrastructure layer. Do not create separate Swift packages during the first refactor; folders and target boundaries are sufficient until compilation isolation provides demonstrated value.

```text
Kida/
├── App/
│   ├── KidaApp.swift
│   ├── RootView.swift
│   └── AppDependencies.swift             Composition root
├── Domain/
│   ├── Models/
│   │   ├── ObjectIntelligenceCard.swift
│   │   ├── ObjectPersona.swift
│   │   ├── ChatMessage.swift
│   │   ├── ObjectSegmentation.swift
│   │   └── ScannedItemDescriptor.swift
│   ├── Policy/
│   │   ├── ObjectLabelNormalizer.swift
│   │   ├── ObjectRiskPolicy.swift
│   │   ├── PersonalityPolicy.swift
│   │   ├── PersonaPolicy.swift
│   │   └── ConversationSafetyPolicy.swift
│   └── Ports/
│       ├── ObjectSegmenting.swift
│       ├── VisualUnderstandingProviding.swift
│       ├── GroundedChatProviding.swift
│       ├── CharacterVoicing.swift
│       ├── StickerGenerating.swift
│       └── ScannedItemStoring.swift
├── Features/
│   ├── Scan/
│   │   ├── ScanView.swift
│   │   ├── ScanViewModel.swift
│   │   ├── ScanViewState.swift
│   │   ├── ScanSessionCoordinator.swift
│   │   ├── ConversationCoordinator.swift
│   │   ├── CollectionSavingUseCase.swift
│   │   └── Components/
│   └── Collection/
│       ├── CollectionView.swift
│       ├── CollectionViewModel.swift
│       ├── CollectionDetailView.swift
│       └── Components/
├── Infrastructure/
│   ├── AR/
│   │   ├── ARSessionController.swift
│   │   ├── ARPlacementService.swift
│   │   ├── CharacterSceneController.swift
│   │   ├── CharacterFaceFactory.swift
│   │   └── CharacterBubbleFactory.swift
│   ├── Segmentation/
│   │   ├── SAM2ObjectSegmenter.swift
│   │   ├── VisionObjectSegmenter.swift
│   │   └── CascadingObjectSegmenter.swift
│   ├── Intelligence/
│   │   ├── CascadingVisualUnderstandingProvider.swift
│   │   ├── MacVLMClient.swift
│   │   ├── GeminiClient.swift
│   │   ├── ObjectFactStore.swift
│   │   └── IntelligenceConfiguration.swift
│   ├── Conversation/
│   │   ├── AppleGroundedChatService.swift
│   │   ├── ObjectFactSearchTool.swift
│   │   └── GeneratedResponseValidator.swift
│   ├── Audio/
│   │   ├── AppleSpeechRecognizer.swift
│   │   ├── ElevenLabsVoiceService.swift
│   │   └── AudioPlayer.swift
│   ├── Persistence/
│   │   ├── SwiftDataScannedItemStore.swift
│   │   └── ImageFileStore.swift
│   ├── Sticker/
│   │   └── RemoteStickerService.swift
│   └── Networking/
│       ├── HTTPTransport.swift
│       └── URLSessionHTTPTransport.swift
└── Resources/
    ├── Assets.xcassets
    ├── ARModels/
    └── CoreMLModels/

KidaTests/
├── Domain/
├── Features/
├── Infrastructure/
├── Contract/
├── Fixtures/
└── TestDoubles/

KidaUITests/
└── CriticalJourneys/
```

Names may be adjusted during implementation, but dependency boundaries and responsibilities must remain.

### 5.1 Intended responsibility split

#### `ScanViewModel`

Owns only presentation-facing state and intents:

- current `ScanViewState`;
- message field and presented confirmation state if not purely local to the view;
- commands such as `scanTapped`, `sendMessage`, `save`, `close`;
- mapping application events into display state.

It must not own RealityKit entities, construct providers, encode images, call SwiftData directly or implement bubble animation.

#### `ScanSessionCoordinator`

Owns one scan lifecycle:

- begin/cancel session;
- capture normalized frame data;
- invoke segmentation;
- request AR placement through a port/controller;
- request object understanding;
- create a persona through pure policy;
- publish typed scan events;
- reject stale work through a session identifier or structured task ownership.

#### `CharacterSceneController`

Owns RealityKit state:

- placement anchor and character container;
- face/accessory replacement;
- expression and blink lifecycle;
- bubble presentation and animation;
- cleanup.

No domain policy or networking belongs here.

#### `ConversationCoordinator`

Owns:

- per-scan chat history;
- reply task lifecycle;
- hard safety policy invocation;
- grounded chat provider invocation;
- response validation;
- coordination of text event, expression and voice output.

It does not render bubbles or choose RealityKit transforms.

#### `CollectionSavingUseCase`

Owns:

- display name/description creation from the resolved persona;
- optional sticker generation;
- raw-photo fallback;
- atomic coordination with the item store;
- typed save result.

#### Pure domain policies

`ObjectRiskPolicy`, `PersonalityPolicy`, `PersonaPolicy`, `ObjectLabelNormalizer` and `ConversationSafetyPolicy` take values and return values without networking, platform frameworks, clocks or global state.

## 6. Target server architecture

Preserve `Server/kida_vlm_server.py` as a thin compatibility entry point while moving implementation into a package.

```text
Server/
├── kida_vlm_server.py                  Compatibility CLI entry point
├── mlx_vlm_runner.py                   Compatibility MLX entry point
├── kida_server/
│   ├── __init__.py
│   ├── app.py                          Server composition and startup
│   ├── config.py                       Environment/CLI configuration
│   ├── api/
│   │   ├── handler.py                  HTTP parsing/auth/response only
│   │   ├── routes.py                   Route dispatch
│   │   └── schemas.py                  Request/response validation
│   ├── domain/
│   │   ├── models.py                   Object card/fact/risk value objects
│   │   ├── labels.py                   Label normalization
│   │   ├── risk_policy.py              Risk classification
│   │   ├── personality_policy.py       Personality/voice mapping
│   │   └── safety_policy.py            Fact/query/card sanitation
│   ├── services/
│   │   ├── object_understanding.py     VLM → sanitize → retrieve orchestration
│   │   ├── question_retrieval.py       Question-time RAG orchestration
│   │   └── sticker_generation.py       Sticker orchestration and cache policy
│   ├── adapters/
│   │   ├── mlx_vlm.py                  Subprocess VLM adapter
│   │   ├── heuristic_vlm.py            Offline fallback
│   │   ├── local_fact_store.py         object_facts.json adapter
│   │   ├── tavily.py                   Optional web retrieval adapter
│   │   └── birefnet.py                 Optional sticker backend adapter
│   └── observability.py                Structured safe diagnostics
├── contracts/
│   └── fixtures/                       Shared stable JSON examples
├── tests/
│   ├── unit/
│   ├── integration/
│   ├── contract/
│   └── fixtures/
├── requirements-dev.txt                pytest/coverage only
└── existing model/sticker requirements
```

Server dependency direction:

```text
API adapter → application services → domain
external adapters ───────────────→ domain ports/models
app composition → all concrete adapters
```

The domain package must not import `http.server`, subprocess, Tavily networking, Pillow, rembg, torch or MLX.

## 7. Test strategy

### 7.1 Test pyramid

Use approximately:

- 65% fast domain/unit tests;
- 25% application/adapter integration tests with fakes or loopback services;
- 10% UI, device, performance and end-to-end tests.

Coverage percentage is a signal, not the goal. Initial targets:

- 90%+ branch coverage for pure safety, risk, normalization and persona policies;
- 80%+ line coverage for application coordinators and server services;
- meaningful contract and failure-path coverage for every network adapter;
- no global percentage requirement for RealityKit rendering or generated Core ML code.

### 7.2 iOS test tools

- Prefer Swift Testing (`import Testing`) for new deterministic unit and integration tests.
- Use XCTest/XCUITest for launch, navigation, permission-independent UI journeys and any APIs not yet practical with Swift Testing.
- Use an in-memory SwiftData `ModelContainer` for repository tests.
- Use temporary directories for image-store tests.
- Introduce an `HTTPTransport` protocol rather than relying on global `URLProtocol` where practical.
- Use explicit fakes for segmenter, understanding provider, chat provider, voice, sticker store, clock and phrase chooser.

### 7.3 Server test tools

- Use `pytest` and `pytest-cov` in `requirements-dev.txt`; do not add them to runtime requirements.
- Unit-test domain policy without importing Pillow, MLX, torch or rembg.
- Use dependency injection and monkeypatch only at external adapter boundaries.
- Run endpoint tests against an ephemeral loopback `ThreadingHTTPServer` or an extracted handler/application interface.
- Use fake VLM commands and fake sticker backends rather than loading models.

### 7.4 Shared contract fixtures

Track sanitized, fictional fixtures for:

- `/object/understand` request and success response;
- heuristic object response;
- high-risk object response;
- contextual-risk response;
- `/object/retrieve` request and response with/without sources;
- `/object/sticker` success metadata;
- malformed/missing optional object-card fields;
- flexible numeric confidence decoding;
- server error payloads.

Swift tests must decode server-produced fixtures. Python tests must validate fixtures against server serializers. A contract field change is not complete until both suites pass.

### 7.5 Dead-code verification toolkit

Static analysis is necessary but cannot prove absence of unused code by itself, especially with SwiftUI, Objective-C selectors, bundled resources and Python dynamic imports. Use a layered audit.

#### Swift/iOS evidence

1. Build Debug and Release with warnings visible. Treat unused local variables/imports and unreachable-code warnings as failures unless a documented compiler limitation applies.
2. Run a pinned whole-program analyzer such as Periphery as a development/CI audit tool after test targets and schemes exist. Do not let the tool rewrite or delete automatically.
3. Use `rg` reference searches for every candidate across Swift, tests, project files, plist/xcconfig, shell scripts, Markdown and JSON fixtures.
4. Inspect all `Bundle` lookup strings and map them to asset catalog entries, USDZ files and Core ML package names.
5. Compare resource files included in the built app bundle with the runtime lookup inventory.
6. Review public/internal access levels. Unnecessarily public symbols can hide dead-code findings and should be narrowed under tests.
7. Use test coverage to identify unexecuted code for investigation, not automatic removal; error/fallback paths may be intentionally hard to execute.
8. Review every model property. Classify it as UI-used, policy-used, persistence schema, transport contract, debug/observability, or removal candidate.

#### Python/server evidence

1. Run Ruff unused-import, unused-variable, redefinition and unreachable-style rules against production and tests.
2. Run a pinned Vulture audit with an agreed confidence threshold. Treat dynamic handlers, optional imports and entry points as review candidates.
3. Use coverage branch reports to identify unexecuted routes, policy branches and adapters for investigation.
4. Search shell scripts and subprocess command templates before removing Python modules/functions.
5. Compare every requirements entry with imports, optional feature documentation and launcher behavior. Separate runtime, ML, sticker and dev dependencies rather than keeping unused packages.
6. Exercise CLI entry points and all registered HTTP routes through integration tests before declaring them used.

#### Audit artifact

Maintain `DEAD_CODE_AUDIT.md` during the cleanup phase with this minimum table:

| Candidate | Kind | Detection source | Production references | Dynamic/contract use | Characterization test | Decision | Evidence/owner |
|---|---|---|---|---|---|---|---|

The final audit must account for every tool finding as removed, retained with verified dynamic use, false positive, or deferred contract/schema migration. Unexplained findings fail the phase gate.

## 8. Characterization test inventory: write before refactoring

These tests describe current behavior. They should pass before code is moved.

### 8.1 Domain and AI model tests

#### Label normalization

- Given `coffee mug`, `mug` or `teacup`, normalization returns `cup`.
- Given `water bottle` or `flask`, normalization returns `bottle`.
- Given mixed case and underscore input, output is lowercased and space-normalized.
- Given blank/invalid input, output is `object`.
- Given a comma-separated detector label, the first meaningful label is used.

#### Object card decoding and sanitation

- Confidence decodes from Float, Double and numeric String.
- Missing label or visual summary forces high uncertainty and confidence no greater than 0.2.
- Unknown personality, emotion, gender or family degrades to `nil` instead of failing the entire card.
- Unsafe or prompt-like character names are rejected.
- Names are constrained to 1–3 safe title-cased words.
- Child descriptions, functionality and risk reasons reject blocked content and excessive length.
- Empty optional arrays decode as empty arrays.

#### Risk policy

- `knife`, `medicine bottle`, `lighter` and `broken glass` resolve to high risk.
- `fork`, `cable`, `battery`, `pan` and unlit `candle` resolve to contextual risk.
- A suggested high-risk candle without visible flame evidence is downgraded to contextual.
- A visible flame or sparking exposed wire remains high risk.
- `toy gun`, `safety scissors` and `butter knife` are not treated as inherently high without active evidence.
- Generic safety notes alone do not promote an ordinary object to high risk.

#### Personality and voice identity

- High risk always maps to cautious.
- Strong local label taxonomy overrides an unsuitable generic VLM suggestion.
- Safe ambiguous labels may keep the VLM suggestion.
- Missing voice gender resolves deterministically from normalized label.
- High risk forces careful voice family and angry starting expression.
- Rich emotions collapse to the three face-supported expressions as currently defined.

#### Fact store

- Exact and alias labels select the expected entry.
- Question-token overlap ranks relevant facts first.
- Unknown objects receive generic safe facts.
- Safety notes remain present independently of fact ranking.

### 8.2 Scan workflow tests

Introduce minimal dependency seams first if current concrete construction prevents these tests. That seam-only change must not alter behavior.

- Given a scan already running, another scan request is ignored.
- Given an object already placed, another scan request is ignored.
- Given successful segmentation, AR placement receives the segmentation centroid mapped into screen coordinates.
- Given segmentation failure, AR placement receives the center guide point.
- Given placement failure, no character session is created.
- Given an immediate placement, a neutral/thinking character state appears before visual understanding completes.
- Given a resolved persona, the final personality, expression and greeting replace thinking state.
- Given a stale segmentation result after cancellation, it is ignored.
- Given a stale VLM result after object removal, it is ignored.
- Given a second scan session, tasks from the first cannot update it.
- Removing a placed object clears persona, history, image data, sticker data and active tasks.
- State transitions cannot represent contradictory states such as ready + saving + replying simultaneously.

### 8.3 Visual-understanding tests

- Provider cascade tries Mac before Gemini.
- Unconfigured providers are skipped without a request.
- A successful Mac result prevents Gemini invocation.
- Mac transport failure invokes configured Gemini.
- Failure of all providers produces the typed no-provider error; the application layer then builds safe generic behavior.
- Mac client sends `/object/understand`, content type, ngrok bypass header and bearer token when configured.
- Unresolved xcconfig placeholders are treated as missing configuration.
- Gemini client builds the configured model path and decodes JSON embedded in surrounding text.
- Full-frame image normalization produces an upright size-capped JPEG.

### 8.4 Persona and conversation tests

- Persona creation is deterministic for a fixed object card.
- A supplied safe character name is retained; unsafe/generic name falls back.
- Blocked topics return deterministic guardrail responses without invoking the model.
- Safety questions about contextual/high-risk objects return deterministic object-safety responses.
- Normal questions invoke the grounded chat provider.
- Only the last four relevant history turns enter model context.
- Ungrounded responses are rejected.
- Used facts not supported by grounding are rejected.
- Unsafe generated snippets are rejected.
- A valid plain-text model answer is accepted only when a supporting grounding line exists.
- Model failure returns the safe “not sure” behavior.
- Old reply results do not update a removed or new scan session.

### 8.5 Voice and speech tests

- Missing/unresolved ElevenLabs key skips network and returns no prepared speech.
- Voice identity is locked from scan-time gender/emotion.
- Later response emotion does not replace the concrete identity voice.
- Preferred voice is attempted before its free-tier fallback.
- Non-2xx and empty audio return failure without crashing.
- Stale prepared audio is not played.
- Speech recognition final transcript is delivered once.
- Manual stop can deliver the final transcript.
- Permission denial returns a typed error and leaves typed input available at the ViewModel level.

### 8.6 Persistence tests

- Saving data creates a UUID filename with the detected extension.
- Loading returns the original bytes.
- Replacing removes the prior file after the new file succeeds.
- Deleting a row removes raw and segmented files.
- Repository fetch is newest-first by default.
- Search matches object name and description case-insensitively.
- Saving succeeds with raw image when sticker generation returns `nil`.
- A persistence failure does not silently remove the live object.
- An in-progress double-save is rejected or coalesced deterministically.

### 8.7 AR/math tests

- Top-left screen coordinates convert correctly to bottom-left normalized coordinates.
- Normalized points clamp to 0...1.
- Normalized bounding boxes map correctly to screen rectangles.
- Placement tries existing vertical geometry, estimated vertical plane, then ray fallback in order. This may require extracting a raycast port because raw `ARView` is not unit-test-friendly.
- Personality maps to the correct accessory asset name, scale and offset.
- Removing/replacing a face cancels its blink task.

### 8.8 Server characterization tests

#### Domain policies

- Python label, risk, personality, emotion, voice and character-name results match agreed Swift fixtures.
- Unsafe fact snippets, web meta text, fragments, shopping content and prompt injection are rejected.
- Card sanitation clamps arrays, confidence, choices and text lengths.
- High-risk and contextual logic matches the current server policy.

#### Local and Tavily retrieval

- Local exact/alias retrieval returns expected facts.
- Unknown objects return safe generic facts.
- Dangerous objects do not receive scan-time Tavily enrichment.
- Tavily results are cleaned, deduplicated, relevance-filtered and source-attributed.
- Unsafe search questions are rejected before Tavily invocation.
- Tavily timeout/failure preserves local results.
- Cache TTL and key behavior are deterministic under an injected clock.

#### VLM adapter

- Missing command selects heuristic output.
- Valid fake command output is parsed and sanitized.
- Wrapped and partial JSON are recovered as current behavior specifies.
- Timeout, non-zero exit and malformed output fall back safely.
- Temporary files are removed after success and failure.
- No shell interpolation permits untrusted request fields to execute commands.

#### HTTP API

- `/health` exposes booleans/counts without secrets.
- Unknown path returns 404.
- Protected POST without token returns 401.
- Bearer and `X-Kida-Token` authentication work.
- Malformed JSON, invalid base64 and missing image return 400.
- `/object/understand` returns contract-valid fallback output when no VLM exists.
- `/object/retrieve` rejects missing/unsafe questions and returns local fallback.
- `/object/sticker` returns 501 when the optional backend is absent.
- Fake sticker success returns contract-valid base64 PNG metadata.

#### Sticker backend

- Cache key changes with bytes/options.
- Repeated request returns cached result.
- LRU evicts entry 65.
- Backend preference honors configuration.
- Torch failure falls back to rembg when available.
- Output is PNG, tightly cropped and optionally outlined.

## 9. Phased implementation plan

Each phase has entry criteria, TDD steps and exit gates. Do not begin lower-priority gap closure until the core refactoring phases are complete.

### 9.1 Mandatory phase-to-task expansion

The phases below are architectural units, not single coding tasks. Before implementing any phase, the assigned human or AI must read this entire plan, inspect the current repository state, read the previous phase summary, and expand **only the next phase** into small ordered tasks.

Do not create a detailed backlog for every future phase at once. Later tasks must incorporate evidence and gaps discovered by earlier phases. Create tasks one by one for the active phase, and refine the next unstarted task only when its dependencies are known.

Execution artifacts live outside production source:

```text
Refactoring/
├── README.md                         Initiative status and links
├── STATE.md                          Single source of truth for active phase/task lock
├── DECISIONS.md                      Cross-phase decisions
├── phase-00/
│   ├── TASKS.md                      Phase and task checklists
│   ├── EVIDENCE.md                   Commands/results or links to durable logs
│   └── SUMMARY.md                    Retrospective and next-phase recommendation
├── phase-01/
│   └── ...
└── phase-08/
    └── ...
```

These files are implementation records, not substitutes for tests or Git history. Keep them concise enough to review, and never store secrets, private images, full child transcripts or sensitive service responses.

`Refactoring/STATE.md` is the execution lock and must be checked before any task work. It uses this shape:

```markdown
# Refactoring execution state

- Initiative status: Not started | Active | Blocked | Complete
- Active phase: None | Phase <N>
- Phase status: Not started | In progress | Validation | Blocked | Complete
- Active task: None | P<N>-T<NN>
- Task status: Not started | In progress | Blocked | Complete
- Blocked on: None | <clarification/decision>
- Authoritative branch/worktree:
- Last completed phase:
- Last completed task:
- Last verified Git SHA:
- Human-created commits in active phase:
- Required commit checkpoint: None | Recommended | Awaiting user commit | Recorded
- Last updated by/date:
```

Invariant: `STATE.md` may contain at most one active phase and one active task. A task ID must belong to the active phase. If the file is missing, contradictory, stale relative to Git, or shows another active task, stop and reconcile it before modifying code.

Task identifiers use `P<phase>-T<two-digit task>`, for example `P2-T03`. A task should normally:

- have one behavioral or structural objective;
- produce one reviewable outcome;
- touch the smallest coherent set of files;
- start with named tests or explicit verification;
- be independently buildable/committable where practical;
- take no more than one focused human work session or one bounded AI task;
- avoid spanning iOS and server unless it is specifically a shared-contract task.

If a proposed task contains multiple “and then” outcomes, split it. Examples:

- Too broad: “Extract all AI services and update tests.”
- Better: “Characterize Mac provider request construction.”
- Next: “Extract `MacVLMClient` behind `HTTPTransport`.”
- Next: “Characterize Gemini provider request construction.”
- Next: “Extract `GeminiClient`.”
- Next: “Test and extract provider cascade ordering.”

### 9.2 Phase preparation checklist

Copy this checklist into the active phase's `TASKS.md` before implementation:

```markdown
## Phase <N> — <name>

### Phase status

- [ ] Not started
- [ ] In progress
- [ ] Validation in progress
- [ ] Complete
- [ ] Blocked (reason recorded)

### Inputs and preflight

- [ ] Read `REFACTORING_TDD_PLAN.md`, especially the active phase and global rules.
- [ ] Read and validate `Refactoring/STATE.md`.
- [ ] Confirm exactly one active phase and no task from another phase is active.
- [ ] Confirm the previous phase is complete, summarized and signed off.
- [ ] Read the previous phase `SUMMARY.md` and relevant decisions.
- [ ] Inspect current branch, working tree and baseline SHA.
- [ ] Confirm no unknown/unrelated changes will be overwritten.
- [ ] Re-run the suites/build required by the previous phase gate.
- [ ] Confirm the active phase entry criteria are satisfied.
- [ ] Inspect the actual files and dependencies in scope; do not rely only on the plan.
- [ ] List known risks, contracts, persistence concerns and device-only behavior.
- [ ] Identify which tasks require human/product decisions before code changes.

### Task design

- [ ] Convert every phase step into bounded task IDs.
- [ ] Define task dependencies and execution order.
- [ ] Give every task named tests-first work.
- [ ] Give every task an allowed file/scope list.
- [ ] Define behavior that must remain unchanged.
- [ ] Define verification commands and evidence requirements.
- [ ] Define task completion and rollback criteria.
- [ ] Mark device/network/model-dependent checks explicitly.
- [ ] Review tasks for unnecessary abstraction or combined concerns.

### Phase execution

- [ ] Execute one task at a time.
- [ ] Before each task, confirm all other tasks are Not started, Blocked or Complete—never In progress.
- [ ] Update `STATE.md` before and after every task-status transition.
- [ ] If parallel work is detected, stop the phase and invoke the parallel-work reconciliation rule.
- [ ] Keep task checkboxes and evidence current.
- [ ] Run narrow tests after each Red/Green/Refactor cycle.
- [ ] After each coherent behavior-preserving slice, evaluate and document whether a user commit checkpoint is recommended.
- [ ] Never run `git commit`; present the recommendation and message to the user.
- [ ] Record deviations and newly discovered gaps immediately.
- [ ] Stop for contract, persistence, privacy, destructive or product ambiguity.
- [ ] On any doubt/clarification need, mark task and phase blocked, document it and ask the user before continuing.

### Phase validation

- [ ] All active-phase tasks meet their completion criteria.
- [ ] All phase exit-gate conditions pass.
- [ ] Full iOS and server suites required by scope pass.
- [ ] Shared contract tests pass.
- [ ] Unsigned iOS build passes.
- [ ] Required physical-device checks pass or are explicitly pending with owner/reason.
- [ ] Dead-code/static-analysis findings created by this phase are resolved or recorded.
- [ ] Documentation matches the resulting implementation.
- [ ] No secrets or sensitive artifacts were introduced.
- [ ] Working tree contains only intentional final changes.

### Closeout

- [ ] Write `SUMMARY.md` using the mandatory template.
- [ ] Complete the plan-gap review.
- [ ] Record decisions and accepted exceptions.
- [ ] Recommend changes, if any, for the next phase.
- [ ] Record every pause, clarification, user decision and resume event.
- [ ] Recommend the required phase-closing commit with exact scope, evidence and commit message.
- [ ] Confirm the user created at least one phase commit and record its actual SHA/subject.
- [ ] Confirm no uncommitted remainder is mistaken for completed phase work.
- [ ] Obtain required human review/sign-off.
- [ ] Mark the phase complete only after evidence is linked.
```

Phase status is singular: do not check multiple status values. It is expressed as checkboxes for rendering convenience, but only one status may be active.

### 9.3 Individual task template and checklist

Every active task in `TASKS.md` uses this template. Checkboxes may not be marked complete without evidence.

```markdown
## P<N>-T<NN> — <short outcome>

Status: Not started | In progress | Blocked | Complete

### Objective

One observable behavior, test addition, extraction, move, deletion batch or infrastructure seam.

### Why this task exists

Current problem and connection to the phase exit gate.

### Dependencies

- Prior task IDs:
- Required decision/fixture/tool:

### Sequential execution preflight

- [ ] `STATE.md` names this phase as the only active phase.
- [ ] No other task is `In progress`.
- [ ] Every required prior task is `Complete` with evidence.
- [ ] Branch/worktree and Git SHA match the recorded authoritative state.
- [ ] This task is recorded as the single active task before edits begin.

### Scope

Allowed production files/capabilities:

- ...

Allowed test/docs files:

- ...

Explicitly out of scope:

- ...

### Behavior and contracts that must remain unchanged

- ...

### Tests first — Red or characterization

- [ ] Name the behavior under test.
- [ ] Add a failing test for new behavior, or a passing characterization test for existing behavior.
- [ ] Confirm the test fails for the expected reason when using Red TDD.
- [ ] Confirm no live API, model, camera, microphone or private data is required.
- [ ] Record the narrow test command/result.

### Implementation — Green

- [ ] Make the smallest production change that satisfies the test/objective.
- [ ] Preserve dependency direction and composition-root rules.
- [ ] Avoid unrelated formatting, renaming or cleanup.
- [ ] Run the narrow tests and record evidence.

### Refactor

- [ ] Remove duplication introduced by the Green step.
- [ ] Improve names/responsibility without altering behavior.
- [ ] Check for newly unused code, imports, properties, files or fixtures.
- [ ] Run static/reference checks relevant to changed files.
- [ ] Run narrow tests again.

### Verification

- [ ] Relevant Swift tests pass.
- [ ] Relevant Python tests pass.
- [ ] Contract fixtures pass when affected.
- [ ] Unsigned build passes when production Swift changed.
- [ ] Required integration/device check passes or is explicitly deferred.
- [ ] `git diff --check` passes for task-owned changes.
- [ ] No secret/sensitive data appears in the diff or logs.

### Completion evidence

- Tests/commands:
- Files added/moved/changed/deleted:
- Behavior comparison:
- Static/dead-code findings:
- Commit checkpoint recommendation: Required now | Recommended now | Not yet (reason)
- Recommended commit message:
- Recommended files/capabilities to include:
- User-created commit/review link or SHA when available:

### Clarifications, pauses and resumes

For each interruption record timestamp/order, reason, safe stopping point, working-tree state, question asked, user decision, plan/task changes, baseline rerun and resume point. Write “None” when uninterrupted.

### Rollback

How to revert this task without losing later independent work.

### Result

- [ ] Objective achieved.
- [ ] Required evidence recorded.
- [ ] No out-of-scope behavior changed.
- [ ] Follow-up gaps recorded rather than silently expanded into this task.
- [ ] `STATE.md` marks this task complete and has no second active task.
- [ ] Commit checkpoint was recommended when appropriate; the executor did not create it.
```

### 9.4 Task execution protocol for humans and AI

For every task:

1. Re-read the task, active phase exit gate and applicable global rules.
2. Read `STATE.md` and audit all phase/task statuses for parallel execution.
3. If any other phase or task is active, stop and reconcile; do not start this task.
4. Confirm required earlier phase/task summaries and evidence are complete.
5. Inspect current code and tests before assuming the task description is still accurate.
6. Record this task as the single active task in `STATE.md` and `TASKS.md`.
7. Announce/record the bounded task being started.
8. Run the current narrow baseline.
9. Perform the Tests first section.
10. Perform Green with the smallest scoped change.
11. Refactor only inside task scope.
12. Verify and capture evidence.
13. Review the diff for unrelated edits, dead code, contract changes and sensitive information.
14. Decide whether the verified result should be a commit checkpoint and present the recommendation/message to the user; never commit it yourself.
15. If the checkpoint is required for safe continuation, wait for the user, then verify the actual commit SHA/scope.
16. Update task status, `STATE.md` and phase checklist.
17. If a new issue is unrelated, record it as a gap/follow-up; do not absorb it automatically.
18. If doubt or ambiguity blocks safe progress, document and ask the user; do not switch tasks while waiting.
19. Start the next task only when this task is complete. A formally blocked task blocks the phase.

An AI resuming work must first read:

1. this plan;
2. `Refactoring/README.md`;
3. `Refactoring/STATE.md` and its sequential-lock validity;
4. the active phase `TASKS.md`;
5. the latest completed `SUMMARY.md`;
6. relevant `DECISIONS.md` entries;
7. current Git status and recent commits.

It must not infer completion from file presence alone. Checklist status requires verification evidence.

### 9.5 Gap discovery and change-control protocol

At task and phase boundaries, actively search for gaps in both the original plan and the implementation. Classify each finding:

- **Plan gap:** required work or constraint was absent/incorrect in this document.
- **Code gap:** actual dependencies/behavior differ from the audited understanding.
- **Test gap:** behavior exists without sufficient regression coverage.
- **Contract gap:** Swift/Python or persisted schema expectations differ.
- **Product gap:** desired user behavior requires a decision.
- **Tooling gap:** the proposed build/test/analyzer process cannot run reliably.
- **Safety/privacy gap:** child safety, data handling, credentials or logs need stronger controls.
- **Performance gap:** measured behavior misses the recorded budget.
- **Dead-code gap:** orphaned or duplicate production artifacts were discovered.

Record each gap with:

```markdown
### GAP-<phase>-<number> — <title>

- Category:
- Severity: Critical | High | Medium | Low
- Evidence:
- Affected task/phase:
- Current impact:
- Options considered:
- Recommended disposition:
- Disposition: Fix now | Add task in current phase | Change next phase | Known-gap track | Accept/defer | Needs human decision
- Owner/review condition:
```

Rules:

1. Critical safety, privacy, destructive-data or contract-corruption gaps stop work immediately.
2. A gap required to satisfy the current phase exit gate becomes a new explicitly reviewed task in that phase.
3. An unrelated gap goes to a later phase or known-gap track; it does not silently expand the active task.
4. Changing phase order, dependency direction, a public contract, persistence schema or product behavior requires human approval and a `DECISIONS.md` entry.
5. Small clarifications may update task text, but the change and reason must appear in the phase summary.
6. When reality invalidates part of this plan, update the plan with evidence. Do not follow stale instructions merely because they are written here.
7. Uncertainty is a valid reason to stop. Record the ambiguity and ask the user instead of making an intent-changing assumption.
8. While awaiting clarification, no later task or phase may begin.
9. The clarification request and resolution must be added to `EVIDENCE.md`, `DECISIONS.md` when it affects direction, the task's pause/resume record, and the phase summary.

### 9.6 Mandatory phase summary and retrospective

After every phase, create `Refactoring/phase-<NN>/SUMMARY.md`. A phase is not complete until this summary exists and its claims point to evidence.

```markdown
# Phase <N> Summary — <name>

## Outcome

One concise statement of whether the phase goal and exit gate were achieved.

## Baseline and final state

- Starting branch/SHA:
- Ending branch/SHA:
- Working-tree status:
- Environment/tool versions relevant to results:

## Completed tasks

| Task | Outcome | Tests/evidence | Commit/review |
|---|---|---|---|
| P<N>-T01 | ... | ... | ... |

## Human-created commits

| SHA | Actual subject | Tasks/scope covered | Recommended message differed? | Verification after commit |
|---|---|---|---|---|

- Minimum one commit for this phase satisfied: Yes | No
- Intentional uncommitted remainder:
- Executor confirmation that it did not create commits:

## Sequential execution audit

- Confirmed only one phase was active:
- Confirmed only one task was active at a time:
- Parallel-work incidents detected:
- Reconciliation decisions/evidence:
- Final `STATE.md` status:

## Clarifications, pauses and resumes

| Task | Why paused | Question/decision | State while blocked | Resume verification | Evidence |
|---|---|---|---|---|---|

## Changes made

### iOS

- Responsibilities extracted/moved:
- Files added/changed/deleted:
- Dependency changes:

### Server

- Responsibilities extracted/moved:
- Files added/changed/deleted:
- Dependency changes:

### Tests and tooling

- Tests added/changed:
- Fixtures/contracts added:
- Tooling/CI changes:

## Verification evidence

- Narrow suites:
- Full Swift suite:
- Full Python suite:
- Contract suite:
- Unsigned build:
- Static/dead-code checks:
- Device/integration checks:

## Behavior and compatibility

- Confirmed unchanged behavior:
- Intentional approved changes:
- Contract/schema impact:
- Migration impact:

## Dead-code and repository hygiene

- Removed items:
- New findings:
- Allowlisted dynamic uses:
- Remaining audit items:

## Deviations from the phase plan

What changed, why, who/what approved it, and its impact.

## Gaps discovered

| Gap | Category/severity | Evidence | Disposition |
|---|---|---|---|

## What worked and what did not

- Useful approaches:
- Friction/failures:
- Assumptions proven wrong:

## Quality score after this phase

| Aspect | Before | After | Evidence | Remaining obstacle to 8/10 |
|---|---:|---:|---|---|
| Product architecture | | | | |
| Folder organization | | | | |
| MVVM adherence | | | | |
| SOLID adherence | | | | |
| Readability | | | | |
| Prototype practicality | | | | |

Do not increase a score without concrete evidence. A score may stay flat or decrease temporarily during a safe migration.

## Recommendations for the next phase

- Keep as planned:
- Change/add/remove:
- New prerequisite tasks:
- Risks to watch:
- Tests that must be written first:
- Human/product decisions required:

## Proposed plan updates

Exact sections that should change, with evidence. Write “None” when no update is needed.

## Phase sign-off

- [ ] Exit gate passed.
- [ ] Evidence reviewed.
- [ ] Gaps have dispositions.
- [ ] Next-phase recommendations reviewed.
- [ ] Required plan/decision updates completed.
- [ ] At least one human-created phase commit is recorded.
- [ ] Required phase-closing commit scope was verified after creation.
- Reviewer/date:
```

### 9.7 Starting the next phase

Before expanding the next phase into tasks:

1. Read the previous summary and every unresolved gap affecting the next phase.
2. Confirm the previous phase is `Complete` in `STATE.md`, including summary, exit gate and sign-off. If not, stop.
3. Confirm at least one human-created commit is recorded for the previous phase and its SHA/scope were verified. If not, mark the phase blocked and recommend the phase-closing commit.
4. Confirm there is no active or blocked task left in the previous phase. If there is, do not start the next phase.
5. Confirm the executor did not create the recorded commits itself.
6. Apply approved plan changes and record them in `DECISIONS.md`.
7. Reconfirm that the next phase goal is still correct.
8. Add recommended prerequisite tasks before the phase's original steps.
9. Remove or rewrite tasks made obsolete by earlier work; do not perform redundant work merely to match the original list.
10. Carry forward unresolved risks, device checks and audit findings with explicit owners.
11. Generate the next `TASKS.md` using the templates above.
12. Obtain review of the phase checklist before production edits begin.
13. Update `STATE.md` to the next phase only after every preceding condition passes.

This feedback loop is mandatory: **plan → detailed tasks → tests/code → evidence → summary → gap analysis → recommendation → revised next phase**.

### Phase 0 — Stabilize and capture the baseline

Goal: make the current state reproducible before changing architecture.

Steps:

1. Create `Refactoring/README.md`, `Refactoring/STATE.md`, `Refactoring/DECISIONS.md` and `Refactoring/phase-00/TASKS.md` using the mandatory templates.
2. Review every existing uncommitted change with its author.
3. Decide which changes belong to the intended current app.
4. Remove only confirmed accidental files; do not discard unknown work.
5. Prepare the accepted baseline on `current-main`, then recommend that the user create the required Phase 0 commit containing the approved working-tree scope, `APP_ARCHITECTURE.md` and this plan. Provide an exact recommended commit message; do not commit it yourself.
6. After the user commits, verify the actual scope and record the baseline commit SHA/subject in both architecture documents and Phase 0 evidence.
7. Run and record the unsigned device build.
8. Confirm `Supporting/Secrets.xcconfig` and server `.env` files are ignored and absent from Git history being introduced.
9. Mark the tracked `kida.xcodeproj` path as canonical and determine whether `Kida 2.xcodeproj` is disposable local state before any removal.
10. Start a read-only dead-code inventory of duplicate files, analyzer candidates, resources, configuration keys, scripts and dependencies. Do not delete candidates before their behavior and dynamic references are protected.
11. Write `Refactoring/phase-00/SUMMARY.md`, record gaps and recommendations, and review Phase 1 task changes before Phase 1 begins.

Exit gate:

- clean or intentionally documented working tree;
- reproducible baseline commit;
- at least one verified human-created Phase 0 commit, with no executor-created commit;
- successful unsigned build;
- no secrets tracked.

### Phase 1 — Establish test infrastructure and seams

Goal: make behavior testable without restructuring business logic yet.

TDD steps:

1. Add `KidaTests` and `KidaUITests` targets.
2. Add `Server/requirements-dev.txt`, structured `Server/tests`, and a one-command test script/Make target only if it remains simple.
3. Move existing Python script assertions into named structured tests while retaining every assertion.
4. Add test doubles for segmentation, placement, understanding, chat, voice, sticker, persistence, HTTP transport, clock and deterministic phrase selection.
5. Introduce the smallest constructor injection changes required to substitute current concrete dependencies.
6. Add contract fixtures and decode them from both languages.
7. Add CI commands locally documented even if CI configuration is deferred to the end of this phase.

Important constraint: dependency injection changes in this phase must preserve current runtime composition and behavior.

Exit gate:

- domain characterization tests green;
- initial scan orchestration tests green;
- server policy/API characterization tests green;
- test suite has no external network/model dependency;
- app still builds.

### Phase 2 — Extract pure domain models and policies

Goal: make safety, risk, persona and contracts small, deterministic and highly tested.

TDD sequence:

1. Complete tests for `ObjectIntelligenceCard` decoding/sanitation.
2. Extract `ObjectLabelNormalizer` without changing results.
3. Extract `ObjectRiskPolicy`; compare against the entire existing risk matrix.
4. Extract `PersonalityPolicy` and voice identity mapping.
5. Extract deterministic `PersonaPolicy` from `FoundationPersonaGenerator`.
6. Extract `ConversationSafetyPolicy` and deterministic safety responses.
7. Split `AIModels.swift` into cohesive model files after compilation/tests prove imports.
8. Remove UIKit from domain models. Replace `UIImage` in domain-facing contracts with an application/infrastructure frame payload, encoded data or an opaque captured-frame identifier.
9. Repeat equivalent policy extraction in the Python server while preserving shared fixtures.

Exit gate:

- pure policies import no platform/network/model frameworks;
- 90%+ branch coverage for risk/safety/normalization/persona policies;
- Swift and Python contract/policy fixture agreement;
- `FoundationPersonaGenerator` no longer creates scan personas;
- no behavior changes.

### Phase 3 — Split infrastructure adapters

Goal: give each external system one focused adapter.

#### iOS order

1. Write HTTP transport and request/response failure tests.
2. Extract `MacVLMClient`.
3. Extract `GeminiClient`.
4. Extract `CascadingVisualUnderstandingProvider` and test exact provider order.
5. Extract `ObjectFactStore` and DTO/configuration files.
6. Extract `AppleGroundedChatService`, `ObjectFactSearchTool` and `GeneratedResponseValidator` from the persona generator.
7. Extract `ElevenLabsVoiceService` and audio playback boundary.
8. Rename/split persistence adapters while keeping migration-compatible SwiftData schema and filenames.
9. Preserve SAM and Vision implementations behind the existing segmenting port.

#### Server order

1. Extract configuration parsing with tests for defaults/placeholders.
2. Extract domain policy modules created in Phase 2.
3. Extract local fact adapter.
4. Extract Tavily adapter behind a retrieval port.
5. Extract MLX subprocess adapter and heuristic adapter.
6. Extract sticker adapter/cache.
7. Keep compatibility imports/entry points until launcher scripts and tests move safely.

Exit gate:

- no catch-all intelligence service file;
- each provider can be tested independently;
- live external dependencies are created only by composition;
- transport failures map to typed errors;
- all characterization and contract tests green.

### Phase 4 — Refactor scan and conversation orchestration

Goal: remove god-object behavior from `ScanViewModel` without changing the user experience.

TDD order:

1. Model `ScanPhase`/`ScanViewState` as a typed state machine based on current visible states.
2. Add tests proving allowed and disallowed transitions.
3. Extract `ScanSessionCoordinator` one vertical slice at a time:
   - session identity/cancellation;
   - frame capture and segmentation;
   - placement request;
   - thinking state;
   - visual understanding;
   - persona resolution;
   - final character event.
4. After each extraction, keep an adapter method in `ScanViewModel` and run full tests.
5. Extract `ConversationCoordinator` with history and stale-reply tests.
6. Extract `CollectionSavingUseCase` with raw-image fallback and failure tests.
7. Move RealityKit entity ownership into `CharacterSceneController`.
8. Replace published `AnchorEntity?` with presentation-safe state such as `hasPlacedCharacter` or `ScanPhase`.
9. Reduce `ScanViewModel` to state mapping and intents.

Exit gate:

- `ScanViewModel` has no concrete service construction;
- `ScanViewModel` does not import ARKit, RealityKit, CoreVideo, CoreImage, SwiftData or UIKit unless a narrowly justified presentation bridge remains temporarily;
- all stale-task, duplicate-action and fallback characterization tests green;
- physical-device smoke test shows unchanged scan/chat/save flow.

### Phase 5 — Refactor AR and presentation structure

Goal: make UI and RealityKit responsibilities obvious.

TDD/verification order:

1. Preserve accessory mapping, expression and coordinate tests.
2. Identify the production behavior used from `FaceEntityFactory` and `BubbleEntityFactory`.
3. Move required behavior into canonical `CharacterFaceFactory`, `CharacterBubbleFactory` and `CharacterSceneController`.
4. Remove alternate implementations only after reference search, compile and visual smoke tests.
5. Move `ScanView` helper components into `Features/Scan/Components` without changing rendering.
6. Keep local ephemeral view state in the view; keep workflow state in the ViewModel.
7. Add accessibility identifiers to critical controls for UI tests.
8. Move collection components into the feature folder and keep repositories out of views.

Exit gate:

- one canonical production face/bubble path;
- `ScanView` primarily composes named components;
- critical UI journey tests pass;
- physical-device AR face, expression, accessory and bubble smoke tests pass.

### Phase 6 — Modularize the Python server

Goal: turn the monolithic script into a testable application while preserving CLI and endpoints.

TDD order:

1. Lock endpoint behavior with loopback integration and contract tests.
2. Extract request/response schema validation.
3. Extract auth and routing from handler code.
4. Extract object-understanding application service.
5. Extract question-retrieval application service.
6. Extract sticker-generation service.
7. Assemble dependencies in `kida_server/app.py`.
8. Reduce `kida_vlm_server.py` to argument parsing and application start.
9. Retain launcher compatibility and environment variable names.
10. Add safe structured logging without request image/base64/token contents.

Exit gate:

- HTTP handler contains no risk/personality/retrieval policy;
- application services run without a real HTTP server;
- adapters can fail independently under tests;
- launch scripts and all endpoints remain compatible;
- server suite passes without optional ML/sticker packages.

### Phase 7 — Remove dead code, unused resources and obsolete dependencies

Goal: leave no confirmed-unused production code or repository artifact while protecting dynamic, persisted and contract-bound behavior.

This phase occurs after the major decomposition because smaller responsibilities make whole-program usage easier to prove. Inventory begins in Phase 0, but deletion waits until characterization tests and the refactored boundaries exist.

Steps:

1. Create `DEAD_CODE_AUDIT.md` using the table in Section 7.5.
2. Produce candidate lists from:
   - compiler/build warnings in Debug and Release;
   - the pinned Swift whole-program analyzer;
   - Ruff and Vulture;
   - branch-coverage reports;
   - unused dependency checks;
   - manual file/resource/config/contract inventory.
3. Audit Swift declarations, including types, protocols, extensions, enum cases, overloads, properties, published state and initializers.
4. Audit known duplicate AR paths, especially alternate face/bubble factories, and preserve unique behavior with tests before selecting one implementation.
5. Audit every production Swift file for target membership and at least one valid production responsibility. Delete orphaned, shadowed or historical files.
6. Audit all image assets, USDZ models and Core ML packages by runtime lookup and built-bundle inclusion. Verify device behavior before removing a model/resource.
7. Audit `Info.plist`, `Secrets.example.xcconfig`, build settings and server environment variables. Remove obsolete keys from code, template and documentation together.
8. Audit all Codable/server schema fields. Remove only internal unused fields freely; public or persisted fields require an approved version/migration and cross-stack tests.
9. Audit Python modules, imports, functions, constants, routes and optional adapters.
10. Audit server shell scripts and model download paths. Keep only launch profiles intentionally supported and smoke-tested.
11. Audit all requirements files. Remove packages unused by their documented execution profile and verify clean-environment installation/tests.
12. Delete candidates in small batches grouped by capability, never as one large cleanup change. Recommend a human commit checkpoint after each independently verified batch.
13. For every batch, run reference search, narrow tests, complete Swift/Python suites, contract tests and unsigned iOS build.
14. Include documentation and the audit decision row in the same recommended human commit scope as the corresponding deletion batch.
15. Convert verified dynamic-use exceptions into the smallest possible allowlist with reason and revalidation condition.

Deletion checklist for each candidate:

1. Is it referenced by production source?
2. Is it referenced by tests only, and if so is it a deliberate seam?
3. Is it referenced by Xcode project/build configuration?
4. Is it loaded by string, reflection, selector, delegate, notification or bundle lookup?
5. Is it a SwiftData schema or backward-compatible Codable field?
6. Is it invoked by an HTTP route, shell script, CLI entry point or subprocess command?
7. Is unique behavior protected by a characterization test?
8. Do all suites/builds pass after removal?
9. Does required physical-device behavior still pass when the candidate is an AR/audio/model resource?

Exit gate:

- every analyzer/linter/audit finding has a recorded decision;
- zero confirmed-unused production declarations, files, resources, configuration keys, endpoints, scripts or dependencies remain;
- all retained dynamic-use exceptions have evidence and a narrow allowlist entry;
- no commented-out implementation blocks remain;
- no duplicate production implementation remains without a documented runtime purpose;
- clean-environment server dependency profiles install and pass their applicable tests;
- all tests, contracts, unsigned builds and required device checks pass.

### Phase 8 — Folder migration, documentation and quality gates

Goal: complete the target structure only after responsibilities are real.

Steps:

1. Move files mechanically into the target folders in small groups.
2. Build after every move because the Xcode project uses a filesystem-synchronized root.
3. Mirror test folders.
4. Update `APP_ARCHITECTURE.md` with the post-refactoring types and dependency diagram. Treat this as the Phase 8 snapshot, not the final initiative-wide review; known-gap work may still change architecture afterward.
5. Replace or archive stale `INTEGRATION_NOTES.md` statements.
6. Add a contributor-facing `CONTRIBUTING.md` or scoped `AGENTS.md` containing the non-negotiable rules from this document.
7. Add CI for unsigned iOS build, iOS unit tests, Python unit/integration/contract tests and secret scanning.
8. Produce a scorecard against Section 3 with evidence and remaining exceptions.

Exit gate:

- all six quality dimensions meet their observable 8/10 criteria;
- documentation matches runtime behavior;
- CI green;
- no production ambiguity about active files.

## 10. Lower-priority known-gap closure

Known gaps are intentionally scheduled **after Phases 0–8**. Structural refactoring and dead-code removal must first make these changes testable and small. Each gap is implemented in its own Red → Green → Refactor cycle and must not reopen god objects or reintroduce speculative unused abstractions.

### Gap A — Activate SAM-to-Vision fallback

Priority within gap track: high.

Status: technically closed by Phase 9 on 2026-09-09; human checkpoint pending.

Test first:

- Given SAM success, Vision is not called.
- Given SAM failure, Vision is called once with the same target point.
- Given both failures, scan placement uses the center fallback.
- Cancellation prevents fallback work.
- Device performance remains within the agreed latency budget.

Implementation direction: compose `CascadingObjectSegmenter`/current hybrid in `AppDependencies`, not inside `ScanViewModel`.

### Gap B — Add ElevenLabs-through-Cloudflare with Apple TTS fallback

Priority within gap track: high.

Test first:

- ElevenLabs success through the authenticated Cloudflare gateway uses remote audio only.
- Missing gateway configuration, transport error, quota response, invalid audio or offline state selects Apple TTS.
- Cancellation/stale generation prevents both engines from speaking.
- Starting speech recognition stops active TTS to prevent self-listening.
- Production app artifacts contain no ElevenLabs provider secret and cannot select arbitrary upstream URLs, models or voices.
- Gateway logs exclude child text, audio content, credentials and upstream response bodies by default.

Implementation direction: create a `CascadingCharacterVoiceService` with an ElevenLabs adapter routed through the Cloudflare gateway first and `AVSpeechSynthesizer` second. Preserve current character voice selection and audio-playback contracts. Keep direct ElevenLabs access available only in explicit development configuration while migration tests require it; production composition must never embed the provider key.

### Gap C — Replace production BiRefNet with Cloudflare foreground segmentation and SAM fallback

Priority within gap track: medium-high.

Test first:

- SAM first identifies and crops the object selected by the target box/focus point before any cloud transformation.
- Cloudflare Images foreground-segmentation success produces the preferred transparent cutout.
- Missing cloud configuration, offline state, transport failure, quota exhaustion or invalid cloud output invokes the on-device SAM cutout exactly once.
- SAM failure invokes the accepted Vision fallback where its output can satisfy the sticker contract.
- All segmentation failures return `nil` and raw-image save succeeds.
- Generated PNG has alpha and expected crop/outline rules.
- Hair, fur, glass, transparent objects, thin structures, multiple foreground objects and low-contrast boundaries have explicit quality fixtures or recorded device observations.
- Production requests and logs exclude unneeded metadata, child identifiers, raw image bytes and transformed image content.

Implementation direction: a cascading sticker service owns Cloudflare/on-device policy; the saving use case only asks for an optional sticker. Keep white-outline composition and final crop rules in an app-owned deterministic adapter. Retain BiRefNet only in the development Mac server as a parity oracle during migration; production composition must not call it. Remove the development implementation only after representative-image comparison, rollback sign-off and a separate dead-code decision.

### Gap D — Finish collection search and filtering

Priority within gap track: medium.

Test first:

- Search button exposes a searchable field.
- Query filters name and description.
- Clearing restores all items.
- Sort/filter selection is deterministic and persists only if product requirements request it.

### Gap E — Resolve initial tab and onboarding product decisions

Priority within gap track: medium-low.

Before code, obtain a product decision about whether first main entry should be Scan or Collection. Then add a UI/ViewModel test for the selected behavior.

### Gap F — iPad, orientation and deprecated plist behavior

Priority within gap track: medium-low.

Test/verify first:

- Decide whether iPad is supported.
- If supported, define adaptive layout acceptance cases and orientation policy.
- Remove reliance on deprecated `UIRequiresFullScreen` after confirming desired behavior.
- If not supported, set device-family/product configuration intentionally.

### Gap G — Cloudflare production gateway and cloud-first Qwen migration

Priority within gap track: required before public production, lower for local prototype.

Approved product direction:

- Online production uses a Cloudflare Worker as the stable Kida API boundary.
- A Cloudflare-hosted Qwen vision model is the primary object-understanding provider. Select and pin the concrete model only after contract, safety, latency, quality, license and current free-tier checks.
- On-device object understanding is the automatic fallback for offline state, timeout, provider failure, quota exhaustion or unacceptable output. Candidate model artifacts must keep the installed app below 500 MB; Apple Vision and local facts remain available when the on-device VLM cannot run.
- Cloudflare Images foreground segmentation is the primary sticker refinement path; SAM 2.1 is the on-device fallback as specified by Gap C.
- ElevenLabs is the primary speech-synthesis provider through the gateway; Apple system TTS is the fallback as specified by Gap B.
- Existing iOS/server request and response contracts remain stable unless a separately approved versioned contract change is proven necessary.
- Tavily is optional and is not required for offline behavior. Apple Foundation Models and bundled facts must never claim to perform live internet search.
- Free-tier limits are operating constraints, not correctness dependencies. Verify current terms and quotas during implementation; crossing a limit must select fallback instead of breaking the scan, sticker, chat or voice journey or creating an unapproved charge.

Test first:

- App contains no production provider secret.
- Authenticated gateway enforces app/device identity, quotas, image/text size limits, fixed upstream origins and model/voice allowlists.
- Given an accepted image, cloud Qwen returns the same validated object-card contract consumed by the current app.
- Given cloud success, no on-device VLM or legacy provider is invoked.
- Given offline state, timeout, malformed output, provider error or quota exhaustion, on-device understanding runs once and scan creation remains usable.
- Segmented object input improves target focus without making contextual classification impossible; fixtures compare focused crops with retained scene context where needed.
- Provider failures return stable client error contracts.
- Logs never contain keys, full images, child transcripts, generated speech or model response bodies by default.
- Production composition has no dependency on a reachable developer Mac.
- Release-size evidence proves the installed app remains below 500 MB on each supported device slice.

Implementation direction: implement Cloudflare as a replaceable infrastructure adapter behind existing application/domain ports. Keep provider selection, validation, safety policy, cancellation and fallback orchestration outside views. Preserve the old Mac API fixtures as contract evidence. Direct Gemini and direct ElevenLabs adapters may remain only as explicit migration/development paths until parity and rollback acceptance; production must not expose their secrets.

### Gap H — Cloudflare production hardening and development-only Mac server

Priority within gap track: required before the Cloudflare gateway serves a public build.

Test and verify Cloudflare TLS, App Attest/DeviceCheck or another approved app/device identity mechanism, replay resistance where applicable, rate/body-size limits, abuse controls, fixed upstream allowlists, timeout/cancellation behavior, quota guards, privacy-safe structured metrics, retention policy, deployment rollback and spend protection. No client-bundled shared secret alone may be treated as durable authentication.

Keep the existing Mac server development-only during migration:

- use it as a behavior reference, contract-fixture generator, Cloudflare quality comparator and local integration-test backend;
- freeze product feature development there except critical compatibility, security or test-support fixes;
- require an explicit development build/configuration switch so release composition cannot select it;
- do not require a developer Mac for production startup, scan, chat, voice, sticker or fallback behavior;
- retain MLX/Qwen and BiRefNet there only while they provide measurable parity/rollback value;
- remove it later only through a separate evidence-backed dead-code decision after Cloudflare parity, on-device fallback, recovery documentation and human rollback sign-off.

### Gap I — Accessibility and localization

Priority within gap track: medium before broad release.

Test first:

- VoiceOver labels and focus order for scan, save, close, chat and collection controls.
- Dynamic Type at accessibility sizes.
- Reduce Motion behavior for scanning and bubbles.
- Color contrast and text alternative to speech.
- String extraction and locale-aware ASR/TTS policy before claiming localization.

### Gap J — Separate question safety validation from fact-snippet validation

Priority within gap track: medium.

Status: technically closed by Phase 9 on 2026-09-09; human checkpoint pending.

P6-T05 confirmed that `is_safe_fact_snippet` rejects the safe-looking question `What can it hold?` only because it is shorter than 18 characters. The same phrase can appear as a suggested question, so the retrieval endpoint may reject a question the product itself offered.

Test first:

- Safe short questions, including `What can it hold?`, are accepted.
- Unsafe short and long questions remain rejected before local or Tavily retrieval.
- Search-question precedence, whitespace/markup cleanup, and the 160-character limit remain exact.
- Suggested questions that satisfy product policy round-trip through `/object/retrieve`.
- Fact-snippet filtering keeps its existing minimum-length and safety rules.

Implementation direction: add a question-specific safety policy and inject it into `QuestionRetrievalService`; do not weaken retrieved-fact sanitation.

## 11. Sequential gap-closure phases

Phase 8 checkpoint `f3ae3ab` and its first hosted Quality run are verified. Phase 9 is technically complete and awaits its human checkpoint. Phase 10 remains locked until that checkpoint is verified. Every later phase requires the previous phase's completed evidence, summary, gap review, physical checks where applicable, and verified human checkpoint. No two phase or task streams may overlap.

Each phase has an executable checklist under `Refactoring/phase-NN/TASKS.md`. Before implementation, the executor must refresh external provider terms, model availability, free-tier limits and platform APIs because those facts may change. A changed external fact updates the affected task and decision record; it does not permit silently changing product behavior or skipping the offline fallback.

### Phase 9 — Local safety and segmentation reliability

Closes: Gap A and Gap J.

Order: separate question safety from fact sanitation first, then wire SAM-to-Vision fallback behind the existing segmentation port. Preserve current payloads, target-point semantics, cancellation and center fallback.

Exit: focused server/iOS tests, complete regressions, unsigned builds and physical SAM/Vision checks pass; short safe questions round-trip; unsafe questions still stop before retrieval; production composition uses the tested segmentation cascade.

Task record: `Refactoring/phase-09/TASKS.md`.

Recommended human checkpoint: `fix: close safety and segmentation fallback gaps`.

### Phase 10 — Cloudflare gateway foundation and security boundary

Closes the gateway-foundation portion of Gap G and establishes Gap H controls needed by later phases.

Order: create the isolated Cloudflare project and deterministic test harness; version existing Kida contracts; implement request validation, app/device authentication seam, upstream allowlists, privacy-safe logging, quota/spend guards and stable error mapping before connecting live providers.

Exit: gateway unit/contract/security tests pass without live credentials; iOS and Python fixtures agree; no production provider secret enters the app; deployment and rollback are documented; no model, TTS or image provider is enabled in production yet.

Task record: `Refactoring/phase-10/TASKS.md`.

Recommended human checkpoint: `feat: establish secure Cloudflare gateway boundary`.

### Phase 11 — Cloud-first Qwen and on-device understanding fallback

Closes the object-understanding portion of Gap G.

Order: benchmark and pin an eligible Cloudflare-hosted Qwen vision model; preserve object-card validation and safety; add the iOS Cloudflare adapter; select and package an on-device fallback only after license, device, latency, quality and installed-size proof; compose cloud first and on-device fallback second; make Mac/Gemini paths development or migration-only.

Exit: cloud success, offline, timeout, quota, malformed-output and cancellation tests pass; representative-image parity is recorded; release composition has no Mac dependency or provider secret; installed app remains below 500 MB per supported device slice; physical-device fallback works with networking disabled.

Task record: `Refactoring/phase-11/TASKS.md`.

Recommended human checkpoint: `feat: add cloud Qwen with on-device fallback`.

### Phase 12 — Expressive voice with offline system fallback

Closes: Gap B.

Order: add the allowlisted ElevenLabs gateway route; migrate iOS speech synthesis to that route; add `AVSpeechSynthesizer`; compose remote first and system fallback second; verify ASR/TTS interruption and stale-generation behavior.

Exit: provider secrets are absent from release artifacts; cloud success uses ElevenLabs once; offline/quota/error uses Apple TTS once; cancellation and speech-recognition transitions prevent overlapping or stale speech; physical-device voice checks pass.

Task record: `Refactoring/phase-12/TASKS.md`.

Recommended human checkpoint: `feat: add secure voice and Apple TTS fallback`.

### Phase 13 — Cloud-refined stickers with on-device cutout fallback

Closes: Gap C.

Order: preserve deterministic crop/outline rules; add Cloudflare Images foreground segmentation behind the sticker port; implement SAM cutout and accepted Vision fallback; compose cloud refinement first and local fallback second; retain BiRefNet only in explicit development comparison configuration.

Exit: alpha/crop/outline contracts and failure cascades pass; quality fixtures cover difficult edges; raw-image save still succeeds when all cutouts fail; release composition cannot call BiRefNet or a developer Mac; physical-device save/collection checks pass online and offline.

Task record: `Refactoring/phase-13/TASKS.md`.

Recommended human checkpoint: `feat: add cloud and on-device sticker cascade`.

### Phase 14 — Collection discovery

Closes: Gap D.

Order: characterize current collection state; add deterministic search across name and description; add approved sort/filter behavior; preserve SwiftData and file-image lifecycle.

Exit: search, clear, empty, deletion, persistence and restart tests pass; no persistence migration or image leak occurs; UI and physical-device collection checks pass.

Task record: `Refactoring/phase-14/TASKS.md`.

Recommended human checkpoint: `feat: add collection search and filtering`.

### Phase 15 — Entry, onboarding and supported-device policy

Closes: Gap E and Gap F.

Order: record product decisions for initial tab, onboarding persistence, iPad support and orientation before code; test selected behavior; remove deprecated full-screen reliance only when replacement behavior is proven.

Exit: supported-device and orientation configuration matches tests and documentation; onboarding/entry behavior is deterministic; layouts pass selected iPhone/iPad size classes; no unsupported platform claim remains.

Task record: `Refactoring/phase-15/TASKS.md`.

Recommended human checkpoint: `feat: finalize entry and device support policy`.

### Phase 16 — Accessibility and localization readiness

Closes: Gap I.

Order: audit semantics and strings; add VoiceOver labels/focus, Dynamic Type, Reduce Motion, contrast and text alternatives; extract localizable strings; define locale-aware ASR/TTS behavior without claiming unsupported languages.

Exit: automated accessibility/localization checks and manual VoiceOver/device matrix pass; speech-only information has a text equivalent; supported locales and fallback rules are documented.

Task record: `Refactoring/phase-16/TASKS.md`.

Recommended human checkpoint: `feat: add accessibility and localization readiness`.

### Phase 17 — Production fallback, privacy and legacy-server closure

Completes: remaining Gap G and Gap H acceptance, plus cross-gap release proof.

Order: refresh provider terms/quotas; run contract, abuse, privacy, spend, latency, installed-size, offline and degraded-provider journeys; enforce release composition; classify Mac server, MLX/Qwen, BiRefNet, Gemini, Tavily and direct ElevenLabs paths as retained-development, removed or explicitly deferred using two-source evidence.

Exit: every Gap A–J is closed or explicitly deferred with owner/reason; public build needs no Mac; no production secret or unsafe log exists; cloud quota exhaustion causes fallback and no unapproved charge; full server/gateway/iOS/CI/device gates pass; legacy removal decisions are recoverable and documented.

Task record: `Refactoring/phase-17/TASKS.md`.

Recommended human checkpoint: `chore: complete production gap closure and legacy disposition`.

### FINAL-T01 — Reconcile `APP_ARCHITECTURE.md` after the entire plan

This is the mandatory last task of the initiative. It may start only after Phases 0–17 and every accepted known-gap task are complete, deferred with a documented owner/reason, or explicitly removed from scope by the user. It must not run in parallel with implementation, cleanup, testing or another documentation task. Completing the Phase 8 documentation snapshot does not satisfy this task.

Checklist:

- [ ] Confirm `STATE.md` shows no active phase or gap task and all prior completion evidence is linked.
- [ ] Re-read `APP_ARCHITECTURE.md` from beginning to end instead of editing only sections remembered by the executor.
- [ ] Re-inventory the final iOS and server trees, targets, entry points, composition roots, packages, dependencies, tests, scripts, resources and runtime configuration.
- [ ] Compare every documented path, type, protocol, service, endpoint, persistence model, external integration and client/server contract with the final repository.
- [ ] Re-trace the principal runtime journeys: launch/navigation, scan and segmentation, AR placement, character generation, conversation/voice, saving/collection, server inference and every implemented fallback.
- [ ] Re-check the MVVM, GoF, SOLID, KISS, single-responsibility, dependency-direction and file-hotspot assessments against final code evidence.
- [ ] Recalculate the six quality scores using the same rubric and record evidence for each score; explain any dimension still below 8/10.
- [ ] Reconcile the known-gap register so each item is marked closed, accepted/deferred with owner and reason, or out of scope by explicit decision.
- [ ] Reconcile the dead-code statement with final analyzer reports, allowlists, runtime/dynamic-use evidence and the zero-confirmed-unused exit gate.
- [ ] Update clean-checkout setup, build, test, CI, configuration and secret-placeholder instructions so a human or AI can reproduce the final app without relying on stale knowledge.
- [ ] Update directory maps, dependency diagrams, data/contract descriptions, naming conventions, limitations, risks and replication checklist wherever the final implementation differs.
- [ ] Remove or clearly label historical statements that no longer describe current behavior; retain useful history only when it is explicitly identified as historical context.
- [ ] Cross-check `APP_ARCHITECTURE.md` against README, contributor instructions, API/contract documentation and the final phase/gap summaries. Resolve contradictions or record a blocker.
- [ ] Run every safe documentation validation command and manually verify that referenced paths, commands and symbols exist.
- [ ] Record a final plan-versus-reality gap review listing documentation changes, remaining unknowns and recommendations for future work.
- [ ] Recommend a human commit containing the final architecture reconciliation and related documentation only; do not stage or commit it.

Stop and clarification conditions:

- Stop if runtime behavior, product intent, supported platform scope, a public contract, persistence compatibility or the status of a known gap cannot be established from evidence.
- Mark `FINAL-T01` blocked in `STATE.md`, document the exact contradiction/question, ask the user, record the answer in `DECISIONS.md`, and resume this same task. Do not declare the initiative complete with an unresolved architecture-document contradiction.

Acceptance evidence:

- `APP_ARCHITECTURE.md` matches the final iOS and server implementation and all referenced paths/commands are verified;
- its architecture diagrams, runtime flows, scores, known gaps and replication checklist reflect the post-gap state;
- README and contributor/contract documentation do not contradict it;
- the final summary links the evidence used for the review and identifies any explicitly accepted uncertainty;
- repository status contains only intentional documentation changes awaiting the user's decision;
- the recommended commit message is `docs: reconcile final app architecture and replication guide`.

## 12. Pull-request and commit strategy

The following are **recommendations for the user/human maintainer**. The AI/executor prepares and verifies each checkpoint, then recommends the message; it never runs the commit itself. Every phase requires at least one user-created commit, and additional task-level commits are encouraged wherever the verified change is independently reviewable.

Recommended sequence/messages:

1. `baseline: capture current-main app state and architecture docs`
2. `test: add iOS and server characterization harnesses`
3. `refactor: extract shared object policies`
4. `refactor: split visual understanding adapters`
5. `refactor: split grounded conversation adapters`
6. `refactor: extract scan session coordinator`
7. `refactor: extract conversation and saving coordinators`
8. `refactor: isolate RealityKit character controller`
9. `refactor: decompose scan and collection presentation`
10. `refactor: modularize Python server`
11. `chore: remove verified dead code and unused resources in reviewed batches`
12. `chore: remove obsolete server scripts and dependency entries`
13. `chore: finish folder migration, docs and CI`
14. `fix: close safety and segmentation fallback gaps`
15. `feat: establish secure Cloudflare gateway boundary`
16. `feat: add cloud Qwen with on-device fallback`
17. `feat: add secure voice and Apple TTS fallback`
18. `feat: add cloud and on-device sticker cascade`
19. `feat: add collection search and filtering`
20. `feat: finalize entry and device support policy`
21. `feat: add accessibility and localization readiness`
22. `chore: complete production gap closure and legacy disposition`
23. `docs: reconcile final app architecture and replication guide`

Each recommended commit scope must compile and keep the relevant suite green before it is presented to the user. After the user creates it, verify its actual scope and rerun the required lightweight checks. Avoid a single “big bang” folder rewrite because it prevents useful review and makes regressions difficult to locate.

## 13. CI quality gates

Required before merging refactoring work:

1. Secret scan passes.
2. Swift formatting/lint policy passes if introduced; configure it narrowly rather than reformatting unrelated code in a behavioral PR.
3. iOS domain, feature and infrastructure unit tests pass.
4. Python unit, integration and contract tests pass in the dependency-light environment.
5. Shared contract fixtures pass in both languages.
6. Unsigned generic-device iOS build succeeds.
7. No new compiler warnings; existing warnings are tracked explicitly.
8. Changed pure-policy files meet branch-coverage target.
9. Architecture rule check/review confirms no forbidden platform imports in Domain.
10. Swift unused-code analysis has no unexplained findings; accepted dynamic-use findings match the reviewed allowlist.
11. Ruff/Vulture and Python dependency audits have no unexplained findings.
12. Newly unused imports, variables, unreachable blocks and orphan test helpers fail CI.
13. The periodic resource/config audit maps every bundled asset, USDZ/Core ML resource, plist key and documented environment variable to verified runtime/contract use or an approved exception.
14. For AR/audio/model changes, the pull request records required physical-device verification.

Nightly or manually triggered suites may include:

- Core ML model compilation and on-device segmentation performance;
- live local Mac VLM smoke test with non-private fixture images;
- live optional sticker backend test;
- UI journey tests on a supported simulator where possible;
- physical-device AR/ASR/Foundation Models checklist.

## 14. Performance budgets to protect practicality

Record baseline device/model before enforcing exact numbers. Initial proposed budgets:

- scan tap acknowledgement/visible scanning state: under 100 ms;
- warm SAM segmentation: target under 1.5 seconds on the minimum supported device;
- neutral character after placement: under 300 ms after placement resolution;
- cancellation/remove response: visually immediate, under 100 ms;
- cached/local safe chat response: target under 1 second;
- network/model waiting always has visible progress feedback;
- UI main-thread stalls: no continuous stall over 100 ms during scan rendering;
- unit suite: under 30 seconds locally excluding build;
- dependency-light server suite: under 15 seconds locally.

These are proposed guardrails, not claims about current performance. Measure current behavior and adjust with documented product approval rather than silently relaxing them.

## 15. Definition of done for the complete initiative

The initiative is complete only when:

- the baseline and final architecture are reproducible from Git;
- all Phase 0–17 exit gates pass;
- the scorecard in Section 3 has evidence for at least 8/10 in all six aspects;
- `ScanViewModel` is a presentation ViewModel rather than the application container;
- iOS and server safety/risk policies are deterministic and heavily tested;
- external APIs/models are replaceable with fakes in tests;
- the active AR implementation is unambiguous;
- the Python server has separated API, application, domain and adapter responsibilities;
- client/server contracts are tested from shared fixtures;
- zero confirmed-unused production symbols, properties, files, resources, configuration keys, endpoints, scripts or dependencies remain;
- every analyzer finding is removed, disproven with evidence, or documented as verified dynamic/contract use in the narrow allowlist;
- CI prevents regression of tests, builds, contracts, secrets and unused-code policy;
- every phase has a completed task checklist, evidence record, summary, plan-gap review and next-phase recommendation;
- execution records prove phases ran strictly in order and never overlapped;
- execution records prove at most one task was active at any time, with every pause/clarification/resume documented;
- every phase records at least one verified human-created commit;
- execution evidence confirms the AI/executor only recommended commit checkpoints/messages and never created commits itself;
- `APP_ARCHITECTURE.md`, README claims and runtime behavior agree;
- mandatory task `FINAL-T01` was completed only after all accepted implementation and known-gap work, with its evidence and final plan-gap review recorded;
- known gaps A–J are either closed with tests or explicitly accepted/deferred by product scope with an owner and reason;
- physical-device smoke tests pass for camera, AR, segmentation, ASR, TTS, Foundation Models, provider fallback and saving.

## 16. Stop conditions and escalation rules

A contributor must stop and request a decision when:

- `STATE.md` is missing, contradictory, stale or indicates another active phase/task;
- any task or phase appears to be executing in parallel with the intended active work;
- a prior phase lacks its completed exit gate, summary, gap review or sign-off;
- a phase is ready to close but has no verified human-created commit;
- commit scope created by the user materially differs from the recommended/verified checkpoint;
- the active task is blocked; later tasks must not be used as substitute work;
- the executor has material doubt about scope, intent, expected behavior or safe continuation;
- current behavior is ambiguous and no characterization test can establish intended behavior;
- refactoring would change a client/server contract;
- a legacy implementation appears to contain unique production behavior;
- a migration risks SwiftData compatibility or deletion of user image files;
- a test requires real child data or unredacted production logs;
- a proposed abstraction adds complexity without an actual boundary or test need;
- the physical-device result contradicts unit-test assumptions;
- a known-gap implementation expands public-network or data-handling scope;
- the accepted baseline working-tree content is unclear.

When stopped, mark `STATE.md`, the phase and the task as blocked; document the evidence, exact stopping point, working-tree state, options, compatibility impact and recommended decision; then ask the user. Do not run another task while awaiting the answer. After the answer, record it in `DECISIONS.md`, update the plan/task if necessary, revalidate repository state and baseline tests, document the resume, and continue the same task. Do not guess through destructive, privacy-sensitive, contract-breaking or intent-changing ambiguity.

## 17. First execution checklist

When implementation is authorized, begin in this order:

1. Create `Refactoring/STATE.md` and the Phase 0 execution records; verify the single-phase/single-task lock before expanding Phase 0 into bounded sequential task checklists.
2. Prepare and verify the intended current working tree, then recommend the required Phase 0 commit and exact commit message to the user; do not create it.
3. Complete the Phase 0 summary, gap review and Phase 1 recommendations.
4. Confirm Phase 0 is fully complete and inactive; only then update `STATE.md` and expand Phase 1 into reviewed sequential task checklists.
5. Create iOS test targets and server test package without moving production files.
6. Port every existing Python safety assertion into the structured suite.
7. Add Swift tests for normalization, risk, personality, object-card decoding and fact ranking.
8. Introduce constructor injection seams for `ScanViewModel` while retaining identical defaults.
9. Add scan cancellation/fallback and provider-cascade characterization tests.
10. Add shared client/server JSON fixtures.
11. Create the initial `DEAD_CODE_AUDIT.md` candidate inventory without deleting production behavior.
12. Re-run unsigned build and all tests.
13. Complete the Phase 1 summary and only then prepare Phase 2 domain extraction tasks.

This order is mandatory because it establishes a trustworthy safety net before the first meaningful refactor.
