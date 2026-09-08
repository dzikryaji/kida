"""Composition-root, startup, and compatibility-entry-point contracts."""

from __future__ import annotations

import json
from types import SimpleNamespace
from typing import Any

import kida_vlm_server as legacy_server
import pytest

from kida_server import app
from kida_server.api.handler import HTTPRequest
from kida_server.config import ServerConfiguration


def configuration(**overrides: object) -> ServerConfiguration:
    values = {
        "host": "127.0.0.1",
        "port": 9090,
        "token": "fixture-token",
        "fastvlm_timeout": 31.5,
        "fastvlm_command": "fixture-runner",
        "vlm_source": "fixture-vlm",
        "tavily_api_key": "",
        "tavily_timeout": 2.5,
        "tavily_cache_ttl": 60.0,
        "sticker_warmup": True,
        "sticker_model": "fixture-sticker",
    }
    values.update(overrides)
    return ServerConfiguration(**values)


def request(method: str, path: str, headers: tuple[tuple[str, str], ...] = ()) -> HTTPRequest:
    return HTTPRequest(method=method, path=path, headers=headers, _body_reader=lambda: b"")


def test_legacy_entry_point_reexports_package_composition_identities() -> None:
    assert legacy_server is app
    assert legacy_server.KidaApplication is app.KidaApplication
    assert legacy_server.KIDA_APPLICATION is app.KIDA_APPLICATION
    assert legacy_server.KidaVLMHandler is app.KidaVLMHandler
    assert legacy_server.FACT_RETRIEVAL is app.FACT_RETRIEVAL
    assert legacy_server.STICKER_SERVICE is app.STICKER_SERVICE
    assert legacy_server.main is app.main


def test_build_application_uses_injected_health_dependencies_without_http() -> None:
    fact_retrieval = SimpleNamespace(fact_count=11, remote_is_configured=True)
    sticker_generation = SimpleNamespace(
        is_available=True,
        status={"enabled": True, "status": "ready", "seconds": 0.25, "error": None},
    )
    application = app.build_application(
        configuration_provider=lambda: configuration(),
        fact_retrieval=fact_retrieval,
        understanding_service_factory=lambda _timeout: object(),
        question_retrieval_service=object(),
        sticker_generation_service=sticker_generation,
        token_provider=lambda: "",
        vlm_timeout_provider=lambda: 20.0,
    )

    response = application.handle(request("GET", "/health"))

    assert response.status == 200
    assert json.loads(response.body) == {
        "ok": True,
        "fastVLMConfigured": True,
        "vlmSource": "fixture-vlm",
        "facts": 11,
        "tavilyConfigured": True,
        "stickerBackend": True,
        "stickerWarmup": {
            "enabled": True,
            "status": "ready",
            "seconds": 0.25,
            "error": None,
        },
    }


def test_injected_application_preserves_auth_without_server_globals() -> None:
    application = app.build_application(
        configuration_provider=lambda: configuration(),
        fact_retrieval=SimpleNamespace(fact_count=0, remote_is_configured=False),
        understanding_service_factory=lambda _timeout: object(),
        question_retrieval_service=object(),
        sticker_generation_service=SimpleNamespace(is_available=False, status={}),
        token_provider=lambda: "fixture-token",
        vlm_timeout_provider=lambda: 20.0,
    )

    missing = application.handle(request("POST", "/object/retrieve"))
    accepted = application.handle(
        request(
            "POST",
            "/object/retrieve",
            (("Authorization", "Bearer fixture-token"),),
        )
    )

    assert missing.status == 401
    assert json.loads(missing.body) == {"error": "unauthorized"}
    assert accepted.status == 400


def test_run_server_preserves_bind_settings_output_warmup_and_interrupt() -> None:
    observed: dict[str, Any] = {}
    outputs: list[str] = []
    warmups: list[str] = []

    class Handler:
        token = ""
        fastvlm_timeout = 0.0

    class FakeServer:
        def __init__(self, address: tuple[str, int], handler: object) -> None:
            observed["address"] = address
            observed["handler"] = handler

        def serve_forever(self) -> None:
            observed["served"] = True
            raise KeyboardInterrupt

    app.run_server(
        configuration(),
        handler=Handler,
        server_factory=FakeServer,
        start_warmup=lambda: warmups.append("started"),
        output=outputs.append,
    )

    assert Handler.token == "fixture-token"
    assert Handler.fastvlm_timeout == 31.5
    assert observed == {
        "address": ("127.0.0.1", 9090),
        "handler": Handler,
        "served": True,
    }
    assert warmups == ["started"]
    assert outputs == [
        "Kida VLM server listening on http://127.0.0.1:9090",
        "FastVLM command configured: True",
        "\nStopping Kida VLM server.",
    ]


def test_main_forwards_cli_overrides_to_run_server(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    observed: list[ServerConfiguration] = []
    monkeypatch.setattr(app, "run_server", observed.append)

    app.main([
        "--host", "cli-host",
        "--port", "9191",
        "--token", "cli-token",
        "--fastvlm-timeout", "44",
    ])

    assert len(observed) == 1
    assert observed[0].host == "cli-host"
    assert observed[0].port == 9191
    assert observed[0].token == "cli-token"
    assert observed[0].fastvlm_timeout == 44.0
