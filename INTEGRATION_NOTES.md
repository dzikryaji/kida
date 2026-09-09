# Current visual-understanding, conversation, and sticker integration

This document describes current `refactor` behavior. Historical “staged but not wired” branch instructions were removed because the integrations now compile and are composed by `Kida/App/AppDependencies.swift`.

## iOS provider flow

1. `ScanFrameProcessor` captures the selected camera frame and asks `HybridObjectSegmenter` for a mask. SAM 2 runs first; Vision foreground-instance segmentation runs once with the same target when SAM returns nil.
2. `ScanPersonaCoordinator` creates a generic detection hint and calls `CascadingVisualUnderstandingProvider`.
3. Provider order is `MacVLMClient`, then `GeminiClient`; unavailable providers are skipped, ordinary failures advance, and cancellation stops the cascade.
4. If no provider result is available, local `ObjectFactStore` facts and the generic `object` identity preserve a usable scan path.
5. `FoundationPersonaGenerator` applies deterministic risk/personality policy and uses `AppleGroundedChatService` for available Foundation Models conversation.
6. `ObjectVoice` requests ElevenLabs audio and coordinates playback/mouth animation.
7. `CollectionSavingUseCase` asks `StickerService` for the optional Mac-generated sticker and saves the raw image when sticker generation returns `nil`.

## iOS configuration

Copy the safe template:

```sh
cp Supporting/Secrets.example.xcconfig Supporting/Secrets.xcconfig
```

Supported app values are `GEMINI_API_KEY`, `GEMINI_MODEL_ID`, `ELEVENLABS_API_KEY`, `VLM_SERVER_URL`, `VLM_SERVER_TOKEN`, and `VLM_SERVER_TIMEOUT`. Real values belong only in ignored local configuration. The `https:/$()/host` spelling avoids xcconfig treating `//` as a comment.

Provider secrets embedded in an app bundle are not production-safe. Gap G requires a production proxy before public distribution. Rotate any credential exposed through logs or history.

## Mac server contract

The iOS client uses:

- `GET /health`
- `POST /object/understand`
- `POST /object/retrieve`
- `POST /object/sticker`

Protected routes accept the configured bearer or `X-Kida-Token` value. With no token configured, local prototype routes remain open. Shared request/response examples live in `Contracts/Fixtures`; server setup lives in `Server/README.md`.

## Explicitly unwired gaps

- no `AVSpeechSynthesizer` fallback exists; Apple TTS is Gap B.
- sticker generation has no on-device fallback; `targetBox` and `focusPoint` are retained for Gap C.
- server and direct Gemini/ElevenLabs configuration are prototype integrations, not hardened public infrastructure.

Gap A is closed: production uses the tested SAM-to-Vision cascade. A Debug-only `-kida-force-vision-segmentation` argument exists solely for deterministic physical verification; Release always uses the hybrid.
