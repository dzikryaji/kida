"""Pure authentication and route-dispatch contracts."""

from __future__ import annotations

import pytest

from kida_server.api.auth import UNAUTHORIZED_MESSAGE, is_authorized
from kida_server.api.routes import Route, is_protected, route_for
from kida_server.api.schemas import error_response


@pytest.mark.parametrize(
    ("method", "path", "expected"),
    [
        ("GET", "/health", Route.HEALTH),
        ("POST", "/object/understand", Route.UNDERSTAND),
        ("POST", "/object/retrieve", Route.RETRIEVE),
        ("POST", "/object/sticker", Route.STICKER),
    ],
)
def test_exact_method_and_path_select_known_route(
    method: str,
    path: str,
    expected: Route,
) -> None:
    assert route_for(method, path) is expected


@pytest.mark.parametrize(
    ("method", "path"),
    [
        ("GET", "/missing"),
        ("POST", "/missing"),
        ("GET", "/object/understand"),
        ("POST", "/health"),
        ("PUT", "/object/retrieve"),
        ("post", "/object/retrieve"),
        ("POST", "/object/retrieve/"),
        ("POST", "/object/retrieve?question=1"),
    ],
)
def test_unknown_method_or_path_has_no_route(method: str, path: str) -> None:
    assert route_for(method, path) is None


def test_health_is_open_and_all_object_routes_are_protected() -> None:
    assert is_protected(Route.HEALTH) is False
    assert is_protected(Route.UNDERSTAND) is True
    assert is_protected(Route.RETRIEVE) is True
    assert is_protected(Route.STICKER) is True


@pytest.mark.parametrize(
    ("authorization_header", "token_header"),
    [
        ("", ""),
        ("Bearer anything", ""),
        ("", "anything"),
        ("wrong", "also-wrong"),
    ],
)
def test_empty_configured_token_keeps_routes_open(
    authorization_header: str,
    token_header: str,
) -> None:
    assert is_authorized(
        configured_token="",
        authorization_header=authorization_header,
        token_header=token_header,
    )


@pytest.mark.parametrize(
    ("authorization_header", "token_header"),
    [
        ("Bearer fixture-token", ""),
        ("", "fixture-token"),
        ("Bearer wrong", "fixture-token"),
        ("Bearer fixture-token", "wrong"),
    ],
)
def test_bearer_and_custom_token_are_equivalent(
    authorization_header: str,
    token_header: str,
) -> None:
    assert is_authorized(
        configured_token="fixture-token",
        authorization_header=authorization_header,
        token_header=token_header,
    )


@pytest.mark.parametrize(
    ("authorization_header", "token_header"),
    [
        ("", ""),
        ("fixture-token", ""),
        ("bearer fixture-token", ""),
        ("Bearer wrong", ""),
        ("Bearer fixture-token ", ""),
        ("", "wrong"),
        ("", " fixture-token"),
    ],
)
def test_missing_wrong_or_nonexact_tokens_are_rejected(
    authorization_header: str,
    token_header: str,
) -> None:
    assert not is_authorized(
        configured_token="fixture-token",
        authorization_header=authorization_header,
        token_header=token_header,
    )


def test_unauthorized_message_keeps_exact_json_contract() -> None:
    assert UNAUTHORIZED_MESSAGE == "unauthorized"
    assert error_response(UNAUTHORIZED_MESSAGE) == {"error": "unauthorized"}
