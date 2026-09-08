"""Sticker-generation and warm-up application-service contracts."""

from __future__ import annotations

import base64
import threading
from concurrent.futures import ThreadPoolExecutor
from typing import Any, Callable

import pytest

from kida_server.api.schemas import StickerRequest
from kida_server.services.sticker_generation import (
    StickerBackendNotInstalled,
    StickerGenerationService,
    StickerModuleUnavailable,
    StickerUnavailableError,
)


class FakeStickerAdapter:
    def __init__(
        self,
        *,
        available: bool = True,
        require_error: Exception | None = None,
        generate_error: Exception | None = None,
        warmup_outcome: bool | Exception = True,
    ) -> None:
        self.available = available
        self.require_error = require_error
        self.generate_error = generate_error
        self.warmup_outcome = warmup_outcome
        self.require_calls = 0
        self.generate_calls: list[bytes] = []
        self.warmup_calls: list[bool] = []

    @property
    def is_available(self) -> bool:
        return self.available

    def require_available(self) -> object:
        self.require_calls += 1
        if self.require_error is not None:
            raise self.require_error
        return object()

    def generate(self, image_bytes: bytes) -> tuple[bytes, tuple[int, int]]:
        self.generate_calls.append(image_bytes)
        if self.generate_error is not None:
            raise self.generate_error
        return b"fixture-png", (20, 10)

    def warm_up(self, run_inference: bool = True) -> bool:
        self.warmup_calls.append(run_inference)
        if isinstance(self.warmup_outcome, Exception):
            raise self.warmup_outcome
        return self.warmup_outcome


def make_service(
    *,
    adapter: FakeStickerAdapter | None = None,
    warmup_enabled: bool = True,
    clock: Callable[[], float] | None = None,
    log: Callable[[str], None] | None = None,
    start_thread: Callable[[Callable[[], None]], None] | None = None,
) -> tuple[StickerGenerationService, FakeStickerAdapter]:
    adapter = adapter or FakeStickerAdapter()
    service = StickerGenerationService(
        adapter=adapter,
        model_source=lambda: "fixture-model",
        warmup_enabled=lambda: warmup_enabled,
        clock=clock or (lambda: 10.0),
        log=log or (lambda _message: None),
        start_thread=start_thread or (lambda target: target()),
    )
    return service, adapter


@pytest.mark.parametrize(
    ("error", "message"),
    [
        (
            StickerModuleUnavailable("fixture module missing"),
            "sticker backend unavailable: fixture module missing",
        ),
        (
            StickerBackendNotInstalled("fixture backend absent"),
            "fixture backend absent",
        ),
    ],
)
def test_availability_failures_map_to_exact_public_messages(
    error: Exception,
    message: str,
) -> None:
    service, adapter = make_service(
        adapter=FakeStickerAdapter(require_error=error)
    )

    with pytest.raises(StickerUnavailableError, match=message):
        service.ensure_available()

    assert adapter.require_calls == 1


@pytest.mark.parametrize(
    "payload",
    [
        {},
        {"image": {}},
        {"image": {"data": "%%%not-base64%%%"}},
    ],
)
def test_request_validation_stays_before_generation(
    payload: dict[str, Any],
) -> None:
    service, adapter = make_service()

    with pytest.raises(Exception):
        request = StickerRequest.from_payload(payload)
        service.generate(request)

    assert adapter.generate_calls == []


def test_generation_returns_image_metadata_and_model_source() -> None:
    service, adapter = make_service()
    request = StickerRequest(image_bytes=b"fixture-image")

    result = service.generate(request)

    assert adapter.generate_calls == [b"fixture-image"]
    assert result.png == b"fixture-png"
    assert result.width == 20
    assert result.height == 10
    assert result.source == "fixture-model"
    assert base64.b64encode(result.png).decode("ascii") == "Zml4dHVyZS1wbmc="


def test_generation_failure_propagates_for_existing_http_error_mapping() -> None:
    service, _adapter = make_service(
        adapter=FakeStickerAdapter(
            generate_error=RuntimeError("fixture inference failed")
        )
    )

    with pytest.raises(RuntimeError, match="fixture inference failed"):
        service.generate(StickerRequest(image_bytes=b"fixture-image"))


def test_disabled_warmup_records_status_without_starting_thread() -> None:
    queued: list[Callable[[], None]] = []
    logs: list[str] = []
    service, adapter = make_service(
        warmup_enabled=False,
        log=logs.append,
        start_thread=queued.append,
    )

    service.start_warmup()

    assert service.status == {
        "enabled": False,
        "status": "disabled",
        "seconds": None,
        "error": None,
    }
    assert queued == []
    assert adapter.warmup_calls == []
    assert logs == []


@pytest.mark.parametrize(
    ("outcome", "expected_status", "expected_error", "expected_log"),
    [
        (
            True,
            "ready",
            None,
            "Sticker warmup ready in 0.125s",
        ),
        (
            False,
            "unavailable",
            "sticker backend not installed",
            "Sticker warmup skipped: backend unavailable",
        ),
        (
            RuntimeError("fixture warmup failed"),
            "failed",
            "fixture warmup failed",
            "Sticker warmup failed after 0.125s: fixture warmup failed",
        ),
    ],
)
def test_warmup_records_running_then_terminal_state(
    outcome: bool | Exception,
    expected_status: str,
    expected_error: str | None,
    expected_log: str,
) -> None:
    queued: list[Callable[[], None]] = []
    logs: list[str] = []
    times = iter([10.0, 10.1254])
    service, adapter = make_service(
        adapter=FakeStickerAdapter(warmup_outcome=outcome),
        clock=lambda: next(times),
        log=logs.append,
        start_thread=queued.append,
    )

    service.start_warmup()

    assert service.status == {
        "enabled": True,
        "status": "running",
        "seconds": None,
        "error": None,
    }
    assert len(queued) == 1

    queued[0]()

    assert service.status == {
        "enabled": True,
        "status": expected_status,
        "seconds": 0.125,
        "error": expected_error,
    }
    assert adapter.warmup_calls == [True]
    assert logs == [expected_log]


def test_status_snapshots_are_safe_during_concurrent_warmup_reads() -> None:
    entered = threading.Event()
    release = threading.Event()
    threads: list[threading.Thread] = []

    class BlockingAdapter(FakeStickerAdapter):
        def warm_up(self, run_inference: bool = True) -> bool:
            self.warmup_calls.append(run_inference)
            entered.set()
            assert release.wait(timeout=2)
            return True

    def start_thread(target: Callable[[], None]) -> None:
        thread = threading.Thread(target=target)
        threads.append(thread)
        thread.start()

    times = iter([10.0, 10.25])
    service, _adapter = make_service(
        adapter=BlockingAdapter(),
        clock=lambda: next(times),
        start_thread=start_thread,
    )

    service.start_warmup()
    assert entered.wait(timeout=2)

    with ThreadPoolExecutor(max_workers=8) as executor:
        snapshots = list(executor.map(lambda _index: service.status, range(32)))

    assert all(snapshot["status"] == "running" for snapshot in snapshots)
    snapshots[0]["status"] = "tampered"
    assert service.status["status"] == "running"

    release.set()
    threads[0].join(timeout=2)
    assert not threads[0].is_alive()
    assert service.status["status"] == "ready"
