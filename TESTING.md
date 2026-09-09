# Kida verification

Run commands from repository root. Tests use fakes and shared fixtures; they do not require provider credentials, model downloads, or public-network access. Server HTTP tests bind ephemeral `127.0.0.1` ports.

## Prerequisites

- macOS with Xcode and an installed iOS Simulator runtime
- Python 3.9 or newer
- Node.js 22 LTS with npm
- exact project path `kida.xcodeproj`

## Cloudflare gateway gates

```sh
npm ci --prefix Cloudflare
npm run typecheck --prefix Cloudflare
npm test --prefix Cloudflare
npm audit --audit-level=high --prefix Cloudflare
npm run deploy:dry --prefix Cloudflare
npm run deploy:dry:preview --prefix Cloudflare
npm run deploy:dry:production --prefix Cloudflare
```

Expected current baseline: 28 tests in six files, zero audit vulnerability at high-or-greater threshold, and three 13.66 KiB raw/3.78 KiB gzip dry bundles reporting `No bindings found`. Tests use the local Workers runtime and synthetic fixtures; no Cloudflare account, credentials, provider, storage, inference, or live deployment is required.

## Server environment and gates

```sh
python3 -m venv .venv-test
.venv-test/bin/python -m pip install -r Server/requirements-dev.txt
.venv-test/bin/python -m pytest Server/tests -q \
  --cov=Server/kida_server --cov-branch --cov-report=term-missing
.venv-test/bin/python -m ruff check --select E4,E7,E9,F Server
```

Expected current baseline: 197 tests and at least 80% branch-aware package coverage. Optional MLX, SmolVLM, and sticker dependencies are not needed for this deterministic gate.
The Ruff gate covers import/runtime correctness (`E4`, `E7`, `E9`, and `F`); broader style modernization remains outside this refactoring phase.

## Tracked-secret gate

```sh
.venv-test/bin/python -m unittest discover -s Tools/tests -p 'test_*.py'
.venv-test/bin/python Tools/check_tracked_secrets.py
```

The 11-test tool suite also tests compatible-simulator selection and provider-disabled Cloudflare configuration. Secret discovery scans only tracked and untracked nonignored files returned by Git; it does not inspect ignored local secret files.

## Hosted CI

`.github/workflows/quality.yml` runs the locked Cloudflare test/type/dry-bundle job and repository/server gates on Ubuntu, plus the complete iOS scheme and unsigned Debug/Release builds on macOS. The iOS job copies the safe empty configuration template and dynamically selects the newest available iPhone simulator meeting the iOS 26.5 deployment target.

## Choose simulator

```sh
xcodebuild -project kida.xcodeproj -scheme Kida -showdestinations
KIDA_TEST_SIMULATOR_ID="PASTE-AVAILABLE-SIMULATOR-ID-HERE"
```

## Complete iOS scheme

```sh
xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$KIDA_TEST_SIMULATOR_ID" \
  -derivedDataPath /tmp/KidaTestsDerivedData \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO \
  test
```

Expected current baseline: 151 Swift Testing cases and two UI journeys. UI smoke uses test-only launch arguments; it does not request camera permissions or contact providers.

## Unsigned builds

```sh
xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Debug \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/KidaDebugDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build

xcodebuild \
  -project kida.xcodeproj \
  -scheme Kida \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/KidaReleaseDerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Existing `UIRequiresFullScreen` and SAM/Vision Swift-concurrency warnings are tracked risks, not permission to add warnings.

## Physical-device gate

Simulator/CI does not prove camera capture, AR placement, SAM latency, USDZ appearance, microphone/speech permissions, audio playback, local-network reachability, real provider responses, or persistence migration. Run the device checklist in the active phase whenever changed paths affect those capabilities.

For segmentation verification in a Debug build, pass `-kida-force-vision-segmentation` to run the real Vision adapter directly. This is a test seam only; normal Debug and all Release launches use the SAM-first hybrid cascade.
