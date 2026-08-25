"""Characterization tests ported from the original script-style suite."""

from __future__ import annotations

import json

import pytest

import kida_vlm_server as server
import mlx_vlm_runner as runner


def sanitize(card: dict) -> dict:
    return server.sanitized_card(
        card,
        {
            "label": card.get("primaryLabel", "object"),
            "confidence": 0.8,
            "alternatives": [],
        },
    )


def test_given_generic_safety_note_when_sanitized_then_character_is_not_forced_cautious() -> None:
    card = sanitize({
        "primaryLabel": "cup",
        "personality": "caregiver",
        "emotion": "happy",
        "voiceFamily": "gentle",
        "safetyNotes": ["Do not touch hot drinks."],
    })

    assert card["riskLevel"] == "none"
    assert card["riskReason"] is None
    assert card["personality"] == "caregiver"
    assert card["emotion"] == "happy"
    assert card["voiceFamily"] == "gentle"


@pytest.mark.parametrize(
    ("label", "personality"),
    [("fork", "fancy"), ("cable organizer", "fancy"), ("battery pack", "cool")],
)
def test_given_contextual_object_when_sanitized_then_it_keeps_its_character(
    label: str,
    personality: str,
) -> None:
    card = sanitize({
        "primaryLabel": label,
        "personality": personality,
        "emotion": "happy",
        "voiceFamily": "gentle",
        "riskLevel": "contextual",
    })

    assert card["riskLevel"] == "contextual"
    assert card["personality"] == personality
    assert card["emotion"] == "happy"


def test_given_inherently_hazardous_object_when_sanitized_then_safety_character_overrides() -> None:
    card = sanitize({
        "primaryLabel": "kitchen knife",
        "personality": "cool",
        "emotion": "happy",
        "voiceFamily": "bright",
        "riskLevel": "none",
    })

    assert card["riskLevel"] == "high"
    assert card["personality"] == "cautious"
    assert card["emotion"] == "angry"
    assert card["voiceFamily"] == "careful"


def test_given_visible_active_hazard_when_sanitized_then_contextual_object_is_promoted() -> None:
    active = sanitize({
        "primaryLabel": "candle",
        "personality": "fancy",
        "emotion": "happy",
        "voiceFamily": "gentle",
        "riskLevel": "high",
        "riskReason": "A visible flame is burning.",
    })
    hypothetical = sanitize({
        "primaryLabel": "candle",
        "personality": "fancy",
        "emotion": "happy",
        "voiceFamily": "gentle",
        "riskLevel": "high",
        "riskReason": "Candles can burn things.",
    })

    assert active["riskLevel"] == "high"
    assert active["personality"] == "cautious"
    assert hypothetical["riskLevel"] == "contextual"
    assert hypothetical["personality"] == "fancy"


@pytest.mark.parametrize("label", ["toy gun", "pretend knife", "safety scissors"])
def test_given_explicit_child_safe_variant_when_sanitized_then_it_is_not_hard_locked(label: str) -> None:
    card = sanitize({
        "primaryLabel": label,
        "personality": "cool",
        "emotion": "happy",
        "voiceFamily": "bright",
    })

    assert card["riskLevel"] == "contextual"
    assert card["personality"] != "cautious"
    assert card["emotion"] == "happy"


def test_given_qwen_character_fields_when_normalized_then_all_fields_survive() -> None:
    source = {
        "primaryLabel": "fork",
        "confidence": 0.9,
        "visualSummary": "A silver fork.",
        "brand": "Kida",
        "personality": "fancy",
        "emotion": "happy",
        "voiceGender": "woman",
        "voiceFamily": "gentle",
        "riskLevel": "contextual",
        "riskReason": "Its prongs need careful handling.",
    }

    card = runner.extract_card(json.dumps(source))

    assert card["personality"] == "fancy"
    assert card["emotion"] == "happy"
    assert card["voiceGender"] == "woman"
    assert card["voiceFamily"] == "gentle"
    assert card["riskLevel"] == "contextual"
    assert card["brand"] == "Kida"
