# Kida — Complete App Architecture and Replication Guide

> Purpose: give a human or AI enough product, code, runtime, data, configuration, and operational context to understand and recreate the current Kida app without reverse-engineering the repository again.

## 1. Snapshot and source of truth

This guide describes the repository as reconciled through the **Phase 10 technical gate on 2026-09-09** on branch **`refactor`**. Phase 9 checkpoint `1f67cb2` is verified. Phase 10 adds a provider-disabled Cloudflare gateway/security foundation and awaits its human-created checkpoint. Gaps A/J are closed; Gaps G/H remain open for provider integration and production identity/durable-state proof. The separate initiative-final reconciliation remains required after every accepted known gap is closed, explicitly deferred with an owner/reason, or removed from scope.

- Repository: `/Users/dzikryaji/Documents/code/Swift/Kida`
- Authoritative branch: `refactor`, renamed by the maintainer from `current-main`
- Branch point: `ecd14bc` (`Update team members in README`), also `main` and `origin/main` at inspection time
- Accepted Phase 0 baseline: `ba775da78666f2a188afe15837d7bd2d67b43cb9` (`docs: add architecture and sequential TDD refactoring plan`), created by the human maintainer
- Verified Phase 0 execution checkpoint: `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49` (`chore: record phase 0 baseline verification`)
- Phase 1 checkpoint: `38118d9` (`test: establish client and server characterization harnesses`) verified
- Phase 2 checkpoint: `c8c9dce` (`refactor: extract deterministic domain policies`) verified
- Phase 3 checkpoint: `e2f21a9` (`refactor: split external service adapters`) verified
- Phase 4 checkpoint: `56ca018` (`refactor: extract scan workflow coordinators`) verified; the signed current source launched on an iPhone 26.6.1 and the user confirmed the complete physical scan/chat/save checklist passed
- Phase 5 checkpoint: `dbf5da0` (`refactor: simplify AR and presentation structure`) verified; server, complete iOS, unsigned-build, and physical-device gates passed
- Phase 6 checkpoint: `9c0cde9` (`refactor: modularize Python server`) verified
- Phase 7 checkpoint: `8c2d57a` (`refactor: remove confirmed unused code and resources`) verified
- Phase 8 checkpoint: `f3ae3ab` (`chore: finish folder migration, docs and CI`) and hosted Quality run `34298268174` verified
- Phase 9 checkpoint: `1f67cb2` (`fix: close safety and segmentation fallback gaps`) verified
- Phase 10 technical gate: provider-disabled Worker contracts, request/identity/spend/logging boundaries, 28 Worker tests, zero npm audit vulnerabilities, 197 Python tests at 87% branch-aware package coverage, 151 Swift tests, two UI tests, and unsigned Debug/Release builds passed; human checkpoint pending
- Xcode used to verify the app: Xcode 26.6, build 17F113
- Verification: unsigned Debug build for a generic iOS device succeeded with the iPhoneOS 26.5 SDK
- Important provenance: the initial audit observed pre-existing uncommitted app changes. Before the accepted baseline was created, the user directed that unrelated app changes be restored. Commit `ba775da` adds only this guide and `REFACTORING_TDD_PLAN.md`; its production source tree therefore matches parent `ecd14bc`. Claims originating from the earlier live-tree audit must be reverified against this reproducible baseline during characterization and the mandatory final architecture reconciliation.

The code is the final authority when this document and implementation differ. `README.md`, `INTEGRATION_NOTES.md`, `TESTING.md`, `Server/README.md`, and `CONTRIBUTING.md` were reconciled with this Phase 8 snapshot.

## 2. Product definition

Kida is a child-oriented iOS augmented-reality app that makes a real-world object appear alive.

The child frames an object in the center camera guide and taps to scan. Kida segments the object, places a billboarded 3D face near it, identifies it with a vision-language model, assigns a safe character personality, and lets the child ask questions by typing or speaking. Answers appear in an AR speech bubble and are spoken with a stable character voice. A scan can be saved to a persistent collection as its original photo and, when the Mac sticker service is available, a transparent die-cut sticker.

Core product promises:

1. Point the camera at an everyday object.
2. Turn it into one of five character archetypes.
3. Ask it short, kid-safe, object-grounded questions.
4. Hear and read its response while its face changes expression.
5. Save the discovery to a visual collection.

The app currently targets English. Typed input and visible bubble text provide alternatives to speech input/output, but the project has no localization catalog or localized content pipeline.

## 3. System architecture at a glance

```mermaid
flowchart LR
    Child[Child] --> UI[SwiftUI views]
    UI --> VM[ScanViewModel presentation adapter]
    VM --> FLOW[Scan / conversation / save coordinators]
    FLOW --> SCENE[CharacterSceneController]
    SCENE --> AR[ARKit + RealityKit]
    FLOW --> SEG[SAM 2 → Vision fallback]
    FLOW --> VLM[Visual-understanding cascade]
    VLM --> MAC[Optional Mac Python server]
    VLM --> GEMINI[Gemini REST fallback]
    MAC --> MLX[MLX VLM / heuristic card]
    MAC --> RAG[Local facts + optional Tavily]
    FLOW --> AFM[Apple Foundation Models]
    AFM --> RAG
    FLOW --> TTS[ElevenLabs REST + AVAudioPlayer]
    UI --> ASR[Apple Speech + AVAudioEngine]
    FLOW --> DATA[SwiftData + image files]
    MAC --> STICKER[BiRefNet sticker service]
    STICKER --> DATA
    FLOW -. not connected in Phase 10 .-> CF[Provider-disabled Cloudflare gateway]
    CF --> CLOSED[Identity + budget guards fail closed]
```

Architecturally, this is a single iOS application target, an optional independently run Mac/Python companion service, and an isolated Cloudflare Worker project. The Worker is tested but not deployed or connected to iOS; it has no provider/storage/secret binding. There is no user account system, sync service, analytics backend, or remote database.

