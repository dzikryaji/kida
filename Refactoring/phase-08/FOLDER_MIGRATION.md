# Phase 8 Folder Migration Map

This map records physical ownership before any move. Symbols and runtime resource names remain unchanged.

## Production ownership

- `App/`: app entry, root navigation, onboarding/splash, composition root, and Debug UI-smoke composition.
- `Domain/Models/`: framework-light conversation, persona, intelligence, detection/segmentation, personality, and persisted-item models.
- `Domain/Policy/`: deterministic label, risk, persona, personality, and conversation policies.
- `Domain/Ports/`: segmentation, visual understanding, grounded chat, fact retrieval, persona generation, voice/playback, sticker, image, persistence, AR placement, frame capture/processing, scene control, and HTTP boundaries.
- `Features/Scan/`: scan view, observable state, view model, orchestration coordinators, thinking timing/messages, save use case, and scan-only components/confirmations.
- `Features/Collection/`: collection view, scene, view model, and collection-only components.
- `Infrastructure/AR/`: AR view/session placement, character scene, and character visual factories.
- `Infrastructure/Segmentation/`: SAM 2 and Vision segmenters.
- `Infrastructure/Intelligence/`: visual-provider cascade, Mac/Gemini clients/configuration, fact DTO/store/retriever, and persona generation.
- `Infrastructure/Conversation/`: Apple grounded chat, generated-response validation, and Foundation Models fact tool.
- `Infrastructure/Audio/`: speech recognition, ElevenLabs synthesis, playback, and object-voice coordination.
- `Infrastructure/Image/`: opaque image payload, Core Image capture, and JPEG conversion.
- `Infrastructure/Networking/`: HTTP transport.
- `Infrastructure/Persistence/`: SwiftData and file-image adapters.
- `Infrastructure/Sticker/`: remote sticker provider/service.
- `Resources/Assets.xcassets`, `Resources/ARModels/`, `Resources/CoreMLModels/`: runtime resources. Bundle lookup names must not change.

Legacy top-level `AR`, `Application`, `Model`, `Models`, `Repository`, `Service`, `View`, and `ViewModel` folders must be empty and removed after migration. Existing feature/infrastructure folders are reused.

## Test ownership

- `KidaTests/App/`: composition and target-smoke contracts.
- `KidaTests/Domain/`: model and policy tests.
- `KidaTests/Features/Scan/`: scan state, orchestration, conversation coordination, saving, and presentation tests.
- `KidaTests/Features/Collection/`: collection presentation tests.
- `KidaTests/Infrastructure/`: AR, audio, image, intelligence/network, persistence, segmentation, and provider adapter tests.
- `KidaTests/Contract/`: shared JSON contract fixture tests.
- `KidaTests/TestSupport/`: shared fakes/doubles only.

## Build ownership evidence

`kida.xcodeproj/project.pbxproj` declares filesystem-synchronized root groups for `Kida`, `KidaTests`, `KidaUITests`, and `Contracts`. Nested moves therefore remain in their original target without hand-editing project membership. Each move group still requires an immediate build because this behavior is itself part of the migration contract.
