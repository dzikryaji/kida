#!/usr/bin/env python3
"""Compatibility CLI for the package-owned MLX VLM runner."""

from kida_server.adapters.mlx_output import (
    KNOWN_LABELS,
    candidate_json_objects,
    clean_list,
    clean_optional,
    extract_card,
    extract_partial_card,
    extract_partial_value,
    sanitize_card,
    split_list_text,
    strip_markdown_fences,
    summarize_text_output,
)
from kida_server.adapters.mlx_runner import (
    main,
    parse_args,
    prepare_image_for_mlx,
    remove_flag,
    run_command,
    run_mlx_generate,
)

__all__ = [
    "KNOWN_LABELS",
    "candidate_json_objects",
    "clean_list",
    "clean_optional",
    "extract_card",
    "extract_partial_card",
    "extract_partial_value",
    "main",
    "parse_args",
    "prepare_image_for_mlx",
    "remove_flag",
    "run_command",
    "run_mlx_generate",
    "sanitize_card",
    "split_list_text",
    "strip_markdown_fences",
    "summarize_text_output",
]


if __name__ == "__main__":
    main()
