"""Dependency-light HTTP transport adapter."""

from __future__ import annotations

from collections.abc import Callable, Mapping
from dataclasses import dataclass, field
from http.server import BaseHTTPRequestHandler
import json
from typing import Any, Protocol

from kida_server.observability import SafeDiagnostics, stderr_diagnostics


@dataclass
class HTTPRequest:
    """HTTP input with lazy body loading so applications control read precedence."""

    method: str
    path: str
    headers: tuple[tuple[str, str], ...]
    _body_reader: Callable[[], bytes] = field(repr=False)
    _body: bytes = field(default=b"", init=False, repr=False)
    _body_loaded: bool = field(default=False, init=False, repr=False)

    def header(self, name: str, default: str = "") -> str:
        expected = name.casefold()
        for header_name, value in self.headers:
            if header_name.casefold() == expected:
                return value
        return default

    @property
    def body(self) -> bytes:
        if not self._body_loaded:
            self._body = self._body_reader()
            self._body_loaded = True
        return self._body

    def json(self) -> dict[str, Any]:
        return json.loads(self.body.decode("utf-8"))


@dataclass(frozen=True)
class HTTPResponse:
    """Raw HTTP output returned by an injected application."""

    status: int = 200
    headers: tuple[tuple[str, str], ...] = ()
    body: bytes = b""
    send_error: bool = False

    @classmethod
    def error(cls, status: int) -> "HTTPResponse":
        return cls(status=status, send_error=True)


class HTTPApplication(Protocol):
    def handle(self, request: HTTPRequest) -> HTTPResponse: ...


def json_response(
    payload: Mapping[str, Any],
    status: int = 200,
) -> HTTPResponse:
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    return HTTPResponse(
        status=status,
        headers=(
            ("Content-Type", "application/json; charset=utf-8"),
            ("Content-Length", str(len(data))),
        ),
        body=data,
    )


def make_handler(
    application: HTTPApplication,
    *,
    server_version: str = "KidaVLM/0.1",
    diagnostics: SafeDiagnostics | None = None,
) -> type[BaseHTTPRequestHandler]:
    """Bind one application to a standard-library HTTP transport."""

    selected_diagnostics = diagnostics or stderr_diagnostics()

    class ApplicationHTTPHandler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            self._dispatch()

        def do_POST(self) -> None:
            self._dispatch()

        def _dispatch(self) -> None:
            request = HTTPRequest(
                method=self.command,
                path=self.path,
                headers=tuple(self.headers.items()),
                _body_reader=self._read_body,
            )
            response = application.handle(request)
            selected_diagnostics.request(
                method=request.method,
                path=request.path,
                status=response.status,
            )
            if response.send_error:
                self.send_error(response.status)
                return

            self.send_response(response.status)
            for name, value in response.headers:
                self.send_header(name, value)
            self.end_headers()
            self.wfile.write(response.body)

        def _read_body(self) -> bytes:
            length = int(self.headers.get("Content-Length", "0"))
            return self.rfile.read(length)

        def log_message(self, format: str, *args: Any) -> None:
            # Standard handler logging includes raw request targets. Structured
            # diagnostics above deliberately omit query strings and request bodies.
            return None

    ApplicationHTTPHandler.server_version = server_version
    ApplicationHTTPHandler.__name__ = "ApplicationHTTPHandler"
    return ApplicationHTTPHandler
