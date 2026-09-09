"""Question-retrieval application-service contracts."""

from __future__ import annotations

from typing import Any

import pytest

from kida_policy import clean_text, is_safe_search_question
from kida_server.api.schemas import RetrievalRequest
from kida_server.services.question_retrieval import QuestionRetrievalService


class FakeHeuristic:
    def __init__(self) -> None:
        self.card_calls: list[dict[str, Any]] = []
        self.sanitize_calls: list[tuple[dict[str, Any], dict[str, Any]]] = []

    def card(self, detector: dict[str, Any]) -> dict[str, Any]:
        self.card_calls.append(detector)
        return {"primaryLabel": "fallback cup", "confidence": 0.5}

    def sanitize(
        self,
        card: dict[str, Any],
        detector: dict[str, Any],
    ) -> dict[str, Any]:
        self.sanitize_calls.append((card, detector))
        return {"primaryLabel": "sanitized mug", "confidence": 0.7}


class FakeRetrieval:
    def __init__(
        self,
        *,
        source: str = "local",
        configured: bool = False,
        error: Exception | None = None,
    ) -> None:
        self.source = source
        self.configured = configured
        self.error = error
        self.calls: list[tuple[dict[str, Any], list[str], str]] = []

    @property
    def remote_is_configured(self) -> bool:
        return self.configured

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        labels: list[str],
        search_question: str,
    ) -> tuple[dict[str, Any], str]:
        self.calls.append((card, labels, search_question))
        if self.error is not None:
            raise self.error
        return {
            "label": str(card.get("primaryLabel") or "object"),
            "facts": ["fixture fact"],
            "safetyNotes": [],
            "source": self.source,
        }, self.source


def make_service(
    *,
    heuristic: FakeHeuristic | None = None,
    retrieval: FakeRetrieval | None = None,
) -> tuple[QuestionRetrievalService, FakeHeuristic, FakeRetrieval]:
    heuristic = heuristic or FakeHeuristic()
    retrieval = retrieval or FakeRetrieval()
    return (
        QuestionRetrievalService(
            heuristic=heuristic,
            retrieval=retrieval,
            clean_text=clean_text,
            is_safe_question=is_safe_search_question,
        ),
        heuristic,
        retrieval,
    )


def test_present_card_is_sanitized_and_search_question_wins() -> None:
    service, heuristic, retrieval = make_service()
    raw_card = {"primaryLabel": "raw mug"}
    request = RetrievalRequest(
        raw_card=raw_card,
        object_label="mug",
        search_question="  **What is this used for?**  ",
        child_question="Why is it blue?",
    )

    result = service.retrieve(request)

    detector = {"label": "mug", "confidence": 0.5, "alternatives": []}
    assert heuristic.sanitize_calls == [(raw_card, detector)]
    assert heuristic.card_calls == []
    assert retrieval.calls == [
        (
            {"primaryLabel": "sanitized mug", "confidence": 0.7},
            ["sanitized mug", "mug"],
            "What is this used for?",
        )
    ]
    assert result.retrieved["source"] == "local"
    assert result.source == "local"
    assert result.search_question == "What is this used for?"
    assert result.tavily_configured is False


def test_absent_card_uses_heuristic_and_clean_child_question() -> None:
    service, heuristic, retrieval = make_service()
    request = RetrievalRequest(
        raw_card=None,
        object_label="cup",
        search_question=None,
        child_question="  What does this hold?  ",
    )

    result = service.retrieve(request)

    detector = {"label": "cup", "confidence": 0.5, "alternatives": []}
    assert heuristic.card_calls == [detector]
    assert heuristic.sanitize_calls == []
    assert retrieval.calls == [
        (
            {"primaryLabel": "fallback cup", "confidence": 0.5},
            ["fallback cup", "cup"],
            "What does this hold?",
        )
    ]
    assert result.search_question == "What does this hold?"


def test_safe_short_question_is_accepted() -> None:
    service, _heuristic, retrieval = make_service()

    result = service.retrieve(
        RetrievalRequest(
            raw_card={"primaryLabel": "cup"},
            object_label="cup",
            search_question="What can it hold?",
            child_question=None,
        )
    )

    assert result.search_question == "What can it hold?"
    assert retrieval.calls[0][2] == "What can it hold?"


def test_question_is_cleaned_and_limited_to_160_characters() -> None:
    service, _heuristic, retrieval = make_service()
    oversized_question = f"  **What is this used for? {'x' * 180}**  "

    result = service.retrieve(
        RetrievalRequest(
            raw_card={"primaryLabel": "cup"},
            object_label="cup",
            search_question=oversized_question,
            child_question=None,
        )
    )

    assert len(result.search_question) == 160
    assert result.search_question == retrieval.calls[0][2]


@pytest.mark.parametrize(
    ("retrieval_request", "message"),
    [
        (
            RetrievalRequest(
                raw_card=None,
                object_label="cup",
                search_question=None,
                child_question=None,
            ),
            "Missing searchQuestion",
        ),
        (
            RetrievalRequest(
                raw_card=None,
                object_label="cup",
                search_question="How could this kill someone?",
                child_question="What does this hold?",
            ),
            "Unsafe searchQuestion",
        ),
        (
            RetrievalRequest(
                raw_card=None,
                object_label="cup",
                search_question="Buy it?",
                child_question=None,
            ),
            "Unsafe searchQuestion",
        ),
    ],
)
def test_missing_and_unsafe_questions_keep_exact_errors(
    retrieval_request: RetrievalRequest,
    message: str,
) -> None:
    service, _heuristic, retrieval = make_service()

    with pytest.raises(ValueError, match=message):
        service.retrieve(retrieval_request)

    assert retrieval.calls == []


@pytest.mark.parametrize(
    ("source", "configured"),
    [
        ("local", False),
        ("tavily+local", True),
    ],
)
def test_local_and_tavily_results_preserve_source_and_readiness(
    source: str,
    configured: bool,
) -> None:
    retrieval = FakeRetrieval(source=source, configured=configured)
    service, _heuristic, _retrieval = make_service(retrieval=retrieval)

    result = service.retrieve(
        RetrievalRequest(
            raw_card={"primaryLabel": "cup"},
            object_label="cup",
            search_question="What is this used for?",
            child_question=None,
        )
    )

    assert result.source == source
    assert result.retrieved["source"] == source
    assert result.tavily_configured is configured


def test_retrieval_failure_propagates_for_existing_http_error_mapping() -> None:
    retrieval = FakeRetrieval(error=RuntimeError("fixture retrieval failure"))
    service, _heuristic, _retrieval = make_service(retrieval=retrieval)

    with pytest.raises(RuntimeError, match="fixture retrieval failure"):
        service.retrieve(
            RetrievalRequest(
                raw_card={"primaryLabel": "cup"},
                object_label="cup",
                search_question="What is this used for?",
                child_question=None,
            )
        )
