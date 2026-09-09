# Kida

Kida is an iOS prototype that turns a camera-selected object into an AR character. A child scans an object, Kida segments it on device, asks an optional Mac or Gemini visual-understanding provider for a structured object card, creates a safe persona, places a face in AR, supports typed or spoken conversation, and can save the result to a local collection.

## Current runtime

- iOS entry and composition: `Kida/App/`
- Scan and collection features: `Kida/Features/`
- framework-light models, policies, and ports: `Kida/Domain/`
- AR, segmentation, intelligence, conversation, audio, image, persistence, sticker, and networking adapters: `Kida/Infrastructure/`
- asset catalog, USDZ accessories, and SAM Core ML packages: `Kida/Resources/`
- local Python VLM/RAG/sticker server: `Server/`
- shared client/server JSON contracts: `Contracts/Fixtures/`

The Xcode project uses filesystem-synchronized groups. Files under `Kida`, `KidaTests`, `KidaUITests`, and `Contracts` are discovered from disk without manually adding each nested file to the project.

## Requirements

- macOS with Xcode 26.5 or a compatible installed SDK/runtime
- iOS 26.5 deployment target as currently configured
- Python 3.9 or newer for the local server and server tests
- a physical iPhone for camera, AR, speech, audio, on-device model, and local-network checks

## First setup

1. Open `kida.xcodeproj`.
2. Copy `Supporting/Secrets.example.xcconfig` to ignored `Supporting/Secrets.xcconfig`.
3. Fill only providers you intend to use. Never commit the copied file or real credentials.
4. Build and run the `Kida` scheme.
5. For Mac visual understanding, follow `Server/README.md` and point `VLM_SERVER_URL` at that server.

Missing visual-provider configuration does not prevent app launch. Scan resolution falls back to the generic `object` path and local facts. Current provider order is Mac VLM, then Gemini. Current segmentation composition uses SAM 2 directly; the implemented `HybridObjectSegmenter` is retained for known Gap A but is not wired. Current sticker generation uses the Mac endpoint only; no on-device sticker fallback is wired. Current speech output uses ElevenLabs when configured; no `AVSpeechSynthesizer` fallback is wired.

## Verify

Run the commands in `TESTING.md`. The deterministic gate covers 192 Python tests, 145 Swift tests, two UI smoke journeys, unsigned Debug/Release builds, linting, tracked-secret scanning, and shared contracts. Physical-device behavior remains a separate gate.

## Architecture and contribution

- `APP_ARCHITECTURE.md`: evidence-backed architecture, runtime flows, contracts, limitations, and replication guide
- `CONTRIBUTING.md`: architecture boundaries, TDD and repository rules
- `REFACTORING_TDD_PLAN.md`: sequential refactoring and lower-priority gap plan
- `Refactoring/`: execution evidence and phase summaries
- `INTEGRATION_NOTES.md`: current iOS/server provider integration contract

## Known limitations

Major known gaps remain tracked in `REFACTORING_TDD_PLAN.md`: SAM-to-Vision fallback composition, Apple TTS fallback, on-device sticker fallback, collection search/filter, initial-tab intent, iPad/orientation policy, production API-key proxy, server production hardening, accessibility/localization, and separate short-question safety validation. These are not silently represented as implemented.
