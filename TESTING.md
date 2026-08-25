# Kida local verification

This is the dependency-light Phase 1 gate for the Python server and iOS client. Run it from the repository root. It does not require MLX, Pillow, Core ML inference, camera/microphone permission, service credentials, or public-network access. The server API tests bind only to an ephemeral `127.0.0.1` port, and iOS provider tests inject fakes.

## Prerequisites

- macOS with the repository's supported Xcode and an available iOS Simulator runtime.
- Python 3.9 or newer.
- The tracked project name is exactly `kida.xcodeproj`; do not create a case-variant project.

## 1. Server tests

Create a disposable development environment and install test-only dependencies:

```sh
python3 -m venv .venv-test
.venv-test/bin/python -m pip install -r Server/requirements-dev.txt
```

Run the complete server suite:

```sh
.venv-test/bin/python -m pytest Server/tests -q
```

Optional coverage report:

```sh
.venv-test/bin/python -m pytest Server/tests --cov=Server --cov-report=term-missing
```

Do not install `requirements-mlx.txt` or `requirements-sticker.txt` for this gate. Those dependencies belong to optional integration tiers, not deterministic tests.

## 2. Choose an iOS Simulator

List available destinations:

```sh
xcodebuild -project kida.xcodeproj -scheme Kida -showdestinations
```

Copy one available simulator identifier and set it for the current shell:

```sh
KIDA_TEST_SIMULATOR_ID="PASTE-AVAILABLE-SIMULATOR-ID-HERE"
```

## 3. iOS unit and shared-contract tests

```sh
xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$KIDA_TEST_SIMULATOR_ID" \
  -derivedDataPath /tmp/KidaUnitDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  test \
  -only-testing:KidaTests
```

These tests validate shared JSON fixtures from `Contracts/Fixtures`, deterministic domain policy, scan orchestration, and injected provider boundaries. They must not load production SAM models or contact real HTTP services.

## 4. UI smoke test

```sh
xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$KIDA_TEST_SIMULATOR_ID" \
  -derivedDataPath /tmp/KidaUIDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  test \
  -only-testing:KidaUITests/KidaLaunchNavigationTests
```

The smoke test passes a test-only launch argument that skips eager SAM/character preparation, waits for onboarding, and verifies Collection → Scan → Collection navigation. It must not tap the camera, request permissions, or depend on fixed test sleeps. Normal app launches retain eager preparation.

## 5. Unsigned app build

```sh
xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Debug \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/KidaBuildDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Gate interpretation

All four gates must pass before a refactoring phase checkpoint is recommended. Existing Swift concurrency and deployment warnings are recorded in `Refactoring/phase-01/EVIDENCE.md`; new warnings must be investigated rather than silently added to the baseline.

This gate does not replace physical-device checks for camera/AR placement, speech recognition, audio playback, on-device model performance, local-network service discovery, Gemini, ElevenLabs, Tavily, MLX, or the optional sticker backend. Those checks require explicit configuration and belong to integration/device validation.
