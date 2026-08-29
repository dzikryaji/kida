"""Focused contracts for server VLM subprocess and heuristic adapters."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from types import SimpleNamespace

import pytest

import mlx_vlm_runner
from fastvlm_subprocess import FastVLMSubprocessAdapter
from heuristic_card_provider import HeuristicCardProvider
from kida_config import ServerConfiguration


def test_subprocess_adapter_is_unavailable_without_a_command() -> None:
    calls = 0

    def runner(*_args: object, **_kwargs: object) -> subprocess.CompletedProcess[str]:
        nonlocal calls
        calls += 1
        return subprocess.CompletedProcess([], 0, stdout="{}", stderr="")

    adapter = FastVLMSubprocessAdapter(configuration=make_configuration(), runner=runner)

    assert adapter.understand(b"image", {"label": "cup"}, timeout=2) is None
    assert calls == 0


def test_subprocess_adapter_formats_files_timeout_and_nested_json() -> None:
    observed: dict[str, object] = {}

    def runner(command: list[str], **kwargs: object) -> subprocess.CompletedProcess[str]:
        observed["command"] = command
        observed["kwargs"] = kwargs
        image_path = Path(command[command.index("--image") + 1])
        prompt_path = Path(command[command.index("--prompt-file") + 1])
        observed["image"] = image_path.read_bytes()
        observed["prompt"] = prompt_path.read_text(encoding="utf-8")
        return subprocess.CompletedProcess(
            command,
            0,
            stdout='prefix {"objectIntelligence": {"primaryLabel": "cup"}} suffix',
            stderr="",
        )

    adapter = FastVLMSubprocessAdapter(
        configuration=make_configuration(
            fastvlm_command="python fixture.py --image {image} --prompt-file {prompt}"
        ),
        runner=runner,
    )

    result = adapter.understand(
        b"fixture-image",
        {"label": "cup", "confidence": 0.8, "alternatives": ["mug"]},
        timeout=7.5,
    )

    assert result == {"primaryLabel": "cup"}
    assert observed["image"] == b"fixture-image"
    assert "label: cup" in str(observed["prompt"])
    assert "alternatives: mug" in str(observed["prompt"])
    assert observed["kwargs"] == {
        "capture_output": True,
        "check": False,
        "text": True,
        "timeout": 7.5,
    }


def test_subprocess_adapter_appends_missing_placeholders_and_maps_failures() -> None:
    calls: list[list[str]] = []

    def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
        calls.append(command)
        return subprocess.CompletedProcess(command, 3, stdout="bad out", stderr="bad err")

    adapter = FastVLMSubprocessAdapter(
        configuration=make_configuration(fastvlm_command="python fixture.py"),
        runner=runner,
    )

    with pytest.raises(RuntimeError, match=r"(?s)exited 3.*bad out.*bad err"):
        adapter.understand(b"image", {"label": "cup"}, timeout=1)

    assert "--prompt" in calls[0]
    assert any(part.endswith("object.jpg") for part in calls[0])


@pytest.mark.parametrize("stdout", ["", "not json"])
def test_subprocess_adapter_rejects_empty_or_malformed_output(stdout: str) -> None:
    def runner(command: list[str], **_kwargs: object) -> subprocess.CompletedProcess[str]:
        return subprocess.CompletedProcess(command, 0, stdout=stdout, stderr="")

    adapter = FastVLMSubprocessAdapter(
        configuration=make_configuration(fastvlm_command="fixture"),
        runner=runner,
    )

    with pytest.raises(ValueError):
        adapter.understand(b"image", {"label": "cup"})


def test_heuristic_provider_preserves_safe_high_risk_and_known_grammar_gap() -> None:
    provider = HeuristicCardProvider()

    cup = provider.card({"label": "cup", "confidence": 0.8})
    knife = provider.card({"label": "knife", "confidence": 0.7})
    unknown = provider.card({"label": "", "confidence": 0.1})

    assert cup["personality"] == "cool"
    assert cup["riskLevel"] == "none"
    assert knife["riskLevel"] == "high"
    assert knife["personality"] == "cautious"
    assert knife["emotion"] == "angry"
    assert unknown["childDescription"] == "It looks like a object."
    assert unknown["functionality"].endswith("as a object.")


def test_mlx_runner_keeps_cli_aliases_and_missing_model_contract(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    image = tmp_path / "image.jpg"
    prompt = tmp_path / "prompt.txt"
    image.write_bytes(b"image")
    prompt.write_text("prompt", encoding="utf-8")
    monkeypatch.setenv("KIDA_MLX_MAX_TOKENS", "321")
    monkeypatch.setattr(
        sys,
        "argv",
        ["mlx_vlm_runner.py", "--image", str(image), "--prompt", str(prompt)],
    )

    args = mlx_vlm_runner.parse_args()

    assert args.prompt_file == str(prompt)
    assert args.max_tokens == 321
    with pytest.raises(SystemExit, match="Missing --model or KIDA_MLX_VLM_MODEL"):
        mlx_vlm_runner.run_mlx_generate(args)


def make_configuration(**overrides: object) -> ServerConfiguration:
    values = {
        "host": "0.0.0.0",
        "port": 8787,
        "token": "",
        "fastvlm_timeout": 20.0,
        "fastvlm_command": "",
        "vlm_source": "local-vlm",
        "tavily_api_key": "",
        "tavily_timeout": 8.0,
        "tavily_cache_ttl": 86400.0,
        "sticker_warmup": True,
        "sticker_model": "birefnet-general-lite",
    }
    values.update(overrides)
    return ServerConfiguration(**values)
