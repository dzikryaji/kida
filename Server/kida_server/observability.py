"""Small allowlisted JSON diagnostics that never serialize request data."""

from __future__ import annotations

from collections.abc import Callable
import json
import re
import sys
import threading
from typing import Any
from urllib.parse import urlsplit


DiagnosticSink = Callable[[str], None]
_IDENTIFIER = re.compile(r"[a-z0-9_.-]{1,64}")
_METHOD = re.compile(r"[A-Z]{1,16}")


def _identifier(value: str) -> str:
    return value if _IDENTIFIER.fullmatch(value) else "unknown"


def _method(value: str) -> str:
    candidate = value.upper()
    return candidate if _METHOD.fullmatch(candidate) else "UNKNOWN"


def _path(value: str) -> str:
    try:
        path = urlsplit(value).path
    except ValueError:
        return "/invalid"
    if not path.startswith("/"):
        return "/invalid"
    cleaned = re.sub(r"[^A-Za-z0-9/_.~-]", "_", path)
    return cleaned[:160] or "/"


class SafeDiagnostics:
    """Emit only explicit operational metadata through an injected sink."""

    def __init__(self, sink: DiagnosticSink) -> None:
        self._sink = sink
        self._lock = threading.Lock()

    def request(self, *, method: str, path: str, status: int) -> None:
        self._emit(
            event="http_request",
            method=_method(method),
            path=_path(path),
            status=int(status),
        )

    def provider_fallback(
        self,
        *,
        provider: str,
        fallback: str,
        error: Exception | None = None,
    ) -> None:
        fields: dict[str, Any] = {
            "provider": _identifier(provider),
            "fallback": _identifier(fallback),
        }
        if error is not None:
            fields["errorType"] = type(error).__name__
        self._emit(event="provider_fallback", **fields)

    def failure(
        self,
        *,
        component: str,
        operation: str,
        error: Exception,
        status: int | None = None,
    ) -> None:
        fields: dict[str, Any] = {
            "component": _identifier(component),
            "operation": _identifier(operation),
            "errorType": type(error).__name__,
        }
        if status is not None:
            fields["status"] = int(status)
        self._emit(event="dependency_failure", **fields)

    def warmup(
        self,
        *,
        component: str,
        status: str,
        seconds: float | None = None,
    ) -> None:
        fields: dict[str, Any] = {
            "component": _identifier(component),
            "status": _identifier(status),
        }
        if seconds is not None:
            fields["seconds"] = round(float(seconds), 3)
        self._emit(event="warmup", **fields)

    def backend_selected(self, *, component: str, backend: str) -> None:
        self._emit(
            event="backend_selected",
            component=_identifier(component),
            backend=_identifier(backend),
        )

    def _emit(self, *, event: str, **fields: Any) -> None:
        payload = {"event": _identifier(event), **fields}
        line = json.dumps(payload, sort_keys=True, separators=(",", ":"))
        with self._lock:
            self._sink(line)


def stderr_diagnostics() -> SafeDiagnostics:
    return SafeDiagnostics(lambda line: print(line, file=sys.stderr))
