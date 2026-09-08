"""Safe structured-diagnostic contracts."""

from __future__ import annotations

import http.client
import json
import threading
from contextlib import contextmanager
from typing import Iterator

import pytest

from kida_server.api.handler import HTTPResponse, make_handler
from kida_server.config import ServerConfiguration
from kida_server.observability import SafeDiagnostics


def decoded(lines: list[str]) -> list[dict]:
    return [json.loads(line) for line in lines]


def test_diagnostics_emit_stable_allowlisted_events_without_exception_text() -> None:
    lines: list[str] = []
    diagnostics = SafeDiagnostics(lines.append)

    diagnostics.provider_fallback(
        provider="fastvlm",
        fallback="heuristic",
        error=RuntimeError("secret-token child question and base64 payload"),
    )
    diagnostics.failure(
        component="tavily",
        operation="search",
        error=ValueError("Bearer private-api-key"),
        status=503,
    )
    diagnostics.warmup(component="sticker", status="ready", seconds=0.1254)

    assert decoded(lines) == [
        {
            "errorType": "RuntimeError",
            "event": "provider_fallback",
            "fallback": "heuristic",
            "provider": "fastvlm",
        },
        {
            "component": "tavily",
            "errorType": "ValueError",
            "event": "dependency_failure",
            "operation": "search",
            "status": 503,
        },
        {
            "component": "sticker",
            "event": "warmup",
            "seconds": 0.125,
            "status": "ready",
        },
    ]
    joined = "\n".join(lines)
    for secret in ["secret-token", "child question", "base64", "private-api-key"]:
        assert secret not in joined


@contextmanager
def running_server(
    diagnostics: SafeDiagnostics,
) -> Iterator[tuple[str, int]]:
    from http.server import ThreadingHTTPServer

    class FixtureApplication:
        def handle(self, _request: object) -> HTTPResponse:
            return HTTPResponse(
                status=202,
                headers=(("Content-Length", "2"),),
                body=b"ok",
            )

    handler = make_handler(FixtureApplication(), diagnostics=diagnostics)
    httpd = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    try:
        yield httpd.server_address
    finally:
        httpd.shutdown()
        httpd.server_close()
        thread.join(timeout=2)


def test_handler_logs_method_clean_path_and_status_without_query_or_body() -> None:
    lines: list[str] = []
    diagnostics = SafeDiagnostics(lines.append)
    body = b'{"childQuestion":"private words","image":"base64-secret"}'

    with running_server(diagnostics) as address:
        connection = http.client.HTTPConnection(*address, timeout=2)
        connection.request(
            "POST",
            "/object/retrieve?token=private-token",
            body=body,
            headers={"Authorization": "Bearer private-token"},
        )
        response = connection.getresponse()
        response.read()
        connection.close()

    assert decoded(lines) == [
        {
            "event": "http_request",
            "method": "POST",
            "path": "/object/retrieve",
            "status": 202,
        }
    ]
    joined = "\n".join(lines)
    for secret in ["private-token", "private words", "base64-secret"]:
        assert secret not in joined


def test_tavily_failure_uses_safe_diagnostics_without_error_body() -> None:
    from kida_server.adapters.tavily_facts import TavilyFactRetriever

    lines: list[str] = []
    diagnostics = SafeDiagnostics(lines.append)

    def opener(*_args: object, **_kwargs: object) -> object:
        raise RuntimeError("private-api-key and child text")

    retriever = TavilyFactRetriever(
        configuration=ServerConfiguration(
            host="0.0.0.0",
            port=8787,
            token="",
            fastvlm_timeout=20.0,
            fastvlm_command="",
            vlm_source="local-vlm",
            tavily_api_key="fixture-key",
            tavily_timeout=2.5,
            tavily_cache_ttl=60.0,
            sticker_warmup=True,
            sticker_model="birefnet-general-lite",
        ),
        opener=opener,
        ssl_context=None,
        diagnostics=diagnostics,
    )

    assert retriever.retrieve_for_card({"primaryLabel": "cup"}) is None
    assert decoded(lines) == [
        {
            "component": "tavily",
            "errorType": "RuntimeError",
            "event": "dependency_failure",
            "operation": "search",
        }
    ]
    assert "private-api-key" not in lines[0]
    assert "child text" not in lines[0]


def test_composition_maps_vlm_and_warmup_messages_to_safe_events(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from kida_server import app

    lines: list[str] = []
    monkeypatch.setattr(app, "DIAGNOSTICS", SafeDiagnostics(lines.append))

    app._report_vlm_failure("FastVLM failed: private image and child text")
    app._report_sticker_warmup(
        "Sticker warmup failed after 1.000s: private model path"
    )

    assert decoded(lines) == [
        {
            "event": "provider_fallback",
            "fallback": "heuristic",
            "provider": "fastvlm",
        },
        {
            "component": "sticker",
            "event": "warmup",
            "status": "failed",
        },
    ]
    assert "private" not in "\n".join(lines)
