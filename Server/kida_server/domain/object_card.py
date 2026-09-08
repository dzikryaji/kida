"""Pure object-card fallback and sanitation policy."""

from __future__ import annotations

import re
from typing import Any

from kida_server.domain.personality import (
    EMOTIONS,
    PERSONALITIES,
    VOICE_FAMILIES,
    VOICE_GENDERS,
    character_name_for,
    child_description_for,
    default_emotion,
    default_risk_reason,
    explicit_personality_for_label,
    functionality_for,
    map_personality,
    sanitize_character_name,
    sanitize_choice,
    stable_voice_gender,
    voice_family_for_personality,
)
from kida_server.domain.policy import (
    clean_text,
    normalize_label,
    risk_level_for,
    sanitize_short_text,
)


def fallback_card(detector: dict[str, Any]) -> dict[str, Any]:
    label = normalize_label(detector.get("label", "object"))
    confidence = float(detector.get("confidence") or 0)
    risk_level = risk_level_for(label)
    personality = map_personality(label)
    high_risk = risk_level == "high"
    return {
        "primaryLabel": label,
        "characterName": character_name_for(label, personality),
        "confidence": confidence,
        "visualSummary": f"The local detector thinks this is a {label}.",
        "childDescription": child_description_for(label),
        "functionality": functionality_for(label),
        "colors": [],
        "material": None,
        "shape": None,
        "brand": None,
        "readableText": [],
        "likelyUses": [],
        "safetyNotes": ["Ask a grown-up before touching or using this."] if high_risk else [],
        "riskLevel": risk_level,
        "riskReason": default_risk_reason(label, risk_level),
        "uncertainty": "high" if confidence < 0.45 else "medium",
        "personality": personality,
        "emotion": "angry" if high_risk else default_emotion(personality),
        "voiceGender": stable_voice_gender(label),
        "voiceFamily": voice_family_for_personality(personality),
    }


def sanitized_card(card: dict[str, Any], detector: dict[str, Any]) -> dict[str, Any]:
    fallback = fallback_card(detector)
    merged = {**fallback, **(card or {})}
    raw_primary_label = str(merged.get("primaryLabel") or fallback["primaryLabel"])
    merged["primaryLabel"] = normalize_label(raw_primary_label)
    try:
        merged["confidence"] = float(merged.get("confidence", fallback["confidence"]))
    except (TypeError, ValueError):
        merged["confidence"] = fallback["confidence"]
    merged["confidence"] = max(0.0, min(1.0, merged["confidence"]))

    for key in ["colors", "readableText", "likelyUses", "safetyNotes"]:
        value = merged.get(key)
        if not isinstance(value, list):
            merged[key] = []
        else:
            items = [str(item).strip() for item in value if str(item).strip()]
            if key == "safetyNotes":
                items = [
                    item for item in items
                    if not re.match(r"(?i)^not\s+(a|an|the)\b", item)
                ]
            merged[key] = items[:4]

    for key in ["material", "shape", "brand", "uncertainty"]:
        value = merged.get(key)
        merged[key] = str(value).strip() if value not in (None, "") else None
    if merged.get("brand"):
        brand = clean_text(merged["brand"], limit=60)
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 &'.-]{0,58}", brand):
            brand = None
        merged["brand"] = brand

    merged["visualSummary"] = str(merged.get("visualSummary") or fallback["visualSummary"]).strip()
    merged["childDescription"] = sanitize_short_text(
        merged.get("childDescription"),
        child_description_for(merged["primaryLabel"], merged),
    )
    merged["functionality"] = sanitize_short_text(
        merged.get("functionality"),
        functionality_for(merged["primaryLabel"]),
    )
    risk_reason = clean_text(merged.get("riskReason"), limit=140) or None
    evidence = [
        risk_reason or "",
        merged.get("visualSummary") or "",
        merged.get("childDescription") or "",
        merged.get("shape") or "",
    ]
    risk_level = risk_level_for(
        f"{raw_primary_label} {merged['primaryLabel']}",
        suggested=merged.get("riskLevel"),
        evidence=evidence,
    )
    merged["riskLevel"] = risk_level
    merged["riskReason"] = (
        (risk_reason or default_risk_reason(merged["primaryLabel"], risk_level))
        if risk_level != "none"
        else None
    )
    danger = risk_level == "high"
    explicit_personality = explicit_personality_for_label(
        f"{raw_primary_label} {merged['primaryLabel']}",
    )
    personality_fallback = map_personality(merged["primaryLabel"])
    merged["personality"] = sanitize_choice(
        merged.get("personality"),
        PERSONALITIES,
        personality_fallback,
    )
    if explicit_personality:
        merged["personality"] = explicit_personality
    if danger:
        merged["personality"] = "cautious"
        if not merged["safetyNotes"]:
            merged["safetyNotes"] = ["Please let a grown-up handle this object safely."]

    emotion_fallback = default_emotion(merged["personality"])
    merged["emotion"] = sanitize_choice(merged.get("emotion"), EMOTIONS, emotion_fallback)
    if danger:
        merged["emotion"] = "angry"

    merged["voiceGender"] = sanitize_choice(
        merged.get("voiceGender"),
        VOICE_GENDERS,
        stable_voice_gender(merged["primaryLabel"]),
    )
    family_fallback = voice_family_for_personality(merged["personality"])
    merged["voiceFamily"] = sanitize_choice(
        merged.get("voiceFamily"),
        VOICE_FAMILIES,
        family_fallback,
    )
    if danger:
        merged["voiceFamily"] = "careful"
    merged["characterName"] = sanitize_character_name(
        merged.get("characterName"),
        merged["primaryLabel"],
        merged["personality"],
    )
    return merged
