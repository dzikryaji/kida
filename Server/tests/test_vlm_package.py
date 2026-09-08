"""Package ownership and independent-failure contracts for VLM adapters."""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

import pytest

import fastvlm_subprocess as legacy_subprocess
import heuristic_card_provider as legacy_heuristic
import mlx_vlm_runner as legacy_runner
from kida_server.adapters.heuristic_vlm import HeuristicCardProvider
from kida_server.adapters.mlx_output import extract_card
from kida_server.adapters.mlx_runner import parse_args, run_mlx_generate
from kida_server.adapters.vlm_subprocess import FastVLMSubprocessAdapter
from kida_server.config import ServerConfiguration


def configuration(command: str) -> ServerConfiguration:
    return ServerConfiguration(
        host="0.0.0.0",
        port=8787,
        token="",
        fastvlm_timeout=20.0,
        fastvlm_command=command,
        vlm_source="local-vlm",
        tavily_api_key="",
        tavily_timeout=8.0,
        tavily_cache_ttl=86400.0,
        sticker_warmup=True,
        sticker_model="birefnet-general-lite",
    )


def test_legacy_vlm_modules_are_identity_preserving_facades() -> None:
    assert legacy_subprocess.FastVLMSubprocessAdapter is FastVLMSubprocessAdapter
    assert legacy_heuristic.HeuristicCardProvider is HeuristicCardProvider
    assert legacy_runner.extract_card is extract_card
    assert legacy_runner.parse_args is parse_args
    assert legacy_runner.run_mlx_generate is run_mlx_generate


def test_subprocess_adapter_removes_temporary_files_after_success() -> None:
    temporary_paths: list[Path] = []

    def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
        temporary_paths.extend(
            [Path(command[command.index("--image") + 1]), Path(command[command.index("--prompt-file") + 1])]
        )
        assert all(path.exists() for path in temporary_paths)
        return subprocess.CompletedProcess(command, 0, stdout='{"primaryLabel":"cup"}', stderr="")

    adapter = FastVLMSubprocessAdapter(
        configuration("fixture --image {image} --prompt-file {prompt}"),
        runner=runner,
    )

    assert adapter.understand(b"image", {"label": "cup"}) == {"primaryLabel": "cup"}
    assert temporary_paths
    assert all(not path.exists() for path in temporary_paths)


def test_subprocess_adapter_propagates_timeout_and_still_removes_temporary_files() -> None:
    temporary_paths: list[Path] = []

    def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
        temporary_paths.extend([Path(command[-3]), Path(command[-1])])
        raise subprocess.TimeoutExpired(command, timeout=1.5)

    adapter = FastVLMSubprocessAdapter(configuration("fixture"), runner=runner)

    with pytest.raises(subprocess.TimeoutExpired):
        adapter.understand(b"image", {"label": "cup"}, timeout=1.5)

    assert temporary_paths
    assert all(not path.exists() for path in temporary_paths)


def test_heuristic_adapter_delegates_to_package_domain_sanitation() -> None:
    provider = HeuristicCardProvider()

    card = provider.sanitize(
        {"primaryLabel": "knife", "personality": "cool", "emotion": "happy"},
        {"label": "knife", "confidence": 0.7, "alternatives": []},
    )

    assert card["riskLevel"] == "high"
    assert card["personality"] == "cautious"
    assert card["emotion"] == "angry"


def test_mlx_runner_preserves_environment_defaults_and_prompt_alias(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("KIDA_MLX_VLM_MODEL", "fixture-model")
    monkeypatch.setenv("KIDA_MLX_MAX_TOKENS", "222")
    monkeypatch.setenv("KIDA_MLX_TEMP", "0.25")
    monkeypatch.setenv("KIDA_MLX_IMAGE_MAX_EDGE", "640")
    monkeypatch.setenv("KIDA_MLX_THINKING_MODE", "adaptive")
    monkeypatch.setattr(sys, "argv", ["mlx_vlm_runner.py", "--image", "image.jpg", "--prompt", "prompt.txt"])

    args = parse_args()

    assert args.model == "fixture-model"
    assert args.prompt_file == "prompt.txt"
    assert args.max_tokens == 222
    assert args.temp == 0.25
    assert args.image_max_edge == 640
    assert args.thinking_mode == "adaptive"


def test_mlx_runner_preserves_partial_json_and_plain_text_fallbacks() -> None:
    partial = extract_card('prefix {"primaryLabel":"book","visualSummary":"A small book')
    plain = extract_card("The camera sees a cup on the table.")

    assert partial["primaryLabel"] == "book"
    assert partial["visualSummary"] == "A small book"
    assert plain["primaryLabel"] == "cup"
    assert plain["visualSummary"] == "The camera sees a cup on the table."


def test_mlx_runner_retries_without_unsupported_thinking_mode(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    prompt = tmp_path / "prompt.txt"
    prompt.write_text("fixture prompt", encoding="utf-8")
    commands: list[list[str]] = []

    def fake_run(command: list[str]) -> subprocess.CompletedProcess[str]:
        commands.append(command)
        if len(commands) == 1:
            return subprocess.CompletedProcess(
                command,
                2,
                stdout="",
                stderr="unrecognized arguments: --thinking-mode",
            )
        return subprocess.CompletedProcess(command, 0, stdout='{"primaryLabel":"cup"}', stderr="")

    monkeypatch.setattr("kida_server.adapters.mlx_runner.run_command", fake_run)
    args = argparse.Namespace(
        model="Qwen3-VL-fixture",
        image="image.jpg",
        prompt_file=str(prompt),
        max_tokens=100,
        temp=0.0,
        image_max_edge=0,
        thinking_mode=None,
    )

    assert run_mlx_generate(args) == '{"primaryLabel":"cup"}'
    assert "--thinking-mode" in commands[0]
    assert "--thinking-mode" not in commands[1]


@pytest.mark.parametrize(
    ("unsupported_flag", "replacement_flag"),
    [
        ("--no-verbose", None),
        ("--temperature", "--temp"),
    ],
)
def test_mlx_runner_preserves_legacy_flag_retries(
    unsupported_flag: str,
    replacement_flag: str | None,
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    prompt = tmp_path / "prompt.txt"
    prompt.write_text("fixture prompt", encoding="utf-8")
    commands: list[list[str]] = []

    def fake_run(command: list[str]) -> subprocess.CompletedProcess[str]:
        commands.append(command)
        if len(commands) == 1:
            return subprocess.CompletedProcess(
                command,
                2,
                stdout="",
                stderr=f"unrecognized arguments: {unsupported_flag}",
            )
        return subprocess.CompletedProcess(command, 0, stdout="complete", stderr="")

    monkeypatch.setattr("kida_server.adapters.mlx_runner.run_command", fake_run)
    args = argparse.Namespace(
        model="fixture-model",
        image="image.jpg",
        prompt_file=str(prompt),
        max_tokens=100,
        temp=0.25,
        image_max_edge=0,
        thinking_mode=None,
    )

    assert run_mlx_generate(args) == "complete"
    assert unsupported_flag in commands[0]
    assert unsupported_flag not in commands[1]
    if replacement_flag:
        assert replacement_flag in commands[1]
