"""Application policy and shared sanitation for object-fact retrieval."""

from __future__ import annotations

import re
from typing import Any, Protocol

from kida_policy import (
    is_safe_fact_snippet as policy_is_safe_fact_snippet,
    normalize_label,
)

def clean_text(value: Any, limit: int = 260) -> str:
    text = re.sub(r"[*_`#]+", "", str(value or ""))
    text = re.sub(r"\s+", " ", text).strip()
    return text[:limit].strip()


FACT_VERB_WORDS = {
    "is", "are", "has", "have", "can", "hold", "holds", "held", "help",
    "helps", "keep", "keeps", "make", "makes", "made", "use", "used",
    "uses", "carry", "carries", "store", "stores", "protect", "protects",
    "support", "supports", "contain", "contains", "reduce", "reduces",
}
WEB_META_WORDS = {
    "video", "watch", "click", "subscribe", "post", "review", "reviews",
    "rank", "ranking", "ranked", "article", "blog", "guide", "youtube",
}
FIRST_SECOND_PERSON_WORDS = {
    "i", "me", "my", "mine", "we", "us", "our", "ours", "you", "your", "yours",
}
FRAGMENT_START_WORDS = {"it", "they", "this", "that", "these", "those"}


def word_tokens(text: str) -> list[str]:
    return re.findall(r"[a-z]+", text.lower())


def is_safe_fact_snippet(text: str) -> bool:
    return policy_is_safe_fact_snippet(text)


def is_good_retrieved_fact(text: str) -> bool:
    cleaned = clean_text(text, limit=180)
    if not is_safe_fact_snippet(cleaned):
        return False
    if cleaned.startswith("#"):
        return False
    tokens = word_tokens(cleaned)
    if not tokens:
        return False
    if tokens[0] in {"what", "how", "why", "where", "when"}:
        return False
    if tokens[0] in FRAGMENT_START_WORDS:
        return False
    if FIRST_SECOND_PERSON_WORDS.intersection(tokens):
        return False
    if WEB_META_WORDS.intersection(tokens):
        return False
    if not FACT_VERB_WORDS.intersection(tokens):
        return False
    if tokens[-1] in {
        "are", "is", "was", "were", "be", "to", "of", "for", "and", "or",
        "with", "inside", "because", "that",
    }:
        return False
    return True


def is_relevant_retrieved_fact(text: str, label: str) -> bool:
    normalized = normalize_label(label)
    lower = text.lower()
    terms_by_label = {
        "bottle": [
            "bottle", "bottles", "cap", "lid", "liquid", "liquids", "drink",
            "drinks", "water", "juice", "plastic", "glass", "metal", "reusable",
            "container", "containers", "cylindrical",
        ],
        "cup": ["cup", "cups", "mug", "handle", "sip", "drink", "liquid"],
        "book": ["book", "books", "page", "pages", "cover", "read", "story"],
        "plant": ["plant", "plants", "leaf", "leaves", "root", "roots", "soil", "sunlight"],
        "chair": ["chair", "chairs", "seat", "sit", "legs", "backrest"],
        "toy": ["toy", "toys", "play", "imagine", "soft", "building"],
        "bag": ["bag", "bags", "backpack", "carry", "strap", "pocket"],
        "phone": ["phone", "phones", "touchscreen", "call", "message", "battery"],
        "laptop": ["laptop", "computer", "keyboard", "screen", "trackpad", "battery"],
        "table": ["table", "desk", "surface", "legs", "writing", "reading"],
        "pen": ["pen", "pencil", "marker", "write", "ink", "graphite"],
    }
    terms = terms_by_label.get(normalized, [normalized])
    return any(term in lower for term in terms)


def split_fact_candidates(text: str) -> list[str]:
    compact = clean_text(text, limit=1600)
    parts = re.split(r"(?<=[.!?])\s+", compact)
    return [clean_text(part.rstrip(".!?"), limit=180) for part in parts]


def tavily_query_for(card: dict[str, Any]) -> str:
    label = normalize_label(str(card.get("primaryLabel") or "object"))
    brand = clean_text(card.get("brand"), limit=60)
    visual_bits = [
        clean_text(card.get("material"), limit=50),
        clean_text(card.get("shape"), limit=50),
        ", ".join(card.get("colors") or []),
    ]
    visual = " ".join(bit for bit in visual_bits if bit)
    subject = " ".join(part for part in [brand, label, visual] if part).strip()
    return f"kid friendly educational facts about {subject} safe everyday use"

def question_search_query(card: dict[str, Any], search_question: str) -> str:
    label = normalize_label(str(card.get("primaryLabel") or "object"))
    child_description = clean_text(card.get("childDescription"), limit=120)
    functionality = clean_text(card.get("functionality"), limit=120)
    return " ".join(
        part for part in [
            "kid friendly educational answer",
            f"about a {label}",
            child_description,
            functionality,
            clean_text(search_question, limit=140),
        ] if part
    )

def merge_retrieved_facts(local: dict[str, Any], tavily: dict[str, Any] | None) -> dict[str, Any]:
    if not tavily:
        return local

    facts: list[str] = []
    for fact in local.get("facts") or []:
        text = clean_text(fact, limit=180)
        if is_good_retrieved_fact(text) and text not in facts:
            facts.append(text)
    merged_label = str(tavily.get("label") or local.get("label") or "object")
    for fact in tavily.get("facts") or []:
        text = clean_text(fact, limit=180)
        if (
            is_good_retrieved_fact(text)
            and is_relevant_retrieved_fact(text, merged_label)
            and text not in facts
        ):
            facts.append(text)

    safety_notes: list[str] = []
    for note in (local.get("safetyNotes") or []) + (tavily.get("safetyNotes") or []):
        text = clean_text(note, limit=180)
        if text and text not in safety_notes:
            safety_notes.append(text)

    merged = {
        "label": merged_label,
        "facts": facts[:6],
        "safetyNotes": safety_notes[:4],
        "source": "tavily+local",
    }
    if tavily.get("sources"):
        merged["sources"] = tavily["sources"]
    return merged


class LocalFactRetrieving(Protocol):
    entries: list[dict[str, Any]]

    def retrieve(self, label_candidates: list[str], limit: int = 6) -> dict[str, Any]: ...


class RemoteFactRetrieving(Protocol):
    @property
    def is_configured(self) -> bool: ...

    def retrieve_for_card(self, card: dict[str, Any], limit: int = 4) -> dict[str, Any] | None: ...

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        search_question: str,
        limit: int = 4,
    ) -> dict[str, Any] | None: ...


class FactRetrievalService:
    def __init__(
        self,
        *,
        local: LocalFactRetrieving,
        remote: RemoteFactRetrieving,
    ) -> None:
        self.local = local
        self.remote = remote

    @property
    def fact_count(self) -> int:
        return len(self.local.entries)

    @property
    def remote_is_configured(self) -> bool:
        return self.remote.is_configured

    def retrieve_for_scan(
        self,
        card: dict[str, Any],
        label_candidates: list[str],
    ) -> dict[str, Any]:
        local = self.local.retrieve(label_candidates)
        remote = self.remote.retrieve_for_card(card)
        return merge_retrieved_facts(local, remote)

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        label_candidates: list[str],
        search_question: str,
    ) -> tuple[dict[str, Any], str]:
        local = self.local.retrieve(label_candidates)
        remote = self.remote.retrieve_for_question(card, search_question)
        retrieved = merge_retrieved_facts(local, remote)
        source = "tavily+local" if remote else str(local.get("source") or "local")
        retrieved["source"] = source
        return retrieved, source
