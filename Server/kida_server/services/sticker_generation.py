"""Sticker generation and warm-up orchestration independent of HTTP."""

from __future__ import annotations

import threading
from collections.abc import Callable
from dataclasses import dataclass
from typing import Any, Protocol


class StickerModuleUnavailable(RuntimeError):
    """The optional sticker module itself could not be imported."""


class StickerBackendNotInstalled(RuntimeError):
    """The sticker module loaded but no supported backend is installed."""


class StickerUnavailableError(RuntimeError):
    """Public application error for an unavailable sticker tier."""


class StickerRequest(Protocol):
    image_bytes: bytes


class StickerBackend(Protocol):
    @property
    def is_available(self) -> bool:
        ...

    def require_available(self) -> Any:
        ...

    def generate(self, image_bytes: bytes) -> tuple[bytes, tuple[int, int]]:
        ...

    def warm_up(self, run_inference: bool = True) -> bool:
        ...


@dataclass(frozen=True)
class StickerGenerationResult:
    png: bytes
    width: int
    height: int
    source: str


class StickerGenerationService:
    def __init__(
        self,
        *,
        adapter: StickerBackend,
        model_source: Callable[[], str],
        warmup_enabled: Callable[[], bool],
        clock: Callable[[], float],
        log: Callable[[str], None],
        start_thread: Callable[[Callable[[], None]], None],
    ) -> None:
        self._adapter = adapter
        self._model_source = model_source
        self._warmup_enabled = warmup_enabled
        self._clock = clock
        self._log = log
        self._start_thread = start_thread
        self._status_lock = threading.Lock()
        self._status: dict[str, Any] = {
            "enabled": False,
            "status": "idle",
            "seconds": None,
            "error": None,
        }

    @property
    def is_available(self) -> bool:
        return self._adapter.is_available

    @property
    def status(self) -> dict[str, Any]:
        with self._status_lock:
            return dict(self._status)

    def ensure_available(self) -> None:
        try:
            self._adapter.require_available()
        except StickerModuleUnavailable as error:
            raise StickerUnavailableError(
                f"sticker backend unavailable: {error}"
            ) from error
        except StickerBackendNotInstalled as error:
            raise StickerUnavailableError(str(error)) from error

    def generate(
        self,
        request: StickerRequest,
    ) -> StickerGenerationResult:
        png, (width, height) = self._adapter.generate(request.image_bytes)
        return StickerGenerationResult(
            png=png,
            width=width,
            height=height,
            source=self._model_source(),
        )

    def start_warmup(self) -> None:
        if not self._warmup_enabled():
            self._replace_status(
                enabled=False,
                status="disabled",
                seconds=None,
                error=None,
            )
            return

        self._replace_status(
            enabled=True,
            status="running",
            seconds=None,
            error=None,
        )
        self._start_thread(self._run_warmup)

    def _run_warmup(self) -> None:
        started = self._clock()
        try:
            if not self._adapter.warm_up(run_inference=True):
                self._replace_status(
                    enabled=True,
                    status="unavailable",
                    seconds=round(self._clock() - started, 3),
                    error="sticker backend not installed",
                )
                self._log("Sticker warmup skipped: backend unavailable")
                return

            elapsed = round(self._clock() - started, 3)
            self._replace_status(
                enabled=True,
                status="ready",
                seconds=elapsed,
                error=None,
            )
            self._log(f"Sticker warmup ready in {elapsed:.3f}s")
        except Exception as error:
            elapsed = round(self._clock() - started, 3)
            self._replace_status(
                enabled=True,
                status="failed",
                seconds=elapsed,
                error=str(error),
            )
            self._log(
                f"Sticker warmup failed after {elapsed:.3f}s: {error}"
            )

    def _replace_status(
        self,
        *,
        enabled: bool,
        status: str,
        seconds: float | None,
        error: str | None,
    ) -> None:
        with self._status_lock:
            self._status = {
                "enabled": enabled,
                "status": status,
                "seconds": seconds,
                "error": error,
            }
