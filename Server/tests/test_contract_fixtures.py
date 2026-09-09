"""Cross-stack fixture validation against current server serializers/policies."""

from __future__ import annotations

import base64
import json
from pathlib import Path

import pytest

import kida_vlm_server as server
from kida_server.api.schemas import RetrievalRequest, retrieval_response


FIXTURE_DIR = Path(__file__).resolve().parents[2] / "Contracts" / "Fixtures"
OBJECT_RESPONSE_FIXTURES = [
    "object-understand-success.json",
    "object-understand-heuristic.json",
    "object-high-risk-response.json",
    "object-contextual-risk-response.json",
]


def load_fixture(name: str) -> dict:
    with (FIXTURE_DIR / name).open("r", encoding="utf-8") as handle:
        return json.load(handle)


def test_given_understand_request_fixture_when_loaded_then_server_can_read_image_and_detector() -> None:
    payload = load_fixture("object-understand-request.json")

    assert base64.b64decode(payload["image"]["data"], validate=True) == b"fictional-frame"
    assert payload["image"]["mimeType"] == "image/jpeg"
    assert payload["detector"]["label"] == "cup"
    assert set(payload["detector"]["focusRegion"]) == {"x", "y", "width", "height", "description"}


@pytest.mark.parametrize("fixture_name", OBJECT_RESPONSE_FIXTURES)
def test_given_object_response_fixture_when_sanitized_then_contract_values_are_stable(fixture_name: str) -> None:
    payload = load_fixture(fixture_name)
    card = payload["objectIntelligence"]
    detector = {"label": card["primaryLabel"], "confidence": card["confidence"], "alternatives": []}

    sanitized = server.sanitized_card(card, detector)

    assert sanitized == card
    assert payload["source"] in {"local-vlm", "heuristic"}
    assert isinstance(payload["suggestedQuestions"], list)


def test_given_lenient_card_fixture_when_sanitized_then_unknown_enums_fall_back_safely() -> None:
    card = load_fixture("object-card-lenient.json")["objectIntelligence"]

    sanitized = server.sanitized_card(card, {"label": "coffee mug", "confidence": 0.61, "alternatives": []})

    assert sanitized["primaryLabel"] == "cup"
    assert sanitized["confidence"] == 0.61
    assert sanitized["riskLevel"] == "none"
    assert sanitized["personality"] == "caregiver"
    assert sanitized["emotion"] == "happy"


def test_given_retrieval_fixtures_when_loaded_then_required_transport_fields_exist() -> None:
    request = load_fixture("object-retrieve-request.json")
    response = load_fixture("object-retrieve-response.json")
    local_response = load_fixture("object-retrieve-no-sources-response.json")

    assert request["searchQuestion"]
    assert request["childQuestion"]
    assert request["objectLabel"] == request["objectIntelligence"]["primaryLabel"]
    assert response["retrievedFacts"]["sources"][0]["url"].startswith("https://example.invalid/")
    assert "sources" not in local_response["retrievedFacts"]
    assert local_response["tavilyConfigured"] is False


def test_given_short_question_fixture_when_round_tripped_then_contract_and_policy_match() -> None:
    payload = load_fixture("object-retrieve-request.json")

    decoded = RetrievalRequest.from_payload(payload)
    encoded = retrieval_response(
        retrieved={"label": decoded.object_label, "facts": []},
        source="local",
        search_question=decoded.search_question,
        tavily_configured=False,
    )

    assert decoded.search_question == "What can it hold?"
    assert server.is_safe_search_question(decoded.search_question) is True
    assert encoded["searchQuestion"] == payload["searchQuestion"]


def test_given_sticker_and_error_fixtures_when_loaded_then_response_shapes_match_handlers() -> None:
    sticker = load_fixture("object-sticker-success.json")
    error = load_fixture("server-error.json")

    assert sticker["sticker"]["mimeType"] == "image/png"
    assert base64.b64decode(sticker["sticker"]["data"], validate=True)
    assert sticker["width"] > 0 and sticker["height"] > 0
    assert set(error) == {"error"}
