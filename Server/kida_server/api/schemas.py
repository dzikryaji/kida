"""Pure request decoding and response construction for Kida's HTTP API."""

from __future__ import annotations

import base64
from dataclasses import dataclass
from typing import Any


def _decode_image(payload: dict[str, Any]) -> bytes:
    image_payload = payload.get("image") or {}
    image_bytes = base64.b64decode(image_payload.get("data", ""), validate=True)
    if not image_bytes:
        raise ValueError("Missing image data")
    return image_bytes


@dataclass(frozen=True)
class UnderstandRequest:
    image_bytes: bytes
    detector: dict[str, Any]

    @classmethod
    def from_payload(cls, payload: dict[str, Any]) -> "UnderstandRequest":
        return cls(
            image_bytes=_decode_image(payload),
            detector=payload.get("detector") or {},
        )


@dataclass(frozen=True)
class RetrievalRequest:
    raw_card: Any
    object_label: Any
    search_question: Any
    child_question: Any

    @classmethod
    def from_payload(cls, payload: dict[str, Any]) -> "RetrievalRequest":
        return cls(
            raw_card=payload.get("objectIntelligence"),
            object_label=payload.get("objectLabel") or "object",
            search_question=payload.get("searchQuestion"),
            child_question=payload.get("childQuestion"),
        )


@dataclass(frozen=True)
class StickerRequest:
    image_bytes: bytes

    @classmethod
    def from_payload(cls, payload: dict[str, Any]) -> "StickerRequest":
        return cls(image_bytes=_decode_image(payload))


def understanding_response(
    *,
    card: dict[str, Any],
    retrieved: dict[str, Any],
    suggested_questions: list[Any],
    source: str,
) -> dict[str, Any]:
    return {
        "objectIntelligence": card,
        "retrievedFacts": retrieved,
        "suggestedQuestions": suggested_questions,
        "source": source,
    }


def retrieval_response(
    *,
    retrieved: dict[str, Any],
    source: str,
    search_question: str,
    tavily_configured: bool,
) -> dict[str, Any]:
    return {
        "retrievedFacts": retrieved,
        "source": source,
        "searchQuestion": search_question,
        "tavilyConfigured": tavily_configured,
    }


def sticker_response(
    *,
    png: bytes,
    width: int,
    height: int,
    source: str,
) -> dict[str, Any]:
    return {
        "sticker": {
            "mimeType": "image/png",
            "data": base64.b64encode(png).decode("ascii"),
        },
        "width": width,
        "height": height,
        "source": source,
    }


def health_response(
    *,
    fastvlm_configured: bool,
    vlm_source: str,
    fact_count: int,
    tavily_configured: bool,
    sticker_backend: bool,
    sticker_warmup: dict[str, Any],
) -> dict[str, Any]:
    return {
        "ok": True,
        "fastVLMConfigured": fastvlm_configured,
        "vlmSource": vlm_source,
        "facts": fact_count,
        "tavilyConfigured": tavily_configured,
        "stickerBackend": sticker_backend,
        "stickerWarmup": sticker_warmup,
    }


def error_response(error: object) -> dict[str, str]:
    return {"error": str(error)}
