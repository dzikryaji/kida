"""Pure token authentication for protected Kida routes."""

from __future__ import annotations


UNAUTHORIZED_MESSAGE = "unauthorized"


def is_authorized(
    *,
    configured_token: str,
    authorization_header: str,
    token_header: str,
) -> bool:
    if not configured_token:
        return True
    return (
        authorization_header == f"Bearer {configured_token}"
        or token_header == configured_token
    )
