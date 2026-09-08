"""Compatibility facade for the package-owned FastVLM subprocess adapter."""

from kida_server.adapters.vlm_subprocess import (
    FastVLMSubprocessAdapter,
    Runner,
    build_prompt,
    extract_json_object,
)

__all__ = [
    "FastVLMSubprocessAdapter",
    "Runner",
    "build_prompt",
    "extract_json_object",
]
