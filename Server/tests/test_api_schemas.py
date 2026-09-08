"""Pure request/response contracts for the server API boundary."""

from __future__ import annotations

import base64

import pytest

from kida_server.api.schemas import (
    RetrievalRequest,
    StickerRequest,
    UnderstandRequest,
    error_response,
    health_response,
    retrieval_response,
    sticker_response,
    understanding_response,
)


def test_understand_request_decodes_image_and_preserves_detector() -> None:
    detector = {"label": "cup", "confidence": 0.75, "alternatives": ["mug"]}
    request = UnderstandRequest.from_payload(
        {
            "image": {
                "mimeType": "image/jpeg",
                "data": base64.b64encode(b"fixture-frame").decode("ascii"),
            },
            "detector": detector,
        }
    )

    assert request.image_bytes == b"fixture-frame"
    assert request.detector == detector


@pytest.mark.parametrize(
    "payload",
    [
        {},
        {"image": {}},
        {"image": {"data": ""}},
    ],
)
def test_understand_request_preserves_missing_image_error(payload: dict) -> None:
    with pytest.raises(ValueError, match="Missing image data"):
        UnderstandRequest.from_payload(payload)


def test_understand_request_preserves_invalid_base64_failure() -> None:
    with pytest.raises(Exception):
        UnderstandRequest.from_payload({"image": {"data": "%%%not-base64%%%"}})


def test_sticker_request_uses_the_same_image_contract() -> None:
    request = StickerRequest.from_payload(
        {"image": {"data": base64.b64encode(b"fixture-image").decode("ascii")}}
    )

    assert request.image_bytes == b"fixture-image"

    with pytest.raises(ValueError, match="Missing image data"):
        StickerRequest.from_payload({})


def test_retrieval_request_preserves_raw_fields_for_the_service() -> None:
    card = {"primaryLabel": "cup"}
    request = RetrievalRequest.from_payload(
        {
            "objectIntelligence": card,
            "objectLabel": "mug",
            "searchQuestion": "search",
            "childQuestion": "child",
        }
    )

    assert request.raw_card == card
    assert request.object_label == "mug"
    assert request.search_question == "search"
    assert request.child_question == "child"

    fallback = RetrievalRequest.from_payload({})
    assert fallback.raw_card is None
    assert fallback.object_label == "object"
    assert fallback.search_question is None
    assert fallback.child_question is None


def test_understanding_response_preserves_camel_case_contract() -> None:
    payload = understanding_response(
        card={"primaryLabel": "cup"},
        retrieved={"label": "cup", "facts": []},
        suggested_questions=["What is a cup?"],
        source="heuristic",
    )

    assert payload == {
        "objectIntelligence": {"primaryLabel": "cup"},
        "retrievedFacts": {"label": "cup", "facts": []},
        "suggestedQuestions": ["What is a cup?"],
        "source": "heuristic",
    }


def test_retrieval_response_preserves_readiness_and_question() -> None:
    payload = retrieval_response(
        retrieved={"label": "cup", "facts": []},
        source="local",
        search_question="What does this hold?",
        tavily_configured=False,
    )

    assert payload == {
        "retrievedFacts": {"label": "cup", "facts": []},
        "source": "local",
        "searchQuestion": "What does this hold?",
        "tavilyConfigured": False,
    }


def test_sticker_health_and_error_responses_preserve_exact_shapes() -> None:
    sticker = sticker_response(
        png=b"fixture-png",
        width=20,
        height=10,
        source="fixture-model",
    )
    health = health_response(
        fastvlm_configured=True,
        vlm_source="fixture-vlm",
        fact_count=11,
        tavily_configured=False,
        sticker_backend=True,
        sticker_warmup={"enabled": True, "status": "ready", "seconds": 0.1, "error": None},
    )

    assert sticker == {
        "sticker": {
            "mimeType": "image/png",
            "data": base64.b64encode(b"fixture-png").decode("ascii"),
        },
        "width": 20,
        "height": 10,
        "source": "fixture-model",
    }
    assert health == {
        "ok": True,
        "fastVLMConfigured": True,
        "vlmSource": "fixture-vlm",
        "facts": 11,
        "tavilyConfigured": False,
        "stickerBackend": True,
        "stickerWarmup": {
            "enabled": True,
            "status": "ready",
            "seconds": 0.1,
            "error": None,
        },
    }
    assert error_response("fixture error") == {"error": "fixture error"}
