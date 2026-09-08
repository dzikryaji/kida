"""Package ownership and preserved optional sticker-backend contracts."""

from __future__ import annotations

import sys
from concurrent.futures import ThreadPoolExecutor
from types import SimpleNamespace
from typing import Any

import pytest

import sticker_adapter as legacy_adapter
import sticker_cache as legacy_cache
import sticker_service as legacy_backend

from kida_server.adapters import sticker_backend
from kida_server.adapters.sticker import StickerAdapter
from kida_server.adapters.sticker_cache import StickerResultCache


def test_legacy_sticker_modules_are_identity_preserving_facades() -> None:
    assert legacy_adapter.StickerAdapter is StickerAdapter
    assert legacy_cache.StickerResultCache is StickerResultCache
    assert legacy_backend.available is sticker_backend.available
    assert legacy_backend.warm_up is sticker_backend.warm_up
    assert legacy_backend.make_sticker is sticker_backend.make_sticker
    assert legacy_backend.cache_key is sticker_backend.cache_key


def test_adapter_lazily_loads_package_backend_once() -> None:
    loaded: list[str] = []
    module = SimpleNamespace(
        available=lambda: True,
        warm_up=lambda **_kwargs: True,
        make_sticker=lambda image: (image + b"-png", (3, 2)),
    )
    adapter = StickerAdapter(
        module_loader=lambda name: loaded.append(name) or module,
    )

    assert loaded == []
    assert adapter.is_available is True
    assert adapter.warm_up(run_inference=False) is True
    assert adapter.generate(b"image") == (b"image-png", (3, 2))
    assert loaded == ["kida_server.adapters.sticker_backend"]


def test_cache_remains_thread_safe_and_bounded() -> None:
    cache = StickerResultCache(max_entries=32)

    def write_and_read(index: int) -> tuple[bytes, tuple[int, int]] | None:
        value = (str(index).encode(), (index, index))
        cache.put(str(index), value)
        return cache.get(str(index))

    with ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(write_and_read, range(32)))

    assert all(result is not None for result in results)
    assert cache.count == 32
    assert cache.hits == 32
    assert cache.misses == 0


def test_backend_selection_preserves_forced_and_automatic_order(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(sticker_backend, "_BACKEND", None)
    monkeypatch.setattr(sticker_backend, "_torch_ok", lambda: True)
    monkeypatch.setenv("KIDA_STICKER_BACKEND", "rembg")

    assert sticker_backend._backend() == "rembg"

    monkeypatch.setattr(sticker_backend, "_BACKEND", None)
    monkeypatch.setenv("KIDA_STICKER_BACKEND", "unsupported")
    assert sticker_backend._backend() == "torch"


def test_rembg_session_preserves_model_and_provider_defaults(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    calls: list[tuple[str, dict[str, Any]]] = []

    def new_session(model: str, **kwargs: Any) -> object:
        calls.append((model, kwargs))
        return object()

    monkeypatch.setattr(sticker_backend, "_SESSION", None)
    monkeypatch.delenv("KIDA_STICKER_MODEL", raising=False)
    monkeypatch.delenv("KIDA_STICKER_PROVIDERS", raising=False)
    monkeypatch.setitem(sys.modules, "rembg", SimpleNamespace(new_session=new_session))

    session = sticker_backend._session()

    assert session is sticker_backend._SESSION
    assert calls == [
        ("birefnet-general-lite", {"providers": ["CPUExecutionProvider"]})
    ]


def test_rembg_session_falls_back_when_requested_providers_fail(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    calls: list[tuple[str, dict[str, Any]]] = []
    fallback = object()

    def new_session(model: str, **kwargs: Any) -> object:
        calls.append((model, kwargs))
        if kwargs:
            raise RuntimeError("fixture provider failed")
        return fallback

    monkeypatch.setattr(sticker_backend, "_SESSION", None)
    monkeypatch.setenv("KIDA_STICKER_MODEL", "fixture-model")
    monkeypatch.setenv(
        "KIDA_STICKER_PROVIDERS",
        " CoreMLExecutionProvider, CPUExecutionProvider ",
    )
    monkeypatch.setitem(sys.modules, "rembg", SimpleNamespace(new_session=new_session))

    assert sticker_backend._session() is fallback
    assert calls == [
        (
            "fixture-model",
            {"providers": ["CoreMLExecutionProvider", "CPUExecutionProvider"]},
        ),
        ("fixture-model", {}),
    ]


def test_torch_model_preserves_repository_and_mps_preference(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    observed: dict[str, Any] = {}

    class FakeModel:
        def eval(self) -> "FakeModel":
            return self

        def float(self) -> "FakeModel":
            return self

        def to(self, device: str) -> "FakeModel":
            observed["device"] = device
            return self

    class AutoModel:
        @staticmethod
        def from_pretrained(repo: str, **kwargs: Any) -> FakeModel:
            observed["repo"] = repo
            observed["kwargs"] = kwargs
            return FakeModel()

    fake_torch = SimpleNamespace(
        backends=SimpleNamespace(mps=SimpleNamespace(is_available=lambda: True)),
        cuda=SimpleNamespace(is_available=lambda: True),
    )
    monkeypatch.setattr(sticker_backend, "_TORCH_MODEL", None)
    monkeypatch.delenv("KIDA_STICKER_TORCH_MODEL", raising=False)
    monkeypatch.setitem(sys.modules, "torch", fake_torch)
    monkeypatch.setitem(
        sys.modules,
        "transformers",
        SimpleNamespace(AutoModelForImageSegmentation=AutoModel),
    )

    model, device = sticker_backend._torch_model()

    assert isinstance(model, FakeModel)
    assert device == "mps"
    assert observed == {
        "repo": "ZhengPeng7/BiRefNet",
        "kwargs": {"trust_remote_code": True},
        "device": "mps",
    }


def test_torch_cutout_failure_falls_back_to_rembg(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    observed: dict[str, Any] = {}
    fallback = object()

    class FakeRemoved:
        def convert(self, mode: str) -> object:
            observed["mode"] = mode
            return fallback

    def remove(image: object, **kwargs: Any) -> FakeRemoved:
        observed["image"] = image
        observed["kwargs"] = kwargs
        return FakeRemoved()

    image = SimpleNamespace(convert=lambda _mode: SimpleNamespace())
    session = object()
    monkeypatch.setattr(sticker_backend, "_backend", lambda: "torch")
    monkeypatch.setattr(
        sticker_backend,
        "_torch_matte",
        lambda _image: (_ for _ in ()).throw(RuntimeError("fixture torch failure")),
    )
    monkeypatch.setattr(sticker_backend, "_session", lambda: session)
    monkeypatch.setitem(sys.modules, "rembg", SimpleNamespace(remove=remove))

    assert sticker_backend._cutout_rgba(image) is fallback
    assert observed == {
        "image": image,
        "kwargs": {"session": session, "post_process_mask": True},
        "mode": "RGBA",
    }


def test_cache_key_preserves_all_generation_options() -> None:
    base = sticker_backend.cache_key(b"image", 1024, True, None)

    assert base == sticker_backend.cache_key(b"image", 1024, True, None)
    assert base != sticker_backend.cache_key(b"image", 512, True, None)
    assert base != sticker_backend.cache_key(b"image", 1024, False, None)
    assert base != sticker_backend.cache_key(b"image", 1024, True, 7)
