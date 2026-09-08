"""Transport contracts for the injected HTTP handler."""

from __future__ import annotations

import http.client
import threading
from contextlib import contextmanager
from typing import Iterator

from kida_server.api.handler import HTTPRequest, HTTPResponse, make_handler


@contextmanager
def running_server(application: object) -> Iterator[tuple[str, int]]:
    from http.server import ThreadingHTTPServer

    handler = make_handler(application)
    httpd = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    httpd.daemon_threads = True
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    try:
        yield httpd.server_address
    finally:
        httpd.shutdown()
        httpd.server_close()
        thread.join(timeout=2)


class RecordingApplication:
    def __init__(self) -> None:
        self.requests: list[HTTPRequest] = []

    def handle(self, request: HTTPRequest) -> HTTPResponse:
        self.requests.append(request)
        assert request.body == b'{"name":"Kida"}'
        return HTTPResponse(
            status=202,
            headers=(("Content-Type", "application/test"), ("X-Kida-Test", "forwarded")),
            body=b"accepted",
        )


def test_handler_forwards_request_and_emits_application_response() -> None:
    application = RecordingApplication()

    with running_server(application) as address:
        connection = http.client.HTTPConnection(*address, timeout=2)
        connection.request(
            "POST",
            "/transport-test?mode=exact",
            body=b'{"name":"Kida"}',
            headers={
                "Content-Length": "15",
                "Content-Type": "application/json",
                "X-Kida-Request": "forwarded",
            },
        )
        response = connection.getresponse()
        body = response.read()
        connection.close()

    assert len(application.requests) == 1
    observed = application.requests[0]
    assert observed.method == "POST"
    assert observed.path == "/transport-test?mode=exact"
    assert observed.header("Content-Type") == "application/json"
    assert observed.header("X-Kida-Request") == "forwarded"
    assert response.status == 202
    assert response.getheader("Content-Type") == "application/test"
    assert response.getheader("X-Kida-Test") == "forwarded"
    assert body == b"accepted"


def test_handler_keeps_body_lazy_until_application_reads_it() -> None:
    class HeaderOnlyApplication:
        def handle(self, request: HTTPRequest) -> HTTPResponse:
            assert request.method == "POST"
            assert request.header("Content-Length") == "not-a-number"
            return HTTPResponse(
                status=401,
                headers=(("Content-Length", "12"),),
                body=b"unauthorized",
            )

    with running_server(HeaderOnlyApplication()) as address:
        connection = http.client.HTTPConnection(*address, timeout=2)
        connection.request(
            "POST",
            "/protected",
            body=b"ignored",
            headers={"Content-Length": "not-a-number"},
        )
        response = connection.getresponse()
        body = response.read()
        connection.close()

    assert response.status == 401
    assert body == b"unauthorized"
