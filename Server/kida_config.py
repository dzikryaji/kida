"""Dependency-light configuration for the Kida HTTP server."""

from __future__ import annotations

import argparse
import os
from dataclasses import dataclass, replace
from typing import Mapping, Sequence


class ConfigurationError(ValueError):
    """A public environment value cannot be parsed."""


def _text(environment: Mapping[str, str], key: str, default: str) -> str:
    return environment.get(key, default).strip()


def _secret(value: str) -> str:
    value = value.strip()
    return "" if "$(" in value else value


def _integer(environment: Mapping[str, str], key: str, default: int) -> int:
    raw = _text(environment, key, str(default))
    try:
        return int(raw)
    except ValueError as error:
        raise ConfigurationError(f"{key} must be an integer, received {raw!r}") from error


def _number(environment: Mapping[str, str], key: str, default: float) -> float:
    raw = _text(environment, key, str(default))
    try:
        return float(raw)
    except ValueError as error:
        raise ConfigurationError(f"{key} must be a number, received {raw!r}") from error


@dataclass(frozen=True)
class ServerConfiguration:
    host: str
    port: int
    token: str
    fastvlm_timeout: float
    fastvlm_command: str
    vlm_source: str
    tavily_api_key: str
    tavily_timeout: float
    tavily_cache_ttl: float
    sticker_warmup: bool
    sticker_model: str

    @classmethod
    def from_environment(
        cls,
        environment: Mapping[str, str] | None = None,
    ) -> "ServerConfiguration":
        values = os.environ if environment is None else environment
        primary_tavily_key = _secret(values.get("KIDA_TAVILY_API_KEY", ""))
        fallback_tavily_key = _secret(values.get("TAVILY_API_KEY", ""))
        warmup = _text(values, "KIDA_STICKER_WARMUP", "1").lower() not in {
            "0", "false", "no", "off"
        }
        return cls(
            host=_text(values, "KIDA_VLM_HOST", "0.0.0.0"),
            port=_integer(values, "KIDA_VLM_PORT", 8787),
            token=_secret(values.get("KIDA_VLM_SERVER_TOKEN", "")),
            fastvlm_timeout=_number(values, "KIDA_FASTVLM_TIMEOUT", 20.0),
            fastvlm_command=_text(values, "KIDA_FASTVLM_COMMAND", ""),
            vlm_source=_text(values, "KIDA_VLM_SOURCE", "local-vlm"),
            tavily_api_key=primary_tavily_key or fallback_tavily_key,
            tavily_timeout=_number(values, "KIDA_TAVILY_TIMEOUT", 8.0),
            tavily_cache_ttl=_number(values, "KIDA_TAVILY_CACHE_TTL", 86400.0),
            sticker_warmup=warmup,
            sticker_model=_text(values, "KIDA_STICKER_MODEL", "birefnet-general-lite"),
        )


def parse_server_configuration(
    arguments: Sequence[str] | None = None,
    *,
    environment: Mapping[str, str] | None = None,
) -> ServerConfiguration:
    """Parse CLI overrides on top of the public environment contract."""
    base = ServerConfiguration.from_environment(environment)
    parser = argparse.ArgumentParser(description="Run Kida's local Mac VLM + RAG server.")
    parser.add_argument("--host", default=base.host)
    parser.add_argument("--port", type=int, default=base.port)
    parser.add_argument("--token", default=base.token)
    parser.add_argument("--fastvlm-timeout", type=float, default=base.fastvlm_timeout)
    parsed = parser.parse_args(arguments)
    return replace(
        base,
        host=parsed.host.strip(),
        port=parsed.port,
        token=_secret(parsed.token),
        fastvlm_timeout=parsed.fastvlm_timeout,
    )