## 4. Technology stack

| Area | Technology | Current use |
|---|---|---|
| Language | Swift 5 language mode | Entire iOS client |
| UI | SwiftUI | App lifecycle, navigation, scan overlays, chat controls, collection |
| State | `ObservableObject`/Combine and Observation | `ScanViewModel` uses `@Published`; `CollectionViewModel` uses `@Observable` |
| Persistence | SwiftData | `ScannedItem` metadata |
| Files | Foundation `FileManager` | Raw JPEG/PNG and segmented sticker PNG in Documents/ScannedImages |
| AR | ARKit + RealityKit | Camera session, raycasts, anchors, 3D face/accessories/bubbles |
| On-device segmentation | Core ML SAM 2.1 Small | Tap-conditioned mask, bounding box, centroid |
| Alternate segmentation | Vision foreground instance masks | Production fallback when SAM returns nil; directly selectable only by a Debug physical-test argument |
| On-device language model | Apple Foundation Models | Grounded object chat on iOS 26+ |
| Cloud vision fallback | Gemini Generate Content REST API | Image-to-structured object card |
| Local vision | Python server + MLX VLM | Qwen3-VL default, with FastVLM and SmolVLM launcher variants |
| Retrieval | Static JSON/Swift facts + optional Tavily | Scan-time facts and question-time tool retrieval |
| Speech recognition | Speech + AVFoundation | Live English speech-to-text |
| Speech synthesis | ElevenLabs REST API | Stable per-object voice; MP3 playback through `AVAudioPlayer` |
| Sticker generation | BiRefNet through rembg/ONNX or PyTorch | Optional Mac endpoint, transparent cutout + white outline |
| Assets | USDZ + asset catalogs | Face parts, accessories, app icon, and splash image |
| Build/test | Xcode project, filesystem-synchronized groups, Swift Testing, XCTest/XCUITest, GitHub Actions | `Kida`, `KidaTests`, and `KidaUITests`; no package manager dependencies; complete scheme plus unsigned Debug/Release CI |
| Server | Python 3 package + standard HTTP server | `kida_server` contains API, services, domain, adapters, configuration, composition, and safe diagnostics; `ThreadingHTTPServer` remains the transport |
| Server tests | pytest, pytest-cov, Ruff + shared JSON fixtures | 197 pure, adapter, contract, composition, and patched ephemeral-loopback API cases; 80% branch-coverage floor and correctness lint; optional ML/sticker packages are not required |
| Cloudflare gateway | TypeScript ES modules + Web APIs + Wrangler | Provider-neutral contract, transport, identity/usage ports, stable errors, safe event schema, provider-disabled composition; no live deployment/bindings |
| Gateway tests | Vitest + `@cloudflare/vitest-plugin` + Miniflare | 28 local Workers-runtime cases in six files, strict/no-unused type-check, npm audit, and local/preview/production dry bundles |

There are no Swift Package Manager packages, CocoaPods, or Carthage dependencies. The Swift target uses Apple frameworks and direct HTTP calls to external APIs.

## 5. Build and platform configuration

The tracked project is named `kida.xcodeproj` in Git; on the default case-insensitive macOS filesystem it appears as `Kida.xcodeproj`. Use the existing project rather than creating a second case-variant.

Key build settings:

- Targets: `Kida`, `KidaTests`, and `KidaUITests`; generated scheme: `Kida`
- Product: iOS application
- Bundle identifier: `com.dzikryaji.kida2`
- Marketing/build version: `1.0` / `1`
- Deployment target: iOS 26.5
- Device families: iPhone and iPad
- UI: portrait-only, light color scheme, full-screen request
- Swift language version: 5.0
- Default actor isolation: `MainActor`
- Approachable concurrency and upcoming member-import visibility enabled
- App `Info.plist`: `Supporting/Info.plist`; automatic plist generation is disabled
- Debug and Release both inherit `Supporting/Secrets.xcconfig`
- Source/resource membership: `PBXFileSystemSynchronizedRootGroup` for `Kida/`, so files placed under that directory automatically participate unless excluded
- Signing team currently stored in project settings; a replicator should select their own Apple Developer team

Reproducible compile check:

