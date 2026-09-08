"""Compatibility facade for the packaged Tavily adapter."""

from kida_server.adapters.tavily_facts import (
    TAVILY_ENDPOINT,
    TavilyFactRetriever,
    certifi,
    tavily_ssl_context,
)

__all__ = [
    "TAVILY_ENDPOINT",
    "TavilyFactRetriever",
    "certifi",
    "tavily_ssl_context",
]
