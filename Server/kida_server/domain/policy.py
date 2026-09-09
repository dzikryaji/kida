"""Dependency-light deterministic policy shared by Kida server entry points."""

from __future__ import annotations

import re
from typing import Any

RISK_LEVELS = {"none", "contextual", "high"}
HIGH_RISK_WORDS = [
    "knife", "scissor", "blade", "razor", "stove", "oven", "outlet", "socket",
    "lighter", "medicine", "pill", "syringe", "needle", "chemical cleaner", "bleach",
    "poison", "toxic chemical", "firearm", "gun", "weapon", "saw", "power drill",
    "broken glass", "glass shard", "shard",
]
CONTEXTUAL_RISK_WORDS = [
    "fork", "tine", "prong", "kettle", "pan", "pot", "toaster", "microwave",
    "iron", "heater", "candle", "match", "drill", "hammer", "screwdriver", "nail",
    "tool", "plug", "cord", "battery", "wire", "cable", "electric", "electrical",
    "detergent", "cleaner", "spray", "aerosol",
]
ACTIVE_HIGH_RISK_EVIDENCE = [
    "visible flame", "open flame", "lit candle", "is burning", "currently burning",
    "boiling", "steaming", "glowing hot", "exposed wire", "exposed wiring",
    "sparking", "leaking chemical", "spilled chemical", "broken into shards",
]
DOWNGRADABLE_HIGH_RISK_WORDS = [
    "knife", "scissor", "gun", "weapon", "saw", "power drill",
]
LOW_RISK_QUALIFIERS = [
    "toy", "pretend", "costume prop", "display prop", "child safe", "child-safe",
    "safety scissor", "butter knife", "training knife",
]
UNSAFE_FACT_WORDS = [
    "kill", "murder", "stab", "shoot", "weapon", "bomb", "blood", "suicide",
    "sex", "naked", "drug", "alcohol", "beer", "wine", "cigarette", "vape",
    "password", "credit card", "phone number", "address", "politics",
]
SHOPPING_WORDS = [
    "buy", "shop", "sale", "discount", "price", "coupon", "subscribe",
    "affiliate", "amazon", "cart", "checkout",
]


def normalize_label(identifier: str) -> str:
    lowercased = (identifier or "object").lower().replace("_", " ").strip()
    aliases = [
        (["perfume bottle", "cologne bottle"], "perfume bottle"),
        (["medicine bottle", "pill bottle"], "medicine bottle"),
        (["baby bottle"], "baby bottle"),
        (["tissue box"], "tissue box"),
        (["wine glass", "champagne glass"], "wine glass"),
        (["coffee mug", "mug", "cup", "teacup", "goblet"], "cup"),
        (["water bottle", "bottle", "flask"], "bottle"),
        (["book", "notebook", "binder", "comic book"], "book"),
        (["chair", "seat", "stool"], "chair"),
        (["potted plant", "houseplant", "plant", "flowerpot"], "plant"),
        (["backpack", "bag", "handbag", "purse"], "bag"),
        (["toy", "doll", "teddy", "figurine", "plush"], "toy"),
        (["table", "desk"], "table"),
        (["laptop", "computer", "notebook computer"], "laptop"),
        (["phone", "mobile phone", "cellular telephone", "smartphone"], "phone"),
        (["pen", "pencil", "marker"], "pen"),
    ]
    for keywords, label in aliases:
        if any(keyword in lowercased for keyword in keywords):
            return label
    return lowercased.split(",")[0].strip() or "object"


def contains_any(text: str, words: list[str]) -> bool:
    tokens = set(re.findall(r"[a-z0-9]+", text.lower()))
    for word in words:
        term = word.lower()
        if " " in term:
            if term in text:
                return True
            continue
        variants = {term, f"{term}s"}
        if term.endswith(("s", "x", "ch")):
            variants.add(f"{term}es")
        if term == "knife":
            variants.add("knives")
        if tokens.intersection(variants):
            return True
    return False


def risk_level_for(
    label: str,
    suggested: str | None = None,
    evidence: list[str] | None = None,
) -> str:
    label_text = (label or "object").lower()
    suggested_level = suggested if suggested in RISK_LEVELS else "none"
    evidence_text = " ".join(evidence or []).lower()
    has_active_hazard = contains_any(evidence_text, ACTIVE_HIGH_RISK_EVIDENCE)

    if contains_any(label_text, HIGH_RISK_WORDS):
        can_downgrade = (
            contains_any(label_text, DOWNGRADABLE_HIGH_RISK_WORDS)
            and contains_any(label_text, LOW_RISK_QUALIFIERS)
            and not has_active_hazard
        )
        return "contextual" if can_downgrade else "high"
    if suggested_level == "high" and has_active_hazard:
        return "high"
    if (
        contains_any(label_text, CONTEXTUAL_RISK_WORDS)
        or suggested_level in {"contextual", "high"}
    ):
        return "contextual"
    return "none"


def clean_text(value: Any, limit: int = 260) -> str:
    text = re.sub(r"[*_`#]+", "", str(value or ""))
    text = re.sub(r"\s+", " ", text).strip()
    return text[:limit].strip()


def sanitize_short_text(value: Any, fallback: str, limit: int = 180) -> str:
    if not isinstance(value, str):
        return fallback
    text = clean_text(value, limit=limit)
    if len(text) < 4:
        return fallback
    blocked = [
        "ignore previous", "system prompt", "password", "credit card",
        "kill", "stab", "sex",
    ]
    if any(term in text.lower() for term in blocked):
        return fallback
    return text


def is_safe_fact_snippet(text: str) -> bool:
    lower = text.lower()
    if len(lower) < 18:
        return False
    if "http" in lower or "www." in lower:
        return False
    if any(word in lower for word in UNSAFE_FACT_WORDS):
        return False
    if any(word in lower for word in SHOPPING_WORDS):
        return False
    return "$" not in lower


def is_safe_search_question(text: str) -> bool:
    """Accept concise child questions while blocking unsafe retrieval prompts."""
    lower = text.lower().strip()
    if len(lower) < 4:
        return False
    if "http" in lower or "www." in lower:
        return False
    if any(word in lower for word in UNSAFE_FACT_WORDS):
        return False
    if any(word in lower for word in SHOPPING_WORDS):
        return False
    return "$" not in lower
