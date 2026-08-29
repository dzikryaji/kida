"""Tests for dependency-light server configuration parsing."""

from __future__ import annotations

import pytest

from kida_config import ConfigurationError, ServerConfiguration, parse_server_configuration


def test_defaults_match_the_existing_server_contract() -> None:
    config = ServerConfiguration.from_environment({})

    assert config.host == "0.0.0.0"
    assert config.port == 8787
    assert config.token == ""
    assert config.fastvlm_timeout == 20.0
    assert config.fastvlm_command == ""
    assert config.vlm_source == "local-vlm"
    assert config.tavily_api_key == ""
    assert config.tavily_timeout == 8.0
    assert config.tavily_cache_ttl == 86400.0
    assert config.sticker_warmup is True
    assert config.sticker_model == "birefnet-general-lite"


def test_values_are_trimmed_and_kida_tavily_key_has_precedence() -> None:
    environment = {
        "KIDA_VLM_HOST": " 127.0.0.1 ",
        "KIDA_VLM_PORT": "9000",
        "KIDA_VLM_SERVER_TOKEN": " secret ",
        "KIDA_FASTVLM_TIMEOUT": "45.5",
        "KIDA_FASTVLM_COMMAND": " runner --image {image} ",
        "KIDA_VLM_SOURCE": " mlx-test ",
        "KIDA_TAVILY_API_KEY": " primary ",
        "TAVILY_API_KEY": "secondary",
        "KIDA_TAVILY_TIMEOUT": "3.5",
        "KIDA_TAVILY_CACHE_TTL": "60",
        "KIDA_STICKER_MODEL": " fixture-model ",
    }

    config = ServerConfiguration.from_environment(environment)

    assert config.host == "127.0.0.1"
    assert config.port == 9000
    assert config.token == "secret"
    assert config.fastvlm_timeout == 45.5
    assert config.fastvlm_command == "runner --image {image}"
    assert config.vlm_source == "mlx-test"
    assert config.tavily_api_key == "primary"
    assert config.tavily_timeout == 3.5
    assert config.tavily_cache_ttl == 60.0
    assert config.sticker_model == "fixture-model"


def test_secret_placeholders_are_unavailable_and_tavily_falls_through() -> None:
    config = ServerConfiguration.from_environment({
        "KIDA_VLM_SERVER_TOKEN": "$(KIDA_VLM_SERVER_TOKEN)",
        "KIDA_TAVILY_API_KEY": "$(KIDA_TAVILY_API_KEY)",
        "TAVILY_API_KEY": " fallback-key ",
    })

    assert config.token == ""
    assert config.tavily_api_key == "fallback-key"


@pytest.mark.parametrize("value", ["0", "false", "no", "off", " OFF "])
def test_sticker_warmup_false_values_match_existing_behavior(value: str) -> None:
    config = ServerConfiguration.from_environment({"KIDA_STICKER_WARMUP": value})

    assert config.sticker_warmup is False


@pytest.mark.parametrize(
    ("key", "value"),
    [
        ("KIDA_VLM_PORT", "not-an-int"),
        ("KIDA_FASTVLM_TIMEOUT", "not-a-float"),
        ("KIDA_TAVILY_TIMEOUT", "not-a-float"),
        ("KIDA_TAVILY_CACHE_TTL", "not-a-float"),
    ],
)
def test_invalid_numbers_raise_a_typed_configuration_error(key: str, value: str) -> None:
    with pytest.raises(ConfigurationError, match=key):
        ServerConfiguration.from_environment({key: value})


def test_cli_values_override_environment_without_mutating_it() -> None:
    environment = {
        "KIDA_VLM_HOST": "env-host",
        "KIDA_VLM_PORT": "8000",
        "KIDA_VLM_SERVER_TOKEN": "env-token",
        "KIDA_FASTVLM_TIMEOUT": "21",
    }
    original = dict(environment)

    config = parse_server_configuration(
        ["--host", "cli-host", "--port", "9001", "--token", " cli-token ", "--fastvlm-timeout", "33"],
        environment=environment,
    )

    assert config.host == "cli-host"
    assert config.port == 9001
    assert config.token == "cli-token"
    assert config.fastvlm_timeout == 33.0
    assert environment == original
