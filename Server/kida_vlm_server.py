#!/usr/bin/env python3
"""Local Kida VLM + RAG server.

The server is intentionally dependency-free so it can run on the Mac right away.
Set KIDA_FASTVLM_COMMAND later to call an Apple FastVLM runner that prints JSON.
"""

from __future__ import annotations

import base64
import json
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any

from fastvlm_subprocess import FastVLMSubprocessAdapter
from heuristic_card_provider import (
    HeuristicCardProvider,
    normalize_label,
    risk_level_for,
    sanitize_short_text,
    sanitized_card,
)
from fact_retrieval import FactRetrievalService, clean_text, is_safe_fact_snippet
from kida_config import ServerConfiguration, parse_server_configuration
from local_fact_store import LocalFactStore
from sticker_adapter import (
    StickerAdapter,
    StickerBackendNotInstalled,
    StickerModuleUnavailable,
)
from tavily_fact_retriever import TavilyFactRetriever


LOCAL_FACT_STORE = LocalFactStore()
TAVILY_FACT_RETRIEVER = TavilyFactRetriever()
FACT_RETRIEVAL = FactRetrievalService(
    local=LOCAL_FACT_STORE,
    remote=TAVILY_FACT_RETRIEVER,
)
FASTVLM = FastVLMSubprocessAdapter()
HEURISTIC = HeuristicCardProvider()
STICKER = StickerAdapter()


def _sticker_backend_available() -> bool:
    return STICKER.is_available


STICKER_WARMUP_STATUS: dict[str, Any] = {
    "enabled": False,
    "status": "idle",
    "seconds": None,
    "error": None,
}


def _sticker_warmup_enabled() -> bool:
    return ServerConfiguration.from_environment().sticker_warmup


def start_sticker_warmup() -> None:
    if not _sticker_warmup_enabled():
        STICKER_WARMUP_STATUS.update({"enabled": False, "status": "disabled", "seconds": None, "error": None})
        return

    STICKER_WARMUP_STATUS.update({"enabled": True, "status": "running", "seconds": None, "error": None})

    def run() -> None:
        started = time.monotonic()
        try:
            if not STICKER.warm_up(run_inference=True):
                STICKER_WARMUP_STATUS.update({
                    "status": "unavailable",
                    "seconds": round(time.monotonic() - started, 3),
                    "error": "sticker backend not installed",
                })
                print("Sticker warmup skipped: backend unavailable", file=sys.stderr)
                return

            elapsed = round(time.monotonic() - started, 3)
            STICKER_WARMUP_STATUS.update({"status": "ready", "seconds": elapsed, "error": None})
            print(f"Sticker warmup ready in {elapsed:.3f}s", file=sys.stderr)
        except Exception as error:
            elapsed = round(time.monotonic() - started, 3)
            STICKER_WARMUP_STATUS.update({"status": "failed", "seconds": elapsed, "error": str(error)})
            print(f"Sticker warmup failed after {elapsed:.3f}s: {error}", file=sys.stderr)

    thread = threading.Thread(target=run, name="kida-sticker-warmup", daemon=True)
    thread.start()


