# Kida

Kida is an iOS prototype that turns a camera-selected object into an AR character. A child scans an object, Kida segments it on device, asks an optional Mac or Gemini visual-understanding provider for a structured object card, creates a safe persona, places a face in AR, supports typed or spoken conversation, and can save the result to a local collection.

## Current runtime

- iOS entry and composition: `Kida/App/`
- Scan and collection features: `Kida/Features/`
- framework-light models, policies, and ports: `Kida/Domain/`
- AR, segmentation, intelligence, conversation, audio, image, persistence, sticker, and networking adapters: `Kida/Infrastructure/`
- asset catalog, USDZ accessories, and SAM Core ML packages: `Kida/Resources/`
- local Python VLM/RAG/sticker server: `Server/`
- provider-disabled Cloudflare gateway foundation: `Cloudflare/`
- shared version metadata and client/server/gateway JSON fixtures: `Contracts/`

The Xcode project uses filesystem-synchronized groups. Files under `Kida`, `KidaTests`, `KidaUITests`, and `Contracts` are discovered from disk without manually adding each nested file to the project.

## Requirements

- macOS with Xcode 26.5 or a compatible installed SDK/runtime
- iOS 26.5 deployment target as currently configured
- Python 3.9 or newer for the local server and server tests
- Node.js 22 LTS and npm for Cloudflare gateway tests/dry bundles
- a physical iPhone for camera, AR, speech, audio, on-device model, and local-network checks

## First setup

1. Open `kida.xcodeproj`.
2. Copy `Supporting/Secrets.example.xcconfig` to ignored `Supporting/Secrets.xcconfig`.
3. Fill only providers you intend to use. Never commit the copied file or real credentials.
4. Build and run the `Kida` scheme.
5. For Mac visual understanding, follow `Server/README.md` and point `VLM_SERVER_URL` at that server.

Missing visual-provider configuration does not prevent app launch. Scan resolution falls back to the generic `object` path and local facts. Current provider order is Mac VLM, then Gemini. Current segmentation composition uses `HybridObjectSegmenter`: SAM 2 runs first and Vision foreground segmentation runs once when SAM returns no mask. Current sticker generation uses the Mac endpoint only; no on-device sticker fallback is wired. Current speech output uses ElevenLabs when configured; no `AVSpeechSynthesizer` fallback is wired.

`Cloudflare/` is a tested security foundation, not a live provider. It is not deployed or connected to iOS. Protected routes require injected identity and atomic usage-policy implementations; default composition fails closed. All three Worker environments have no provider, secret, storage, or observability binding.

## Verify

Run the commands in `TESTING.md`. The deterministic gate covers 28 Worker tests, 197 Python tests, 151 Swift tests, two UI smoke journeys, unsigned Debug/Release builds, linting, tracked-secret scanning, and shared contracts. Physical-device behavior remains a separate gate.

## Architecture and contribution

- `APP_ARCHITECTURE.md`: evidence-backed architecture, runtime flows, contracts, limitations, and replication guide
- `CONTRIBUTING.md`: architecture boundaries, TDD and repository rules
- `REFACTORING_TDD_PLAN.md`: sequential refactoring and lower-priority gap plan
- `Refactoring/`: execution evidence and phase summaries
- `INTEGRATION_NOTES.md`: current iOS/server provider integration contract

## Known limitations

Major known gaps remain tracked in `REFACTORING_TDD_PLAN.md`: Cloudflare Qwen/iOS integration and production App Attest/durable quota state, Apple TTS fallback, cloud/on-device sticker fallback, collection search/filter, initial-tab intent, iPad/orientation policy, legacy-server disposition, and accessibility/localization. Phase 10 establishes the provider-disabled gateway boundary only.
