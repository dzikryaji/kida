"""Heuristic VLM adapter backed by pure object-card policy."""

from __future__ import annotations

from typing import Any

from kida_server.domain.object_card import fallback_card, sanitized_card


class HeuristicCardProvider:
    """Build and sanitize fallback cards behind the VLM service port."""

    def card(self, detector: dict[str, Any]) -> dict[str, Any]:
        return fallback_card(detector)

    def sanitize(
        self,
        card: dict[str, Any],
        detector: dict[str, Any],
    ) -> dict[str, Any]:
        return sanitized_card(card, detector)