class KidaVLMHandler(BaseHTTPRequestHandler):
    server_version = "KidaVLM/0.1"
    token = ""
    fastvlm_timeout = 20.0

    def do_GET(self) -> None:
        if self.path == "/health":
            self.send_json(
                {
                    "ok": True,
                    "fastVLMConfigured": bool(ServerConfiguration.from_environment().fastvlm_command),
                    "vlmSource": ServerConfiguration.from_environment().vlm_source,
                    "facts": FACT_RETRIEVAL.fact_count,
                    "tavilyConfigured": FACT_RETRIEVAL.remote_is_configured,
                    "stickerBackend": _sticker_backend_available(),
                    "stickerWarmup": STICKER_WARMUP_STATUS,
                }
            )
            return
        self.send_error(404)

    def do_POST(self) -> None:
        if self.path not in ("/object/understand", "/object/sticker", "/object/retrieve"):
            self.send_error(404)
            return

        if not self.authorized():
            self.send_json({"error": "unauthorized"}, status=401)
            return

        if self.path == "/object/sticker":
            self.handle_sticker()
            return
        if self.path == "/object/retrieve":
            self.handle_question_retrieval()
            return

        try:
            request = self.read_json()
            image_payload = request.get("image") or {}
            detector = request.get("detector") or {}
            image_bytes = base64.b64decode(image_payload.get("data", ""), validate=True)
            if not image_bytes:
                raise ValueError("Missing image data")

            source = ServerConfiguration.from_environment().vlm_source
            try:
                card = FASTVLM.understand(image_bytes, detector, timeout=self.fastvlm_timeout)
            except Exception as error:  # Keep the app responsive if FastVLM is still being wired.
                print(f"FastVLM failed, using heuristic card: {error}", file=sys.stderr)
                card = None

            if card is None:
                source = "heuristic"
                card = HEURISTIC.card(detector)

            card = HEURISTIC.sanitize(card, detector)
            label_candidates = [
                card.get("primaryLabel", "object"),
                detector.get("label", "object"),
                *(detector.get("alternatives") or []),
            ]
            retrieved = FACT_RETRIEVAL.retrieve_for_scan(
                card,
                [str(label) for label in label_candidates],
            )
            suggested = retrieved.pop("suggestedQuestions", [])
            if retrieved.get("source") == "tavily+local":
                source = f"{source}+tavily"

            self.send_json(
                {
                    "objectIntelligence": card,
                    "retrievedFacts": retrieved,
                    "suggestedQuestions": suggested,
                    "source": source,
                }
            )
        except Exception as error:
            self.send_json({"error": str(error)}, status=400)

    def handle_question_retrieval(self) -> None:
        try:
            request = self.read_json()
            raw_card = request.get("objectIntelligence")
            object_label = request.get("objectLabel") or "object"
            detector = {
                "label": object_label,
                "confidence": 0.5,
                "alternatives": [],
            }
            if isinstance(raw_card, dict):
                card = HEURISTIC.sanitize(raw_card, detector)
            else:
                card = HEURISTIC.card(detector)

            raw_search_question = clean_text(request.get("searchQuestion"), limit=160)
            raw_child_question = clean_text(request.get("childQuestion"), limit=160)
            search_question = raw_search_question or raw_child_question
            if not search_question:
                raise ValueError("Missing searchQuestion")
            if not is_safe_fact_snippet(search_question):
                raise ValueError("Unsafe searchQuestion")

            label_candidates = [
                card.get("primaryLabel", "object"),
                object_label,
            ]
            retrieved, source = FACT_RETRIEVAL.retrieve_for_question(
                card,
                [str(label) for label in label_candidates],
                search_question,
            )

            self.send_json(
                {
                    "retrievedFacts": retrieved,
                    "source": source,
                    "searchQuestion": search_question,
                    "tavilyConfigured": FACT_RETRIEVAL.remote_is_configured,
                }
            )
        except Exception as error:
            self.send_json({"error": str(error)}, status=400)

    def handle_sticker(self) -> None:
        # BiRefNet sticker tier — optional, gated on the sticker extras being installed.
        try:
            STICKER.require_available()
        except StickerModuleUnavailable as error:
            self.send_json({"error": f"sticker backend unavailable: {error}"}, status=501)
            return
        except StickerBackendNotInstalled as error:
            self.send_json({"error": str(error)}, status=501)
            return

        try:
            request = self.read_json()
            image_bytes = base64.b64decode((request.get("image") or {}).get("data", ""), validate=True)
            if not image_bytes:
                raise ValueError("Missing image data")
            png, (width, height) = STICKER.generate(image_bytes)
            self.send_json(
                {
                    "sticker": {"mimeType": "image/png", "data": base64.b64encode(png).decode("ascii")},
                    "width": width,
                    "height": height,
                    "source": ServerConfiguration.from_environment().sticker_model,
                }
            )
        except Exception as error:
            self.send_json({"error": str(error)}, status=400)

    def authorized(self) -> bool:
        if not self.token:
            return True
        auth_header = self.headers.get("Authorization", "")
        token_header = self.headers.get("X-Kida-Token", "")
        return auth_header == f"Bearer {self.token}" or token_header == self.token

    def read_json(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        return json.loads(body.decode("utf-8"))

    def send_json(self, payload: dict[str, Any], status: int = 200) -> None:
        data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, format: str, *args: Any) -> None:
        print(f"{self.address_string()} - {format % args}", file=sys.stderr)


def main() -> None:
    configuration = parse_server_configuration()

    KidaVLMHandler.token = configuration.token
    KidaVLMHandler.fastvlm_timeout = configuration.fastvlm_timeout

    server = ThreadingHTTPServer((configuration.host, configuration.port), KidaVLMHandler)
    print(f"Kida VLM server listening on http://{configuration.host}:{configuration.port}")
    print(f"FastVLM command configured: {bool(configuration.fastvlm_command)}")
    start_sticker_warmup()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping Kida VLM server.")


if __name__ == "__main__":
    main()
