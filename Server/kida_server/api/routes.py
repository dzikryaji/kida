"""Exact HTTP route recognition independent of transport."""

from __future__ import annotations

from enum import Enum


class Route(Enum):
    HEALTH = "health"
    UNDERSTAND = "understand"
    RETRIEVE = "retrieve"
    STICKER = "sticker"


_ROUTES: dict[tuple[str, str], Route] = {
    ("GET", "/health"): Route.HEALTH,
    ("POST", "/object/understand"): Route.UNDERSTAND,
    ("POST", "/object/retrieve"): Route.RETRIEVE,
    ("POST", "/object/sticker"): Route.STICKER,
}

_PROTECTED_ROUTES = frozenset(
    {
        Route.UNDERSTAND,
        Route.RETRIEVE,
        Route.STICKER,
    }
)


def route_for(method: str, path: str) -> Route | None:
    return _ROUTES.get((method, path))


def is_protected(route: Route) -> bool:
    return route in _PROTECTED_ROUTES
