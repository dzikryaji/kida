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

def raw_request(
    address: tuple[str, int],
    method: str,
    path: str,
    body: bytes | None = None,
    headers: dict[str, str] | None = None,
) -> tuple[int, bytes, dict[str, str]]:
    connection = http.client.HTTPConnection(*address, timeout=2)
    try:
        connection.request(method, path, body=body, headers=headers or {})
        response = connection.getresponse()
        response_body = response.read()
        return response.status, response_body, dict(response.getheaders())
    finally:
        connection.close()


def test_health_response_preserves_json_headers_and_warmup_shape(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server, "_sticker_backend_available", lambda: True)
    monkeypatch.setattr(
        server.KIDA_APPLICATION,
        "sticker_generation_service",
        SimpleNamespace(
            status={"enabled": True, "status": "ready", "seconds": 0.125, "error": None}
        ),
    )

    with running_server() as address:
        status, body, headers = raw_request(address, "GET", "/health")

    payload = json.loads(body)
    assert status == 200
    assert headers["Content-Type"] == "application/json; charset=utf-8"
    assert int(headers["Content-Length"]) == len(body)
    assert payload["stickerBackend"] is True
    assert payload["stickerWarmup"] == {
        "enabled": True,
        "status": "ready",
        "seconds": 0.125,
        "error": None,
    }


