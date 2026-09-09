"""Compatibility facade for package-owned deterministic policy."""

from kida_server.domain.policy import (
    ACTIVE_HIGH_RISK_EVIDENCE,
    CONTEXTUAL_RISK_WORDS,
    DOWNGRADABLE_HIGH_RISK_WORDS,
    HIGH_RISK_WORDS,
    LOW_RISK_QUALIFIERS,
    RISK_LEVELS,
    SHOPPING_WORDS,
    UNSAFE_FACT_WORDS,
    clean_text,
    contains_any,
    is_safe_fact_snippet,
    is_safe_search_question,
    normalize_label,
    risk_level_for,
    sanitize_short_text,
)

__all__ = [
    "ACTIVE_HIGH_RISK_EVIDENCE",
    "CONTEXTUAL_RISK_WORDS",
    "DOWNGRADABLE_HIGH_RISK_WORDS",
    "HIGH_RISK_WORDS",
    "LOW_RISK_QUALIFIERS",
    "RISK_LEVELS",
    "SHOPPING_WORDS",
    "UNSAFE_FACT_WORDS",
    "clean_text",
    "contains_any",
    "is_safe_fact_snippet",
    "is_safe_search_question",
    "normalize_label",
    "risk_level_for",
    "sanitize_short_text",
]
