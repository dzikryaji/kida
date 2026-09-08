"""Question-retrieval orchestration independent of HTTP transport."""

from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass
from typing import Any, Protocol


class RetrievalRequest(Protocol):
    raw_card: Any
    object_label: Any
    search_question: Any
    child_question: Any


class HeuristicCards(Protocol):
    def card(self, detector: dict[str, Any]) -> dict[str, Any]:
        ...

    def sanitize(
        self,
        card: dict[str, Any],
        detector: dict[str, Any],
    ) -> dict[str, Any]:
        ...


class QuestionFactRetrieval(Protocol):
    @property
    def remote_is_configured(self) -> bool:
        ...

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        label_candidates: list[str],
        search_question: str,
    ) -> tuple[dict[str, Any], str]:
        ...


@dataclass(frozen=True)
class QuestionRetrievalResult:
    retrieved: dict[str, Any]
    source: str
    search_question: str
    tavily_configured: bool


class QuestionRetrievalService:
    def __init__(
        self,
        *,
        heuristic: HeuristicCards,
        retrieval: QuestionFactRetrieval,
        clean_text: Callable[[Any, int], str],
        is_safe_question: Callable[[str], bool],
    ) -> None:
        self._heuristic = heuristic
        self._retrieval = retrieval
        self._clean_text = clean_text
        self._is_safe_question = is_safe_question

    def retrieve(
        self,
        request: RetrievalRequest,
    ) -> QuestionRetrievalResult:
        object_label = request.object_label
        detector = {
            "label": object_label,
            "confidence": 0.5,
            "alternatives": [],
        }
        if isinstance(request.raw_card, dict):
            card = self._heuristic.sanitize(request.raw_card, detector)
        else:
            card = self._heuristic.card(detector)

        raw_search_question = self._clean_text(request.search_question, 160)
        raw_child_question = self._clean_text(request.child_question, 160)
        search_question = raw_search_question or raw_child_question
        if not search_question:
            raise ValueError("Missing searchQuestion")
        if not self._is_safe_question(search_question):
            raise ValueError("Unsafe searchQuestion")

        label_candidates = [
            card.get("primaryLabel", "object"),
            object_label,
        ]
        retrieved, source = self._retrieval.retrieve_for_question(
            card,
            [str(label) for label in label_candidates],
            search_question,
        )

        return QuestionRetrievalResult(
            retrieved=retrieved,
            source=source,
            search_question=search_question,
            tavily_configured=self._retrieval.remote_is_configured,
        )
