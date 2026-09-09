# Kida local Mac server

The Python server provides local visual understanding, kid-safe fact retrieval, and optional sticker generation for the iOS app.

```text
iPhone frame + detector hint
  -> optional VLM subprocess, otherwise heuristic card
  -> local facts, optionally Tavily enrichment
  -> ObjectIntelligenceCard + retrieved facts + suggested questions
```

Base startup and heuristic/local-fact behavior use the Python standard library. Optional profiles add tests, MLX/SmolVLM/FastVLM, or BiRefNet sticker dependencies.

## Base server

```sh
python3 Server/kida_vlm_server.py \
  --host 0.0.0.0 \
  --port 8787 \
  --token local-dev-token
```

Configure the iOS app in ignored `Supporting/Secrets.xcconfig`:

```xcconfig
VLM_SERVER_URL = http:/$()/YOUR_MAC_IP:8787
VLM_SERVER_TOKEN = local-dev-token
VLM_SERVER_TIMEOUT = 30
```

`/$()/` preserves `//` inside xcconfig syntax. The server URL may also be HTTPS through a tunnel. This token is prototype shared-secret protection, not production authentication.

## Health and routes

```sh
curl http://127.0.0.1:8787/health
```

Routes:

- `GET /health`
- `POST /object/understand`
- `POST /object/retrieve`
- `POST /object/sticker`

The three POST routes require the configured bearer or `X-Kida-Token` value. Shared request/response contracts are in `Contracts/Fixtures` and executable tests are in `Server/tests`.

## Tavily enrichment

Copy the safe template and fill an ignored file:

```sh
cp Server/.env.example Server/.env
```

`KIDA_TAVILY_API_KEY` takes precedence over legacy `TAVILY_API_KEY`. `KIDA_TAVILY_TIMEOUT` and `KIDA_TAVILY_CACHE_TTL` are optional. High-risk cards skip optional remote enrichment. Do not put a Tavily key in iOS configuration for production.

## MLX, SmolVLM, and FastVLM profiles

MLX/Qwen default:

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r Server/requirements-mlx.txt
bash Server/run_mlx_server.sh
```

SmolVLM:

```sh
.venv/bin/python -m pip install -r Server/requirements-smolvlm.txt
bash Server/run_smolvlm_server.sh
```

Apple FastVLM export:

```sh
bash Server/download_fastvlm_model.sh 0.5b
bash Server/run_fastvlm_server.sh
```

Launchers configure `KIDA_FASTVLM_COMMAND`, model/source labels, and timeouts before entering the same package composition root. `Server/kida_vlm_server.py` remains a compatibility launcher.

## Optional sticker backend

CPU profile:

```sh
.venv/bin/python -m pip install -r Server/requirements-sticker.txt
```

GPU profile uses `Server/requirements-sticker-gpu.txt`. `KIDA_STICKER_MODEL` defaults to `birefnet-general-lite`; `KIDA_STICKER_WARMUP=0` disables background warmup. The iOS client returns to raw-image saving if this endpoint is unavailable. It does not currently fall back to on-device sticker generation.

## Verification

From repository root:

```sh
python3 -m venv .venv-test
.venv-test/bin/python -m pip install -r Server/requirements-dev.txt
.venv-test/bin/python -m pytest Server/tests -q \
  --cov=Server/kida_server --cov-branch --cov-report=term-missing
.venv-test/bin/python -m ruff check --select E4,E7,E9,F Server
```

Current deterministic baseline is 192 tests with at least 80% branch-aware package coverage. See `TESTING.md` for full client/server gates.

## Production boundary

This is LAN/prototype infrastructure. Public deployment still needs TLS termination, authenticated identity, quotas, request/body limits, concurrency/process supervision, durable operational controls, and privacy-reviewed logs. Those items remain Gap H rather than hidden claims.
