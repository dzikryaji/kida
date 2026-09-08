"""Compatibility facade for the package-owned server configuration."""

from kida_server.config import (
    ConfigurationError,
    ServerConfiguration,
    parse_server_configuration,
)

__all__ = [
    "ConfigurationError",
    "ServerConfiguration",
    "parse_server_configuration",
]
