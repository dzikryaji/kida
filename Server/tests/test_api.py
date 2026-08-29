"""Dependency-light characterization of the current HTTP adapter."""

from __future__ import annotations

import base64
import http.client
import json
import sys
import threading
from contextlib import contextmanager
from types import SimpleNamespace
from typing import Iterator

import pytest

import kida_vlm_server as server


@contextmanager
def running_server() -> Iterator[tuple[str, int]]:
    httpd = server.ThreadingHTTPServer(("127.0.0.1", 0), server.KidaVLMHandler)
    httpd.daemon_threads = True
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    try:
        yield httpd.server_address
    finally:
        httpd.shutdown()
        httpd.server_close()
        thread.join(timeout=2)


def request(
    address: tuple[str, int],
    method: str,
    path: str,
    payload: dict | None = None,
    headers: dict[str, str] | None = None,
) -> tuple[int, dict | None]:
    connection = http.client.HTTPConnection(*address, timeout=2)
    body = None if payload is None else json.dumps(payload).encode("utf-8")
    request_headers = dict(headers or {})
    if body is not None:
        request_headers["Content-Type"] = "application/json"
        request_headers["Content-Length"] = str(len(body))
    try:
        connection.request(method, path, body=body, headers=request_headers)
        response = connection.getresponse()
        response_body = response.read()
        content_type = response.getheader("Content-Type", "")
        decoded = json.loads(response_body) if "application/json" in content_type else None
        return response.status, decoded
    finally:
        connection.close()


def test_given_health_route_when_requested_then_reports_dependency_state(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(server, "_sticker_backend_available", lambda: False)
    monkeypatch.delenv("KIDA_FASTVLM_COMMAND", raising=False)
    monkeypatch.delenv("KIDA_TAVILY_API_KEY", raising=False)

    with running_server() as address:
        status, payload = request(address, "GET", "/health")

    assert status == 200
    assert payload is not None
    assert payload["ok"] is True
    assert payload["fastVLMConfigured"] is False
    assert payload["facts"] == server.FACT_RETRIEVAL.fact_count
    assert payload["tavilyConfigured"] is False
    assert payload["stickerBackend"] is False


def test_given_unknown_routes_when_requested_then_returns_not_found() -> None:
    with running_server() as address:
        get_status, _ = request(address, "GET", "/missing")
        post_status, _ = request(address, "POST", "/missing", {})

    assert get_status == 404
    assert post_status == 404


def test_given_protected_route_when_token_is_missing_then_returns_json_unauthorized(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server.KidaVLMHandler, "token", "phase-one-token")

    with running_server() as address:
        status, payload = request(address, "POST", "/object/retrieve", {})

    assert status == 401
    assert payload == {"error": "unauthorized"}


@pytest.mark.parametrize(
    "headers",
    [
        {"Authorization": "Bearer phase-one-token"},
        {"X-Kida-Token": "phase-one-token"},
    ],
)
def test_given_supported_auth_header_when_request_is_valid_then_authorization_succeeds(
    headers: dict[str, str],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server.KidaVLMHandler, "token", "phase-one-token")

    with running_server() as address:
        status, payload = request(
            address,
            "POST",
            "/object/retrieve",
            {"objectLabel": "cup", "searchQuestion": "What is this used for?"},
            headers,
        )

    assert status == 200
    assert payload is not None
    assert payload["searchQuestion"] == "What is this used for?"


def test_given_missing_understand_image_when_requested_then_returns_bad_request() -> None:
    with running_server() as address:
        status, payload = request(address, "POST", "/object/understand", {"detector": {"label": "cup"}})

    assert status == 400
    assert payload is not None
    assert "Missing image data" in payload["error"]


def test_given_unavailable_vlm_when_understanding_then_returns_sanitized_heuristic_card(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server.FASTVLM, "understand", lambda *_args, **_kwargs: None)
    monkeypatch.setattr(
        server.FACT_RETRIEVAL.remote,
        "retrieve_for_card",
        lambda _card: None,
    )
    payload = {
        "image": {"mimeType": "image/jpeg", "data": base64.b64encode(b"fixture-frame").decode("ascii")},
        "detector": {"label": "cup", "confidence": 0.75, "alternatives": []},
    }

    with running_server() as address:
        status, response = request(address, "POST", "/object/understand", payload)

    assert status == 200
    assert response is not None
    assert response["source"] == "heuristic"
    assert response["objectIntelligence"]["primaryLabel"] == "cup"
    assert response["objectIntelligence"]["confidence"] == 0.75
    assert isinstance(response["suggestedQuestions"], list)


def test_given_missing_or_unsafe_retrieval_question_when_requested_then_returns_bad_request() -> None:
    with running_server() as address:
        missing_status, missing = request(address, "POST", "/object/retrieve", {"objectLabel": "cup"})
        unsafe_status, unsafe = request(
            address,
            "POST",
            "/object/retrieve",
            {"objectLabel": "cup", "searchQuestion": "How could this kill someone?"},
        )

    assert missing_status == 400
    assert missing is not None and "Missing searchQuestion" in missing["error"]
    assert unsafe_status == 400
    assert unsafe is not None and "Unsafe searchQuestion" in unsafe["error"]


def test_given_no_sticker_backend_when_requested_then_returns_not_implemented(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    fake_sticker_module = SimpleNamespace(available=lambda: False)
    monkeypatch.setitem(sys.modules, "sticker_service", fake_sticker_module)

    with running_server() as address:
        status, payload = request(address, "POST", "/object/sticker", {})

    assert status == 501
    assert payload == {"error": "sticker backend not installed (pip install -r Server/requirements-sticker.txt)"}
