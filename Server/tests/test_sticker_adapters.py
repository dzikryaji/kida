"""Focused contracts for the optional sticker adapter and LRU cache."""

from __future__ import annotations

import sys
from types import SimpleNamespace
from typing import Any

import pytest

from sticker_adapter import (
    StickerAdapter,
    StickerBackendNotInstalled,
    StickerModuleUnavailable,
)
from sticker_cache import StickerResultCache


def test_cache_records_hits_misses_and_evicts_least_recently_used() -> None:
    cache = StickerResultCache(max_entries=2)
    first = (b"one", (1, 1))
    second = (b"two", (2, 2))
    third = (b"three", (3, 3))

    assert cache.get("missing") is None
    cache.put("first", first)
    cache.put("second", second)
    assert cache.get("first") == first
    cache.put("third", third)

    assert cache.get("second") is None
    assert cache.get("first") == first
    assert cache.get("third") == third
    assert cache.count == 2
    assert cache.hits == 3
    assert cache.misses == 2


def test_cache_rejects_nonpositive_capacity() -> None:
    with pytest.raises(ValueError, match="max_entries"):
        StickerResultCache(max_entries=0)


def test_adapter_maps_missing_module_without_importing_optional_packages() -> None:
    def missing_loader(_name: str) -> Any:
        raise ImportError("fixture module missing")

    adapter = StickerAdapter(module_loader=missing_loader)

    assert adapter.is_available is False
    with pytest.raises(StickerModuleUnavailable, match="fixture module missing"):
        adapter.generate(b"image")
    with pytest.raises(StickerModuleUnavailable, match="fixture module missing"):
        adapter.warm_up()


def test_adapter_maps_uninstalled_backend_and_skips_generation() -> None:
    calls = 0

    def make_sticker(_image: bytes) -> tuple[bytes, tuple[int, int]]:
        nonlocal calls
        calls += 1
        return b"png", (4, 5)

    module = SimpleNamespace(
        available=lambda: False,
        warm_up=lambda **_kwargs: False,
        make_sticker=make_sticker,
    )
    adapter = StickerAdapter(module_loader=lambda _name: module)

    assert adapter.is_available is False
    with pytest.raises(StickerBackendNotInstalled):
        adapter.generate(b"image")
    assert adapter.warm_up() is False
    assert calls == 0


def test_adapter_forwards_warmup_and_generation_to_available_backend() -> None:
    observed: dict[str, object] = {}
    module = SimpleNamespace(
        available=lambda: True,
        warm_up=lambda **kwargs: observed.setdefault("warmup", kwargs) or True,
        make_sticker=lambda image: (image + b"-png", (12, 8)),
    )
    adapter = StickerAdapter(module_loader=lambda name: observed.setdefault("module", name) and module)

    assert adapter.is_available is True
    assert adapter.warm_up(run_inference=True) is True
    assert adapter.generate(b"fixture") == (b"fixture-png", (12, 8))
    assert observed == {
        "module": "kida_server.adapters.sticker_backend",
        "warmup": {"run_inference": True},
    }


def test_server_sticker_endpoint_uses_adapter_payload_and_preserves_source(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    import base64

    import kida_vlm_server as server
    from test_api import request, running_server

    monkeypatch.setattr(server.STICKER, "require_available", lambda: object())
    monkeypatch.setattr(server.STICKER, "generate", lambda image: (b"fixture-png", (20, 10)))
    monkeypatch.setenv("KIDA_STICKER_MODEL", "fixture-model")
    payload = {
        "image": {
            "mimeType": "image/jpeg",
            "data": base64.b64encode(b"fixture-image").decode("ascii"),
        }
    }

    with running_server() as address:
        status, response = request(address, "POST", "/object/sticker", payload)

    assert status == 200
    assert response == {
        "sticker": {
            "mimeType": "image/png",
            "data": base64.b64encode(b"fixture-png").decode("ascii"),
        },
        "width": 20,
        "height": 10,
        "source": "fixture-model",
    }


def test_sticker_service_uses_cache_before_cutout(monkeypatch: pytest.MonkeyPatch) -> None:
    from kida_server.adapters import sticker_backend

    class FakeImage:
        size = (8, 6)

        def convert(self, _mode: str) -> "FakeImage":
            return self

    class FakeImageModule:
        LANCZOS = object()

        @staticmethod
        def open(_stream: object) -> FakeImage:
            return FakeImage()

    calls = 0

    def cutout(_image: FakeImage) -> object:
        nonlocal calls
        calls += 1
        raise RuntimeError("stop after cache miss")

    sticker_backend._CACHE.clear()
    monkeypatch.setitem(sys.modules, "PIL", SimpleNamespace(Image=FakeImageModule))
    monkeypatch.setattr(sticker_backend, "_cutout_rgba", cutout)

    with pytest.raises(RuntimeError, match="stop after cache miss"):
        sticker_backend.make_sticker(b"same-image", outline=False)
    sticker_backend._CACHE.put(
        sticker_backend.cache_key(b"same-image", 1024, False, None),
        (b"cached-png", (7, 5)),
    )

    assert sticker_backend.make_sticker(b"same-image", outline=False) == (b"cached-png", (7, 5))
    assert calls == 1
def test_adapter_propagates_generation_failure() -> None:
    def fail(_image: bytes) -> tuple[bytes, tuple[int, int]]:
        raise RuntimeError("fixture inference failed")

    module = SimpleNamespace(available=lambda: True, make_sticker=fail)
    adapter = StickerAdapter(module_loader=lambda _name: module)

    with pytest.raises(RuntimeError, match="fixture inference failed"):
        adapter.generate(b"image")


def test_server_warmup_disabled_preserves_status(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    import kida_vlm_server as server

    monkeypatch.setenv("KIDA_STICKER_WARMUP", "0")
    server.start_sticker_warmup()

    assert server.STICKER_SERVICE.status == {
        "enabled": False,
        "status": "disabled",
        "seconds": None,
        "error": None,
    }


@pytest.mark.parametrize(
    ("outcome", "expected_status", "expected_error"),
    [
        (True, "ready", None),
        (False, "unavailable", "sticker backend not installed"),
        (RuntimeError("fixture warmup failed"), "failed", "fixture warmup failed"),
    ],
)
def test_server_warmup_records_ready_unavailable_and_failure(
    monkeypatch: pytest.MonkeyPatch,
    outcome: object,
    expected_status: str,
    expected_error: str | None,
) -> None:
    import kida_vlm_server as server

    class ImmediateThread:
        def __init__(self, target: object, **_kwargs: object) -> None:
            self.target = target

        def start(self) -> None:
            self.target()  # type: ignore[operator]

    def warm_up(**_kwargs: object) -> bool:
        if isinstance(outcome, Exception):
            raise outcome
        return bool(outcome)

    monkeypatch.setenv("KIDA_STICKER_WARMUP", "1")
    monkeypatch.setattr(server.STICKER, "warm_up", warm_up)
    monkeypatch.setattr(server.threading, "Thread", ImmediateThread)
    server.start_sticker_warmup()

    status = server.STICKER_SERVICE.status
    assert status["enabled"] is True
    assert status["status"] == expected_status
    assert status["error"] == expected_error
    assert isinstance(status["seconds"], float)
 