@pytest.mark.parametrize(
    "headers",
    [
        {"Authorization": "Bearer wrong-token"},
        {"X-Kida-Token": "wrong-token"},
        {"Authorization": "phase-one-token"},
    ],
)
def test_wrong_auth_variants_preserve_json_unauthorized(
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

    assert status == 401
    assert payload == {"error": "unauthorized"}


def test_empty_configured_token_keeps_protected_routes_open(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server.KidaVLMHandler, "token", "")

    with running_server() as address:
        status, payload = request(
            address,
            "POST",
            "/object/retrieve",
            {"objectLabel": "cup", "searchQuestion": "What is this used for?"},
        )

    assert status == 200
    assert payload is not None


@pytest.mark.parametrize(
    ("method", "path", "expected_status"),
    [
        ("GET", "/object/understand", 404),
        ("POST", "/health", 404),
        ("PUT", "/object/retrieve", 501),
    ],
)
def test_unsupported_method_and_path_pairs_preserve_status(
    method: str,
    path: str,
    expected_status: int,
) -> None:
    with running_server() as address:
        status, _body, _headers = raw_request(address, method, path, body=b"{}")

    assert status == expected_status


@pytest.mark.parametrize(
    ("body", "headers"),
    [
        (b"not-json", {"Content-Type": "application/json", "Content-Length": "8"}),
        (b"{}", {"Content-Type": "application/json", "Content-Length": "not-a-number"}),
    ],
)
def test_malformed_json_or_content_length_returns_json_bad_request(
    body: bytes,
    headers: dict[str, str],
) -> None:
    with running_server() as address:
        status, response_body, response_headers = raw_request(
            address,
            "POST",
            "/object/understand",
            body=body,
            headers=headers,
        )

    assert status == 400
    assert response_headers["Content-Type"] == "application/json; charset=utf-8"
    assert set(json.loads(response_body)) == {"error"}


def test_vlm_exception_uses_heuristic_and_tavily_source_suffix(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    def fail(*_args: object, **_kwargs: object) -> None:
        raise RuntimeError("fixture VLM failure")

    monkeypatch.setattr(server.FASTVLM, "understand", fail)
    monkeypatch.setattr(
        server.FACT_RETRIEVAL,
        "retrieve_for_scan",
        lambda _card, _labels: {
            "label": "cup",
            "facts": ["Cups can hold drinks"],
            "safetyNotes": [],
            "source": "tavily+local",
            "suggestedQuestions": ["What can cups hold?"],
        },
    )
    payload = {
        "image": {
            "mimeType": "image/jpeg",
            "data": base64.b64encode(b"fixture-frame").decode("ascii"),
        },
        "detector": {"label": "cup", "confidence": 0.75, "alternatives": []},
    }

    with running_server() as address:
        status, response = request(address, "POST", "/object/understand", payload)

    assert status == 200
    assert response is not None
    assert response["source"] == "heuristic+tavily"
    assert response["retrievedFacts"]["source"] == "tavily+local"
    assert response["suggestedQuestions"] == ["What can cups hold?"]


def test_retrieval_uses_child_question_and_builds_card_when_card_is_absent(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    observed: dict[str, object] = {}

    def retrieve(
        card: dict,
        labels: list[str],
        question: str,
    ) -> tuple[dict, str]:
        observed.update(card=card, labels=labels, question=question)
        return {"label": "cup", "facts": [], "safetyNotes": [], "source": "local"}, "local"

    monkeypatch.setattr(server.FACT_RETRIEVAL, "retrieve_for_question", retrieve)

    with running_server() as address:
        status, response = request(
            address,
            "POST",
            "/object/retrieve",
            {"objectLabel": "cup", "childQuestion": "  What does this hold?  "},
        )

    assert status == 200
    assert response is not None
    assert response["searchQuestion"] == "What does this hold?"
    assert observed["question"] == "What does this hold?"
    assert observed["labels"] == ["cup", "cup"]
    assert isinstance(observed["card"], dict)


def test_retrieval_accepts_safe_short_search_question(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    observed: list[str] = []

    def retrieve(_card: dict, _labels: list[str], question: str) -> tuple[dict, str]:
        observed.append(question)
        return {"label": "cup", "facts": [], "safetyNotes": [], "source": "local"}, "local"

    monkeypatch.setattr(server.FACT_RETRIEVAL, "retrieve_for_question", retrieve)

    with running_server() as address:
        status, response = request(
            address,
            "POST",
            "/object/retrieve",
            {"objectLabel": "cup", "searchQuestion": "What can it hold?"},
        )

    assert status == 200
    assert response is not None
    assert response["searchQuestion"] == "What can it hold?"
    assert observed == ["What can it hold?"]


@pytest.mark.parametrize("path", ["/object/understand", "/object/sticker"])
def test_invalid_base64_returns_json_bad_request(
    path: str,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server.STICKER, "require_available", lambda: None)
    payload = {"image": {"mimeType": "image/jpeg", "data": "%%%not-base64%%%"}}

    with running_server() as address:
        status, response = request(address, "POST", path, payload)

    assert status == 400
    assert response is not None
    assert set(response) == {"error"}


def test_sticker_generation_failure_returns_json_bad_request(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(server.STICKER, "require_available", lambda: None)
    monkeypatch.setattr(
        server.STICKER,
        "generate",
        lambda _image: (_ for _ in ()).throw(RuntimeError("fixture inference failed")),
    )
    payload = {
        "image": {
            "mimeType": "image/jpeg",
            "data": base64.b64encode(b"fixture-image").decode("ascii"),
        }
    }

    with running_server() as address:
        status, response = request(address, "POST", "/object/sticker", payload)

    assert status == 400
    assert response == {"error": "fixture inference failed"}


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
        short_unsafe_status, short_unsafe = request(
            address,
            "POST",
            "/object/retrieve",
            {"objectLabel": "cup", "searchQuestion": "Buy it?"},
        )

    assert missing_status == 400
    assert missing is not None and "Missing searchQuestion" in missing["error"]
    assert unsafe_status == 400
    assert unsafe is not None and "Unsafe searchQuestion" in unsafe["error"]
    assert short_unsafe_status == 400
    assert short_unsafe is not None and "Unsafe searchQuestion" in short_unsafe["error"]


def test_given_no_sticker_backend_when_requested_then_returns_not_implemented(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    fake_sticker_module = SimpleNamespace(available=lambda: False)
    monkeypatch.setitem(
        sys.modules,
        "kida_server.adapters.sticker_backend",
        fake_sticker_module,
    )
    monkeypatch.setattr(server.STICKER, "_module", None)

    with running_server() as address:
        status, payload = request(address, "POST", "/object/sticker", {})

    assert status == 501
    assert payload == {"error": "sticker backend not installed (pip install -r Server/requirements-sticker.txt)"}
