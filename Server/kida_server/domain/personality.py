"""Pure object personality, naming, voice, and descriptive fallback policy."""

from __future__ import annotations

import re
from typing import Any

from kida_server.domain.policy import (
    clean_text,
    contains_any,
    normalize_label,
    risk_level_for,
)

PERSONALITIES = {"boss", "cool", "fancy", "caregiver", "cautious"}
EMOTIONS = {"happy", "sad", "angry"}
VOICE_GENDERS = {"man", "woman"}
VOICE_FAMILIES = {"bright", "gentle", "confident", "careful"}
OBJECT_NAME_WORDS = {
    "bottle", "cup", "mug", "fork", "spoon", "knife", "scissor", "scissors",
    "toaster", "kettle", "pan", "pot", "stove", "lighter", "candle",
    "drill", "hammer", "screwdriver", "saw", "phone", "laptop", "computer",
    "book", "wallet", "key", "bag", "shoe", "sneaker", "chair", "table",
    "plant", "toy", "pen", "pencil", "glass", "vase", "remote",
}


COOL_WORDS = [
    "ball", "skateboard", "sneaker", "shoe", "headphone", "earbud", "sunglass",
    "bicycle", "bike", "scooter", "controller", "sport", "guitar", "cap",
    "game", "toy car", "frisbee",
]
SWEET_WORDS = [
    "pillow", "blanket", "plush", "stuffed", "teddy", "doll", "toy", "teapot",
    "tissue", "tissue box", "cushion", "mug", "flower", "bear", "bunny", "baby",
    "baby bottle", "soft",
]
FANCY_WORDS = [
    "perfume", "wine", "champagne", "vase", "frame", "jewel", "ring", "necklace",
    "crystal", "trophy", "medal", "bow tie", "watch", "photo", "glassware",
    "tableware", "decorative", "fork", "spoon", "plate", "cutlery", "utensil",
]
BOSS_WORDS = [
    "money", "cash", "wallet", "credit card", "coin", "safe", "piggy", "remote",
    "key", "calculator", "book", "clock", "phone", "laptop", "computer", "tablet",
    "badge", "card",
]
def is_dangerous(label: str, safety_notes: list[str] | None = None) -> bool:
    """Backward-compatible name for the hard override: only high risk is dangerous."""
    del safety_notes  # Safety prose informs answers, never the personality classifier.
    return risk_level_for(label) == "high"


def explicit_personality_for_label(label: str, safety_notes: list[str] | None = None) -> str | None:
    text = label.lower()
    if is_dangerous(label):
        return "cautious"
    if contains_any(text, BOSS_WORDS):
        return "boss"
    if contains_any(text, COOL_WORDS):
        return "cool"
    if contains_any(text, SWEET_WORDS):
        return "caregiver"
    if contains_any(text, FANCY_WORDS):
        return "fancy"
    return None


def map_personality(label: str, safety_notes: list[str] | None = None) -> str:
    del safety_notes
    explicit = explicit_personality_for_label(label)
    if explicit:
        return explicit
    return "cool"


def default_emotion(personality: str) -> str:
    # Personality and conversational emotion are independent. High-risk policy
    # applies the angry starting emotion explicitly after classification.
    return "happy"


def voice_family_for_personality(personality: str) -> str:
    return {
        "boss": "confident",
        "cool": "bright",
        "fancy": "gentle",
        "caregiver": "gentle",
        "cautious": "careful",
    }.get(personality, "bright")


def default_risk_reason(label: str, risk_level: str) -> str | None:
    display = normalize_label(label)
    if risk_level == "high":
        return f"A {display} can seriously hurt a child and needs grown-up handling."
    if risk_level == "contextual":
        return f"A {display} is usually ordinary but some uses need extra care."
    return None


def character_name_for(label: str, personality: str) -> str:
    normalized = normalize_label(label)
    names = {
        "fork": "Tippy Fork",
        "laptop": "Captain Click",
        "phone": "Captain Ping",
        "book": "Professor Page",
        "bottle": "Cap Dasher",
        "cup": "Cup Cozy",
        "plant": "Leafy Pal",
        "toy": "Giggle Buddy",
        "chair": "Comfy Captain",
        "table": "Tidy Table",
        "bag": "Pocket Pal",
        "pen": "Inky Spark",
    }
    if normalized in names:
        return names[normalized]
    display = " ".join(part.capitalize() for part in normalized.split())
    prefix = {
        "boss": "Captain",
        "cool": "Dash",
        "fancy": "Fancy",
        "caregiver": "Cozy",
        "cautious": "Careful",
    }.get(personality, "Kida")
    return f"{prefix} {display}".strip()


def functionality_for(label: str) -> str:
    normalized = normalize_label(label)
    functions = {
        "laptop": "It helps people type, learn, create, and use apps on a screen.",
        "phone": "It helps people call, send messages, take photos, and use apps.",
        "book": "It holds words or pictures so people can read and learn.",
        "bottle": "It holds a drink and its lid helps stop spills.",
        "cup": "It holds a drink so people can sip from it.",
        "plant": "It grows with light, water, and care.",
        "toy": "It is used for safe play and imagination.",
        "chair": "It gives people a place to sit and rest.",
        "table": "It holds things up for work, food, drawing, or play.",
        "bag": "It carries things from one place to another.",
        "pen": "It makes marks so people can write or draw.",
    }
    return functions.get(normalized, f"It has a shape, material, and job as a {normalized}.")


def child_description_for(label: str, card: dict[str, Any] | None = None) -> str:
    normalized = normalize_label(label)
    card = card or {}
    colors = card.get("colors") if isinstance(card.get("colors"), list) else []
    material = clean_text(card.get("material"), limit=40)
    shape = clean_text(card.get("shape"), limit=50)
    details = []
    if colors:
        details.append(", ".join(str(color) for color in colors[:2]))
    if material:
        details.append(material)
    if shape:
        details.append(shape)
    if details:
        return f"It looks like a {normalized} with {', '.join(details)}."
    return f"It looks like a {normalized}."


def sanitize_character_name(value: Any, label: str, personality: str) -> str:
    fallback = character_name_for(label, personality)
    if not isinstance(value, str):
        return fallback
    cleaned = clean_text(value, limit=32)
    if not 2 <= len(cleaned) <= 28:
        return fallback
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 '-]{1,27}", cleaned):
        return fallback
    lower = cleaned.lower()
    blocked = ["kid", "child", "baby", "sexy", "kill", "stab", "gun", "blood", "password"]
    if any(term in lower for term in blocked):
        return fallback
    normalized = normalize_label(label)
    generic_names = {
        f"sunny {normalized}",
        f"happy {normalized}",
        f"friendly {normalized}",
        f"{normalized} friend",
        f"{normalized} buddy",
    }
    if lower in generic_names:
        return fallback
    name_words = set(re.findall(r"[a-z0-9]+", lower))
    label_words = set(re.findall(r"[a-z0-9]+", normalized))
    if any(word in name_words and word not in label_words for word in OBJECT_NAME_WORDS):
        return fallback
    words = cleaned.split()[:3]
    return " ".join(word[:1].upper() + word[1:].lower() for word in words)


def stable_voice_gender(label: str) -> str:
    seed = sum(ord(char) for char in label.lower())
    return "woman" if seed % 2 == 0 else "man"


def sanitize_choice(value: Any, allowed: set[str], fallback: str) -> str:
    if isinstance(value, str):
        candidate = value.strip().lower()
        if candidate == "sweet" and "caregiver" in allowed:
            candidate = "caregiver"
        if candidate in allowed:
            return candidate
    return fallback
