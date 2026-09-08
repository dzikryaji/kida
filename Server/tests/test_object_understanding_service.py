"""Object-understanding application-service contracts."""

from __future__ import annotations

from typing import Any

import pytest

from kida_server.api.schemas import UnderstandRequest
from kida_server.services.object_understanding import ObjectUnderstandingService


class FakeVLM:
    def __init__(
        self,
        *,
        result: dict[str, Any] | None = None,
        error: Exception | None = None,
    ) -> None:
        self.result = result
        self.error = error
        self.calls: list[tuple[bytes, dict[str, Any], float]] = []

    def understand(
        self,
        image_bytes: bytes,
        detector: dict[str, Any],
        *,
        timeout: float,
    ) -> dict[str, Any] | None:
        self.calls.append((image_bytes, detector, timeout))
        if self.error is not None:
            raise self.error
        return self.result


class FakeHeuristic:
    def __init__(self) -> None:
        self.card_calls: list[dict[str, Any]] = []
        self.sanitize_calls: list[tuple[dict[str, Any], dict[str, Any]]] = []

    def card(self, detector: dict[str, Any]) -> dict[str, Any]:
        self.card_calls.append(detector)
        return {"primaryLabel": "heuristic raw"}

    def sanitize(
        self,
        card: dict[str, Any],
        detector: dict[str, Any],
    ) -> dict[str, Any]:
        self.sanitize_calls.append((card, detector))
        return {"primaryLabel": "sanitized cup", "confidence": 0.8}


class FakeRetrieval:
    def __init__(
        self,
        result: dict[str, Any] | None = None,
        error: Exception | None = None,
    ) -> None:
        self.result = result or {
            "label": "sanitized cup",
            "facts": ["fixture fact"],
            "safetyNotes": [],
            "source": "local",
            "suggestedQuestions": ["Fixture question?"],
        }
        self.error = error
        self.calls: list[tuple[dict[str, Any], list[str]]] = []

    def retrieve_for_scan(
        self,
        card: dict[str, Any],
        labels: list[str],
    ) -> dict[str, Any]:
        self.calls.append((card, labels))
        if self.error is not None:
            raise self.error
        return self.result


def make_service(
    *,
    vlm: FakeVLM,
    heuristic: FakeHeuristic | None = None,
    retrieval: FakeRetrieval | None = None,
    failures: list[str] | None = None,
) -> tuple[ObjectUnderstandingService, FakeHeuristic, FakeRetrieval]:
    heuristic = heuristic or FakeHeuristic()
    retrieval = retrieval or FakeRetrieval()
    service = ObjectUnderstandingService(
        vlm=vlm,
        heuristic=heuristic,
        retrieval=retrieval,
        vlm_source="fixture-vlm",
        vlm_timeout=7.5,
        report_vlm_failure=(failures.append if failures is not None else lambda _message: None),
    )
    return service, heuristic, retrieval


def request() -> UnderstandRequest:
    return UnderstandRequest(
        image_bytes=b"fixture-frame",
        detector={
            "label": "cup",
            "confidence": 0.75,
            "alternatives": ["mug", 7],
        },
    )


def test_vlm_success_is_sanitized_and_uses_all_label_candidates() -> None:
    vlm = FakeVLM(result={"primaryLabel": "raw VLM label"})
    service, heuristic, retrieval = make_service(vlm=vlm)

    result = service.understand(request())

    assert vlm.calls == [(b"fixture-frame", request().detector, 7.5)]
    assert heuristic.card_calls == []
    assert heuristic.sanitize_calls == [
        ({"primaryLabel": "raw VLM label"}, request().detector)
    ]
    assert retrieval.calls == [
        (
            {"primaryLabel": "sanitized cup", "confidence": 0.8},
            ["sanitized cup", "cup", "mug", "7"],
        )
    ]
    assert result.card == {"primaryLabel": "sanitized cup", "confidence": 0.8}
    assert result.retrieved == {
        "label": "sanitized cup",
        "facts": ["fixture fact"],
        "safetyNotes": [],
        "source": "local",
    }
    assert result.suggested_questions == ["Fixture question?"]
    assert result.source == "fixture-vlm"


def test_vlm_exception_reports_failure_and_uses_heuristic() -> None:
    failures: list[str] = []
    vlm = FakeVLM(error=RuntimeError("fixture VLM failure"))
    service, heuristic, _retrieval = make_service(vlm=vlm, failures=failures)

    result = service.understand(request())

    assert failures == ["FastVLM failed, using heuristic card: fixture VLM failure"]
    assert heuristic.card_calls == [request().detector]
    assert result.source == "heuristic"


def test_vlm_none_uses_heuristic_without_reporting_failure() -> None:
    failures: list[str] = []
    service, heuristic, _retrieval = make_service(
        vlm=FakeVLM(result=None),
        failures=failures,
    )

    result = service.understand(request())

    assert failures == []
    assert heuristic.card_calls == [request().detector]
    assert result.source == "heuristic"


def test_tavily_retrieval_adds_source_suffix_and_separates_questions() -> None:
    retrieval = FakeRetrieval(
        {
            "label": "cup",
            "facts": ["remote fixture"],
            "safetyNotes": [],
            "source": "tavily+local",
            "suggestedQuestions": ["What is remote?"],
        }
    )
    service, _heuristic, _retrieval = make_service(
        vlm=FakeVLM(result={"primaryLabel": "cup"}),
        retrieval=retrieval,
    )

    result = service.understand(request())

    assert result.source == "fixture-vlm+tavily"
    assert result.suggested_questions == ["What is remote?"]
    assert "suggestedQuestions" not in result.retrieved


def test_retrieval_failure_propagates_for_existing_http_error_mapping() -> None:
    service, _heuristic, _retrieval = make_service(
        vlm=FakeVLM(result={"primaryLabel": "cup"}),
        retrieval=FakeRetrieval(error=RuntimeError("fixture retrieval failure")),
    )

    with pytest.raises(RuntimeError, match="fixture retrieval failure"):
        service.understand(request())
