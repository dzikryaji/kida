"""Object-understanding orchestration independent of HTTP transport."""

from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass
from typing import Any, Protocol


class UnderstandingRequest(Protocol):
    image_bytes: bytes
    detector: dict[str, Any]


class VisualUnderstanding(Protocol):
    def understand(
        self,
        image_bytes: bytes,
        detector: dict[str, Any],
        *,
        timeout: float,
    ) -> dict[str, Any] | None:
        ...


class HeuristicCards(Protocol):
    def card(self, detector: dict[str, Any]) -> dict[str, Any]:
        ...

    def sanitize(
        self,
        card: dict[str, Any],
        detector: dict[str, Any],
    ) -> dict[str, Any]:
        ...


class ScanFactRetrieval(Protocol):
    def retrieve_for_scan(
        self,
        card: dict[str, Any],
        labels: list[str],
    ) -> dict[str, Any]:
        ...


@dataclass(frozen=True)
class ObjectUnderstandingResult:
    card: dict[str, Any]
    retrieved: dict[str, Any]
    suggested_questions: list[Any]
    source: str


class ObjectUnderstandingService:
    def __init__(
        self,
        *,
        vlm: VisualUnderstanding,
        heuristic: HeuristicCards,
        retrieval: ScanFactRetrieval,
        vlm_source: str,
        vlm_timeout: float,
        report_vlm_failure: Callable[[str], None],
    ) -> None:
        self._vlm = vlm
        self._heuristic = heuristic
        self._retrieval = retrieval
        self._vlm_source = vlm_source
        self._vlm_timeout = vlm_timeout
        self._report_vlm_failure = report_vlm_failure

    def understand(
        self,
        request: UnderstandingRequest,
    ) -> ObjectUnderstandingResult:
        detector = request.detector
        source = self._vlm_source
        try:
            card = self._vlm.understand(
                request.image_bytes,
                detector,
                timeout=self._vlm_timeout,
            )
        except Exception as error:
            self._report_vlm_failure(
                f"FastVLM failed, using heuristic card: {error}"
            )
            card = None

        if card is None:
            source = "heuristic"
            card = self._heuristic.card(detector)

        card = self._heuristic.sanitize(card, detector)
        label_candidates = [
            card.get("primaryLabel", "object"),
            detector.get("label", "object"),
            *(detector.get("alternatives") or []),
        ]
        retrieved = self._retrieval.retrieve_for_scan(
            card,
            [str(label) for label in label_candidates],
        )
        suggested_questions = retrieved.pop("suggestedQuestions", [])
        if retrieved.get("source") == "tavily+local":
            source = f"{source}+tavily"

        return ObjectUnderstandingResult(
            card=card,
            retrieved=retrieved,
            suggested_questions=suggested_questions,
            source=source,
        )