```sh
xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Debug \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/KidaDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Real AR, camera, microphone, Apple Foundation Models, local-network access, and practical performance must be validated on a compatible physical device. A simulator is insufficient for the complete experience.

## 6. Repository map and ownership

```text
Kida/
├── App/                           Entry, root navigation, UI-smoke composition, dependency graph
├── Domain/
│   ├── Models/                    Object card, persona, chat, segmentation, persistence models
│   ├── Policy/                    Pure label, risk, personality, persona and safety policy
│   └── Ports/                     Grounded chat, scanned-item, synthesis and playback contracts
├── Features/
│   ├── Scan/                      View/ViewModel/state, scan/chat/save coordinators and components
│   └── Collection/                Scene, view, ViewModel and focused components
├── Infrastructure/
│   ├── AR/                        RealityKit bridge, placement, scene and focused factories
│   ├── Audio/                     ElevenLabs, Apple ASR, voice coordination and playback
│   ├── Conversation/              Apple grounded chat, response validation and fact tool
│   ├── Diagnostics/               Bounded AI debug logging
│   ├── Image/                     Captured-image and JPEG adapters
│   ├── Intelligence/              Mac/Gemini provider cascade, facts and configuration
│   ├── Networking/                Typed URLSession transport
│   ├── Persistence/               SwiftData and filesystem adapters
│   ├── Segmentation/              SAM 2, optional hybrid policy and Vision implementation
│   └── Sticker/                   Optional Mac sticker HTTP client
└── Resources/
    ├── Assets.xcassets            App icon, splash and accent color
    ├── ARModels/*.usdz            Face parts and personality accessories
    └── CoreMLModels/SAM2_*.mlpackage  Three-stage Core ML SAM 2 models

Server/
├── kida_vlm_server.py             15-line compatibility alias and executable CLI
├── mlx_vlm_runner.py              Compatibility MLX CLI and re-exports
├── kida_config.py, kida_policy.py Compatibility imports for established callers
├── fact_retrieval.py, local_fact_store.py, tavily_fact_retriever.py
│                                    Compatibility retrieval imports
├── fastvlm_subprocess.py, heuristic_card_provider.py
│                                    Compatibility VLM imports
├── sticker_adapter.py, sticker_cache.py, sticker_service.py
│                                    Compatibility sticker imports
├── kida_server/
│   ├── app.py                      Concrete composition, startup, CLI compatibility exports
│   ├── config.py                   Environment and CLI configuration
│   ├── observability.py            Allowlisted structured stderr diagnostics
│   ├── api/
│   │   ├── application.py          Route/auth/schema/service dispatch and error mapping
│   │   ├── handler.py              Dependency-light HTTP read/write transport only
│   │   ├── auth.py, routes.py      Pure auth and exact route table
│   │   └── schemas.py              Pure request decoding and response construction
│   ├── services/                   Understanding, question retrieval, facts, sticker/warm-up
│   ├── domain/                     Object-card, personality, risk/safety and retrieval policy
│   └── adapters/                   VLM, MLX, heuristic, facts, Tavily and sticker implementations
├── object_facts.json              Server-side curated facts
├── tests/                         pytest unit, boundary, adapter, HTTP and shared-contract suites
├── requirements-dev.txt           pytest, coverage and Ruff gate dependencies
├── run_*_server.sh                Qwen/FastVLM/SmolVLM launch profiles
└── requirements-*.txt             Optional ML/sticker dependency sets

Supporting/
├── Info.plist                     Permissions and injected runtime configuration
├── Secrets.example.xcconfig       Safe setup template
└── Secrets.xcconfig               Local secret values; intentionally gitignored

KidaTests/                         App/Domain/Features/Infrastructure/Contract/TestSupport mirror
KidaUITests/                       Permission-independent launch/navigation smoke journeys
Contracts/Fixtures/                Fictional shared client/server JSON contracts
Contracts/contract-version.json    Authoritative cross-runtime contract version metadata
Cloudflare/
├── src/                            Contract, transport, identity/usage ports, errors, safe events, composition
├── test/                           Workers-runtime boundary/security tests and test-only quota fake
├── wrangler.jsonc                  Binding-free local/preview/production configuration
├── SECURITY.md                     App Attest, spend and privacy policy
├── DEPLOYMENT.md                   Dry validation, authorization and rollback runbook
└── package.json/package-lock.json  Locked test/build toolchain; no runtime dependency
.github/workflows/quality.yml      Server/repository and complete iOS CI gates
Tools/                             Tracked-secret and simulator-selection tools with unit tests
docs/                              Static promotional webpage/assets
README.md                          Current product, architecture and setup overview
INTEGRATION_NOTES.md               Current client/server composition and fallback truth
TESTING.md                         Reproducible complete verification gate
CONTRIBUTING.md                    TDD, ownership, safety and human-commit rules
Refactoring/                       Sequential plan state, evidence, audits and summaries
```

### Dependency direction and pattern use

```mermaid
flowchart TD
    APP[App composition/lifecycle] --> FEATURE[Feature presentation + coordinators]
    APP --> INFRA[Infrastructure adapters]
    FEATURE --> DOMAIN[Domain models, policy + ports]
    INFRA --> DOMAIN
    SERVERAPP[Server composition] --> API[HTTP API]
    SERVERAPP --> ADAPTERS[Server adapters]
    API --> SERVICES[Application services]
    SERVICES --> SERVERDOMAIN[Server domain + protocols]
    ADAPTERS --> SERVERDOMAIN
    WORKER[Cloudflare composition] --> GATEWAY[Gateway transport]
    GATEWAY --> CONTRACTS[Shared contracts]
    GATEWAY --> SECURITY[Identity + usage ports]
    GATEWAY --> PROVIDER[Provider port: disabled]
```

The Swift client is one compilation module, so folders do not mechanically prohibit a reversed dependency. The enforceable boundary is construction in `AppDependencies`, capability-specific protocols, opaque AR/image references, fake-backed tests, and review/CI rules. The Python package has import-level API/service/domain/adapter ownership and no package-to-legacy dependency. The Worker uses constructor-injected identity, usage, logging and provider ports; `index.ts` is a fail-closed composition root.

This is pragmatic MVVM plus ports/adapters. GoF patterns appear only at actual change seams: Strategy for visual/segmentation providers, Adapter for Apple/cloud/server APIs, Repository for SwiftData/files, Factory for RealityKit entities, and Coordinator/Facade for multi-step workflows. There is no framework added merely to claim a pattern.

## 7. App lifecycle and navigation

`KidaApp` creates the production `AppDependencies` composition once, creates a `WindowGroup`, forces light mode, and installs one SwiftData model container for `ScannedItem`.

`RootView` owns a three-state state machine:

1. `splash`: show `SplashScreen` for two seconds.
2. `onboarding`: shown after the splash on every current launch; no completion value is persisted.
3. `main`: create `ContentView` with the environment `ModelContext`.

`RootView` owns one long-lived injected `ScanViewModel`; `ContentView` observes it and presents two tabs: Scan and Collection. The initial selected tab is currently **Collection**, not Scan. The tab bar hides while a scan is running, an AR object is placed, or collection detail is open.

The collection search and filter buttons are visually present but have empty actions. No dormant repository/view-model search API remains; Gap D must add the behavior test-first from the UI intent through persistence.

## 8. Scan-to-character runtime flow

```mermaid
sequenceDiagram
    participant U as Child
    participant V as ScanView/ARView
    participant VM as ScanViewModel
    participant C as Scan coordinators
    participant S as SAM2
    participant A as CharacterSceneController
    participant I as VLM cascade
    participant P as Persona policy
    participant T as ElevenLabs

    U->>V: Frame object and tap
    V->>VM: Center point + opaque frame/AR references
    VM->>C: Start typed scan session
    C->>S: Segment at normalized center point
    S-->>C: Mask stats / nil
    C->>A: Place at mask centroid or center fallback
    A-->>VM: Opaque scene ID
    VM->>A: Neutral face + thinking bubbles
    C->>I: Whole-frame JPEG + center focus hint
    I-->>C: ObjectIntelligenceCard + facts
    C->>P: Deterministic persona/risk mapping
    C-->>VM: Resolved character
    VM->>A: Accessory + expression + greeting bubble
    VM->>T: Prepare greeting speech
    T-->>U: Character voice
```

Detailed behavior:

1. `ARViewContainer` starts `ARWorldTrackingConfiguration`, detects vertical planes, and enables scene reconstruction mesh when supported.
2. The visible center guide is the target. Any allowed tap starts a scan, but the tap location itself is ignored; the exact center of the AR view is passed to the view model.
3. `ScanViewModel` forwards opaque `PixelBufferReference` and `ARViewReference` values. `CoreImageScanFrameCapturer` immediately captures the current frame as `CapturedImagePayload`, and the same payload is reused during asynchronous segmentation and saving.
4. `SAMAnchorMath` converts the screen point to bottom-left-origin normalized image coordinates.
5. The default injected segmenter is `HybridObjectSegmenter`. It asks `SAM2ObjectSegmenter` first; SAM runs three bundled Core ML models and derives normalized bounds, centroid and area from the highest-scoring mask. If SAM returns nil, the hybrid asks `VisionObjectSegmenter` once with the same pixel buffer, target point and preview choice.
6. If segmentation fails, placement falls back to the center guide. If it succeeds, the mask centroid becomes the placement screen point.
7. `CharacterSceneController`, through `ScanPlacementCoordinator` and `ARPlacementService`, tries existing vertical plane geometry, then an estimated vertical plane, then places an anchor 0.3 meters along the camera ray. The ViewModel receives only an opaque `CharacterSceneID`.
8. A neutral face appears immediately. Word-by-word thinking bubbles hide VLM latency.
9. The whole camera frame is sent for visual understanding with a fixed normalized center focus region. The segmentation crop is not sent to the VLM.
10. The resolved persona swaps in a personality accessory and one of three face expressions, presents a greeting, and requests speech.

Concurrency/race control is deliberate. `ScanViewState` derives scan/understanding/reply/save eligibility; `ScanSessionCoordinator` owns the active identity, registered child tasks, cancellation, and stale-result rejection. `CharacterSceneController` independently rejects stale face replacement and owns entity cleanup. Prepared TTS also carries a generation number so stale audio is ignored.

### Segmentation nuance

Production `AppDependencies` composes `HybridObjectSegmenter`. SAM success skips Vision; SAM nil invokes Vision exactly once; cancellation before work or after SAM prevents stale output and fallback work. If both adapters return nil, `ScanFrameProcessor` keeps the center guide placement.

`VisionObjectSegmenter` uses `VNGenerateForegroundInstanceMaskRequest`, scores instances by target proximity/area, and can generate a tinted preview. The live scan requests `includePreview: false` for speed. Debug builds accept `-kida-force-vision-segmentation` solely for repeatable physical verification; Release ignores this seam and always uses the hybrid.

## 9. AR character system

The live path uses `CharacterSceneController` with three injected, focused collaborators. `CharacterContainerFactory` creates the billboarded `kida.character` container and its named `face` and `bubble` attachment graph. `CharacterFaceFactory` owns face assembly, expressions, blinking, cache/preload and accessories. `CharacterBubbleFactory` owns bubble mesh, material, text layout and visual animation. The controller retains anchors, scene identity, replacement generations, timing, attachment and cleanup.

One placement anchor owns one entity named `kida.character`; that entity alone has `BillboardComponent`, so the face and bubble continuously face the camera. The replaceable children remain named `face` and `bubble`. The base face is assembled asynchronously from `eyes.usdz`, a mirrored pair of `eyebrow.usdz`, and `mouth.usdz`. It is cached/prewarmed. Expressions transform the mouth, eyebrows and eye separation. Blinking runs in cancellable per-face tasks.

Personality-to-asset contract:

| Semantic kind | AR enum | USDZ accessory | Typical role |
|---|---|---|---|
| `boss` | `.boss` | `round-glasses.usdz` | Authority/status/important tools |
| `cool` | `.cool` | `square-glasses.usdz` | Play/sport/style/entertainment |
| `fancy` | `.fancy` | `bowtie.usdz` | Formal/decorative/special objects |
| `caregiver` | `.caregiver` | `ribbon.usdz` | Soft/comforting/nurturing objects |
| `cautious` | `.cautious` | `safety-hat.usdz` | Validated high-risk objects |

The rich `Emotion` model contains nine values, but `ObjectPersonality.swift` collapses the live AR output to happy, sad or angry. The VLM prompt is also restricted to those three. Bubble text is a RealityKit text mesh placed on a generated rounded visual with animated opacity/position.

The former `CharacterEntityFactory`, `FaceEntityFactory`, and `BubbleEntityFactory` files were removed after reference/build evidence, focused visual contracts, full tests, and current-source physical AR validation proved the canonical path preserves behavior.

## 10. Object understanding and persona generation

### Structured contract

`ObjectIntelligenceCard` is the key boundary between vision and character logic. It includes:

- normalized object label, confidence and visual summary;
- optional child description and function;
- colors, material, shape, brand and readable text;
- likely uses and safety notes;
- independent `riskLevel`, `riskReason` and uncertainty;
- suggested personality, emotion, voice gender and voice family;
- sanitized character name.

Decoding is intentionally lenient. Missing identity fields reduce confidence, unknown enums degrade to `nil`, and names/text are length-, character-, prompt-injection-, and unsafe-word filtered.

### Provider cascade

`CascadingVisualUnderstandingProvider` tries providers in this exact order:

1. `MacVLMClient` when `VLMServerURL` is valid.
2. `GeminiClient` when `GeminiAPIKey` is valid.

Unavailable providers are skipped; a failed Mac request falls through to Gemini. If all visual providers fail, scan creation continues with label `object` plus local generic facts.

The client normalizes and resizes the full image to a maximum edge of 896 pixels at JPEG quality 0.76 for object understanding. The Mac request includes detector hints and the fixed guide box. Gemini receives the same image plus a strict JSON prompt and uses temperature 0.15.

### Persona policy

`FoundationPersonaGenerator` is now a thin compatibility facade over `AppleGroundedChatService` for conversation. Scan-time persona creation delegates deterministic construction directly to `PersonaPolicy`; it does not ask the Apple model to invent a scan persona. The policy:

1. normalizes the label;
2. resolves risk locally from label plus visible evidence;
3. maps the object to one of five personality kinds;
4. forces only validated high risk to cautious/angry/careful;
5. chooses or sanitizes a character name;
6. locks a stable gender/family/emotion voice identity;
7. composes a short greeting and fact list.

Strong local taxonomy matches may override a lazy VLM personality. Contextual risk does not automatically make a character cautious. This separation prevents ordinary items such as forks, cables or unlit candles from being treated like active hazards.

## 11. Conversation, grounding and safety

Typed questions go from `ScanView` to the `ScanViewModel` intent, which delegates history, duplicate protection, cancellation, and response generation to `ConversationCoordinator`. Spoken questions are transcribed into the same text path.

On iOS 26+, normal answers use `LanguageModelSession` from Apple Foundation Models and a generated structured schema. The prompt includes the object card, persona, retrieved facts, and the last four chat turns. Answers are limited to short child-friendly speech and must declare grounding plus used facts.

The model may call `searchObjectFacts` once when supplied context is insufficient. The tool resolves in this order:

1. answer directly from relevant object-card fields;
2. reuse the per-answer audit cache;
3. call the Mac `/object/retrieve` endpoint;
4. fall back to the in-app `ObjectFactStore`.

Responses are rejected or repaired if they are unsafe, ungrounded, cite unsupported facts, exceed constraints, or fail structured decoding. When Apple Foundation Models is unavailable or the pipeline fails, the app returns a deterministic “not sure” deflection rather than fabricating an answer.

Safety has multiple layers:

- hard Swift topic filters for violence, profanity, sexual content, substances, privacy and adult/political topics;
- deterministic object-safety responses for contextual/high-risk questions;
- local risk classification that requires visible active-hazard evidence for some high-risk upgrades;
- VLM output sanitization before it enters grounding;
- grounding/citation overlap checks after generation;
- server-side card, fact and search-query sanitization;
- dangerous objects skip optional Tavily enrichment at scan time.

Server retrieval uses two independently named policies: `is_safe_fact_snippet` retains the minimum-length/content rules for returned facts, while `is_safe_search_question` accepts concise safe child questions such as “What can it hold?” and still blocks unsafe, shopping, URL and currency content before retrieval transport runs.

This is a prototype safety policy, not a substitute for a formal child-safety, privacy, red-team, and legal review before public distribution.

## 12. Speech pipeline

`SpeechRecognitionService` owns `SFSpeechRecognizer`, `AVAudioEngine`, recognition request/task, permission flow, transcript callbacks and audio-session cleanup. The UI starts listening, streams the best transcript into the text field, stops, and automatically sends the final transcript. Microphone or speech denial disables this interaction; typed questions remain available.

`ObjectVoice` coordinates two injected application ports. `ElevenLabsVoiceService` calls `https://api.elevenlabs.io/v1/text-to-speech/{voiceID}` with model `eleven_multilingual_v2`. It chooses a concrete voice from the scan-locked gender and initial emotion. Later chat emotions change the face/performance direction but not the character's identity. Each preferred voice has a free-tier-safe fallback. Voice family changes stability and similarity settings.

Returned MP3 bytes pass to `AVAudioPlaybackService` and play through `AVAudioPlayer` with a spoken-audio playback session that ducks other audio. With no valid ElevenLabs key, speech is a silent no-op. The README mentions `AVSpeechSynthesizer` fallback, but the current `ObjectVoice` implementation does not provide one.

## 13. Persistence and collection

SwiftData stores only metadata:

```text
ScannedItem
├── id: UUID (unique)
├── imagePath: String?
├── imageSegmentedPath: String?
├── itemDescription: String
├── objectName: String
└── date: Date
```

Image bytes are stored separately under the app's Documents directory in `ScannedImages/`. `FileImageRepository` detects JPEG, PNG, GIF and HEIC signatures for file extensions, saves UUID filenames, and supports load/delete/replace. `SwiftDataScannedItemRepository` coordinates file operations with SwiftData CRUD.

`CollectionSavingUseCase` builds the display name from the normalized object label, builds a description from greeting/facts/visual summary, requests or reuses a sticker, inserts through `ScannedItemStoring`, and reports a typed result. `ScanView` supplies the environment `ModelContext` adapter; the ViewModel removes the live AR object only after successful persistence. A failed sticker does not fail the save: the raw photo is still persisted and becomes the UI fallback.

The collection is newest-first in a two-column grid. Detail supports original/sticker comparison. Long-press deletion removes both files and the SwiftData row.

### Sticker nuance

The current iOS `StickerService` only calls the configured Mac `/object/sticker` endpoint. Although SAM/Vision on-device segmentation exists elsewhere in the app and comments describe an offline fallback, that cutout path is explicitly not wired. `targetBox` and `focusPoint` are accepted but unused. Without a reachable configured Mac sticker backend, `makeSticker` returns `nil` and the collection saves the raw image only.

## 14. Mac companion server

`Server/kida_vlm_server.py` is a 15-line compatibility module alias and CLI. The implementation lives in the `kida_server` package; `kida_server.app` composes a `ThreadingHTTPServer` and exposes:

| Method/path | Authentication | Purpose |
|---|---|---|
| `GET /health` | none | VLM/fact/Tavily/sticker readiness |
| `POST /object/understand` | bearer or `X-Kida-Token` when configured | Image + focus hint → sanitized card, facts, questions |
| `POST /object/retrieve` | same | Question-time local/Tavily facts |
| `POST /object/sticker` | same | BiRefNet transparent outlined PNG |

The base server can start with the Python standard library. Dependency direction is enforced as API → application services → domain, while `app.py` alone selects concrete adapters. The package has no internal dependency cycle and imports no legacy top-level facade. `api/handler.py` only adapts HTTP input/output and emits query-free safe request metadata; auth, route matching, schemas, application dispatch, domain policy, integrations, and startup have distinct owners.

Object understanding follows this sequence:

1. decode the base64 image and detector hint;
2. `FastVLMSubprocessAdapter` writes temporary image/prompt files and executes `KIDA_FASTVLM_COMMAND` when configured;
3. otherwise, or on VLM failure, `HeuristicCardProvider` creates a fallback card;
4. `HeuristicCardProvider` sanitizes label, character, risk, personality, voice and arrays;
5. `FactRetrievalService` obtains curated facts from `LocalFactStore`;
6. optionally merge filtered Tavily results from `TavilyFactRetriever` for safe objects;
7. return camelCase JSON matching Swift `Codable` models.

`kida_server.adapters.mlx_runner` adapts `mlx_vlm.generate`, resizes/exif-normalizes input, handles CLI-version flag differences, and prints one object card; dependency-light extraction/sanitation is in `mlx_output`. The top-level `mlx_vlm_runner.py` preserves the executable/import contract. The default launcher uses `mlx-community/Qwen3-VL-4B-Instruct-3bit`; alternate scripts configure Apple FastVLM or SmolVLM.

`StickerAdapter` lazily loads `kida_server.adapters.sticker_backend`, so importing the base server never imports PyTorch, transformers, rembg, ONNX runtime, Pillow, or MLX. The backend auto-selects PyTorch BiRefNet when available, otherwise rembg/ONNX; it downsizes, creates alpha, adds a white dilated outline and tight-crops. `StickerResultCache` owns the thread-safe 64-entry in-memory SHA-256 LRU. `StickerGenerationService` owns availability mapping, generation metadata, synchronized warm-up state, timing, and background lifecycle; the composition root supplies the actual thread starter.

Operational diagnostics are single-line allowlisted JSON. They may contain controlled event/component/provider names, method, query-free path, status, exception type, and rounded duration. They must never contain request bodies, image/base64 content, headers, tokens, API keys, child questions, model output, remote response bodies, exception messages, or environment-provided model paths. Startup text and the MLX subprocess JSON protocol intentionally remain on stdout.

## 15. Configuration and secrets

Copy the safe template, then edit the ignored file:

```sh
cp Supporting/Secrets.example.xcconfig Supporting/Secrets.xcconfig
```

Client variables:

| Variable | Required for | Behavior when absent |
|---|---|---|
| `GEMINI_API_KEY` | Cloud image understanding | Gemini provider skipped |
| `GEMINI_MODEL_ID` | Gemini model override | Defaults to `gemini-2.5-flash` in code |
| `ELEVENLABS_API_KEY` | Spoken character audio | Silent TTS |
| `VLM_SERVER_URL` | Mac vision/retrieval/sticker | Mac provider and sticker skipped |
| `VLM_SERVER_TOKEN` | Mac endpoint auth | No bearer header if empty |
| `VLM_SERVER_TIMEOUT` | Mac calls | Code defaults to 15 seconds; sticker uses at least 30 |

For `.xcconfig` HTTP URLs, use `http:/$()/HOST:PORT`; plain `//` starts a comment.

Server variables include `KIDA_VLM_HOST`, `KIDA_VLM_PORT`, `KIDA_VLM_SERVER_TOKEN`, `KIDA_FASTVLM_COMMAND`, `KIDA_FASTVLM_TIMEOUT`, `KIDA_MLX_VLM_MODEL`, `KIDA_MLX_PYTHON`, `KIDA_VLM_SOURCE`, Tavily variables, and sticker backend/model/provider/warm-up variables. The launch script can load Tavily values from `Server/.env*`, `Server/secrets.env`, or `Supporting/Secrets.xcconfig`.

Required usage-description keys are present for camera, microphone, speech recognition and local network. Local-network HTTP is allowed through `NSAllowsArbitraryLoadsInLocalNetworking`.

Security reality: Gemini and ElevenLabs keys are expanded into the app bundle and can be extracted. Restrict quotas/API scope and proxy production traffic before public release. The local server is plain HTTP by default and bearer-token authentication is optional; use a trusted LAN for development or TLS/reverse-proxy protection beyond it. Never commit `Supporting/Secrets.xcconfig` or server `.env` files.

## 16. Naming and code conventions

- Product/user-facing name: **Kida**.
- Swift types and files use UpperCamelCase; members use lowerCamelCase.
- Top-level client ownership is `App`, `Domain`, `Features`, `Infrastructure`, and `Resources`. New external/platform adapters belong under a named `Infrastructure` capability; deterministic business rules and narrow contracts belong under `Domain`; presentation and application coordination stay with the owning feature.
- Capability protocols use `-ing`/`-Providing`/`-Servicing`: `ObjectSegmenting`, `PersonaGenerating`, `VisualUnderstandingProviding`, `ARPlacementServicing`.
- Implementations use descriptive technology prefixes: `SAM2ObjectSegmenter`, `VisionObjectSegmenter`, `MacVLMClient`, `GeminiClient`.
- Server code uses Python snake_case; HTTP JSON uses Swift-friendly camelCase.
- Server environment variables use uppercase `KIDA_...`; client build variables use uppercase names mapped into Pascal/camel Info.plist keys.
- RealityKit lookup names are stable string contracts (`kida.character`, `face`, `bubble`, named face parts). Treat changes as migrations.
- Historical casing remains inconsistent in comments/project metadata (`kida`, `Kida`). Avoid adding another target/project or directory that differs only by case.
- AR factory names describe one responsibility: `CharacterContainerFactory`, `CharacterFaceFactory`, and `CharacterBubbleFactory`. `CharacterSceneController` is the only production scene lifecycle owner.

### Architecture quality assessment

| Aspect | Phase 10 score | Assessment |
|---|---:|---|
| Product architecture | 9.6/10 | Existing named workflows now have a separate provider-neutral gateway boundary; production providers, Apple verification and durable state remain explicit later-phase work. |
| Folder organization | 9.7/10 | Physical folders now describe capability ownership directly and tests mirror them. |
| MVVM adherence | 9.1/10 | iOS views/ViewModels/coordinators remain unchanged; remote infrastructure was added outside presentation with no UI/provider leakage. |
| SOLID adherence | 9.7/10 | Worker identity, usage, logging and dispatch are narrow injected ports; transport and schema concerns are separated and fail-closed fakes prove substitution. |
| Readability | 9.6/10 | Worker production files stay below 200 lines, tests mirror responsibilities, and security/deployment contracts are explicit. Existing Swift hotspots remain monitored. |
| Prototype practicality | 9.6/10 | Local Worker tests need no account/credentials/network inference, the runtime has no application dependency, and existing iOS/Python paths are untouched. |

KISS and single responsibility are healthy, not absolute. No file owns the entire app. No Phase 10 production Worker file exceeds 190 lines or combines provider implementation with transport/security policy. The largest existing Swift files stay within one provider, AR factory, segmentation implementation, safety-policy family, or presentation boundary; `AppleGroundedChatService` and `ScanViewModel` remain first split candidates if independent change reasons emerge. Full historical hotspot evidence is in `Refactoring/phase-08/SCORECARD.md` and `Refactoring/phase-08/OWNERSHIP_AUDIT.md`; Phase 10 evidence records the gateway audit.

## 17. Replication procedure from zero

To reproduce behavior rather than merely copy screens:

1. Create an iOS SwiftUI app with a SwiftData container and iOS 26.5+ target.
2. Recreate the current app state sequence: timed splash → onboarding on every launch → two-tab main UI. Persisting onboarding is a known product gap, not current behavior.
3. Define the data contracts first: detection, segmentation, object card, persona, chat response/message and `ScannedItem`.
4. Add the three SAM 2 Core ML packages and implement exact coordinate conventions (screen top-left, mask/image bottom-left).
5. Build an `ARView` bridge, vertical-plane world tracking, center-guide scan trigger, centroid raycast and 0.3 m ray fallback.
6. Recreate the RealityKit entity graph and preserve USDZ asset names, scales and offsets.
7. Implement the object-understanding protocol and Mac-first/Gemini-second cascade with identical structured JSON.
8. Implement label normalization, risk resolution and five-way personality mapping locally; never delegate final safety policy entirely to a VLM.
9. Add Apple Foundation Models structured grounded chat, the fact-search tool, validation, hard guardrails and deterministic fallback.
10. Add controlled ASR start/stop/final-send behavior and stable per-scan ElevenLabs voice playback.
11. Add SwiftData metadata plus Documents-file image storage and coordinated deletion.
12. Build the optional Python server, preserving its three POST contracts, auth, sanitization, curated facts and heuristic fallback.
13. Recreate the provider-disabled TypeScript Worker from `Cloudflare/`: one shared contract version, exact request limits, stable errors, App Attest verifier port, atomic usage-guard port, safe event schema and fail-closed composition. Do not add provider/storage/secret bindings yet.
14. Add optional MLX VLM and BiRefNet dependencies only for the server features you need.
15. Supply plist permissions and secret/config expansion exactly once.
16. Recreate the shared fixtures and dependency-light Worker, pytest, Swift unit, and UI smoke gates described in `TESTING.md`.
17. Install the development requirements and run npm audit/type/test/dry bundles, repository-tool tests, tracked-secret scan, correctness lint, branch-aware server coverage gate, complete iOS scheme, and unsigned Debug/Release builds.
18. Validate on a physical device across no-key, Mac-only, Gemini-only, offline, denied-permission, segmentation-failure, high-risk and save-without-sticker cases.

Minimum behavioral acceptance checklist:

- every current launch shows splash and onboarding; a future persisted-onboarding change requires its own failing test and approval;
- camera scan cannot be started twice concurrently;
- object placement works with a SAM centroid and with segmentation failure;
- no configured VLM still produces a safe generic character;
- Mac failure falls through to Gemini when configured;
- high-risk evidence produces cautious/angry behavior, contextual risk does not overreact;
- unsafe child prompts receive deterministic safe responses;
- Foundation Model output cannot introduce unsupported facts;
- speech denial leaves typed chat usable;
- missing ElevenLabs key leaves text chat usable;
- save succeeds with raw image when sticker generation is unavailable;
- deleting a collection item deletes both metadata and stored image files;
- stale scan/persona/TTS tasks never update a newly placed object.

## 18. Known gaps, contradictions and maintenance risks

These are observations of the current implementation, not hypothetical redesign suggestions:

1. Phase 9 checkpoint `1f67cb2` is verified. Phase 10 technically establishes the binding-free Cloudflare gateway/security foundation and awaits a human checkpoint. This guide remains an interim initiative snapshot.
2. Gap A is closed: production uses SAM first, Vision on nil, cancellation rejects stale work, and device checks passed.
3. The current client has remote-only Mac sticker generation. Cloud/on-device sticker fallback remains Gap C.
4. Current TTS is direct ElevenLabs or silence. Gateway routing and Apple `AVSpeechSynthesizer` fallback remain Gap B.
5. Collection search/filter buttons are placeholders; unused dormant search APIs were removed in Phase 7 and Gap D must implement the complete path test-first.
6. The initial main tab is Collection; confirm whether product intent is to land on Scan.
7. The app targets both iPhone and iPad while requesting portrait/full-screen behavior; tablet UX and the deprecated `UIRequiresFullScreen` key need review.
8. `.github/workflows/quality.yml` now defines Cloudflare, server/repository and iOS gates. Phase 10 hosted execution remains required after its human checkpoint is pushed.
9. The server uses a development-grade threaded standard-library HTTP stack and in-memory caches. Safe local structured diagnostics now exist, but it has no durable cache, rate limiting, metrics/tracing backend, TLS termination or production process manager.
10. Direct client-side Gemini and ElevenLabs secrets remain unsuitable for a broadly distributed production app. The new Worker has no provider or secret binding and is not yet connected to iOS.
11. Project/integration/testing/contributor documentation is reconciled at Phase 8. Future behavior, contract, provider-order, configuration, or ownership changes must update it in the same change.
12. The duplicate AR factory gap is closed; the remaining 620-line face factory is focused but still large enough to monitor. Seven other Swift files exceed the 300-line soft limit and are classified in `Refactoring/phase-08/OWNERSHIP_AUDIT.md`.
13. The repository is roughly 298 MB, dominated by about 90 MB of Core ML packages and 36 MB of USDZ assets; cloning, installed size, memory, and device performance should be monitored.
14. The Phase 5 current source builds, installs, and launches on an iPhone 26.6.1. The user confirmed ordinary and blank/low-detail scans, canonical AR visuals/transitions, text/voice chat, cancellation, save/collection/delete, and unavailable-provider behavior.
15. Onboarding completion is not persisted, despite the earlier guide/acceptance claim that later launches skip it.
16. Swift 6 migration is blocked by recorded SAM2 model/helper isolation warnings, Vision `CVPixelBuffer` Sendable/await warnings, and `AIDebugLogger` isolation warnings.
17. The current heuristic server response uses the grammatically incorrect phrases “a object” and “as a object”; contract fixtures preserve this until a lower-priority gap test approves correction.
18. Gap J is closed: question retrieval uses `is_safe_search_question`; the fact policy remains unchanged, safe short questions round-trip, and unsafe input stops before retrieval.
19. Gap G remains open beyond its foundation: Phase 11 must select Qwen, add provider/iOS adapters and prove on-device fallback. No live Cloudflare inference exists.
20. Gap H remains open for production proof: App Attest challenge issuance/Apple verification, atomic replay/quota storage, live TLS/deployment, retention/sampling and spend behavior are deliberately fail-closed rather than falsely implemented.

## 19. Verification record

At documentation time:

- Xcode discovers three targets (`Kida`, `KidaTests`, `KidaUITests`) and one generated `Kida` scheme.
- Unsigned generic-device Debug and Release builds both exit 0 using the canonical project path.
- The Phase 9 local server gate passes 197 Python tests with 87% branch-aware `kida_server` coverage and an enforced 80% floor.
- The Phase 10 Worker gate passes 28 tests in six Workers-runtime files, strict/no-unused TypeScript checks, npm audit with zero vulnerabilities, and binding-free local/preview/production dry bundles at 13.66 KiB raw/3.78 KiB gzip.
- The complete iOS scheme passes 153 declared tests: 151 Swift tests and two XCUITest journeys, with zero failures or skips and parallel testing disabled.
- Final Phase 8 gates emit the carried `UIRequiresFullScreen` deprecation, SAM/Vision/logger concurrency warnings, run-destination diagnostic, and non-failing LLDB debugger-store diagnostic. None is suppressed.
- Phase 5 establishes one canonical AR production path, reduces `ScanView` from 711 to 216 lines, moves collection repository construction to `CollectionScene`, and adds deterministic Debug-only UI smoke composition.
- Phase 6 establishes a 3,257-line Python package with no internal import cycle or package-to-legacy dependency. The HTTP handler is 127 lines, composition is 203 lines, and no package file exceeds 248 lines. Twelve top-level compatibility modules remain intentionally because tests, launchers, commands, or documented imports still exercise them.
- Phase 7 removes confirmed-unused Swift declarations and internal persistence APIs, the dormant persona factory, obsolete commented implementation, unreferenced image sets, stale plist keys, unused Python test imports, tracked Xcode-user files, and local generated artifacts. Phase 9 Periphery output contains only 10 previously classified synthesized/assign-only false positives; the former dormant Gap A segmenters are now live. High-confidence Vulture remains empty.
- Phase 8 physically aligns all client and test ownership, and its fresh audit finds zero unclassified confirmed-unused artifact. 75/83 Swift production files and all 30 package Python files meet the 300-line soft limit.
- Eleven repository-tool tests, the tracked-secret scan, correctness-focused Ruff rules (`E4`, `E7`, `E9`, `F`), whitespace check, empty index, and single-worktree lock pass. Broader Ruff style modernization remains outside this gap phase.
- Repository disk usage is about 298 MB; bundled SAM model content is about 90 MB and AR USDZ models about 36 MB.
- The structured Python suite collects without Pillow or ML dependencies because Pillow is imported only at the image-processing boundary; follow `TESTING.md` using `Server/requirements-dev.txt`.

When behavior changes, update this guide in the same change—especially the provider order, JSON contracts, persona/risk rules, asset-name mappings, persistence schema, required configuration and known-gap list.
