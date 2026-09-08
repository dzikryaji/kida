"""Tavily-backed object-fact retrieval adapter."""

from __future__ import annotations

import json
import re
import ssl
import time
import urllib.error
import urllib.request
from typing import Any, Callable

from kida_server.config import ServerConfiguration
from kida_server.domain.policy import normalize_label, risk_level_for
from kida_server.domain.retrieval import (
    clean_text,
    is_good_retrieved_fact,
    is_relevant_retrieved_fact,
    is_safe_fact_snippet,
    question_search_query,
    split_fact_candidates,
    tavily_query_for,
)
from kida_server.observability import SafeDiagnostics, stderr_diagnostics

try:
    import certifi
except Exception:  # pragma: no cover - optional CA-store repair only.
    certifi = None


TAVILY_ENDPOINT = "https://api.tavily.com/search"


def tavily_ssl_context(
    diagnostics: SafeDiagnostics | None = None,
) -> ssl.SSLContext | None:
    if certifi is None:
        return None
    try:
        return ssl.create_default_context(cafile=certifi.where())
    except Exception as error:
        (diagnostics or stderr_diagnostics()).failure(
            component="tavily",
            operation="ssl_context",
            error=error,
        )
        return None


class TavilyFactRetriever:
    def __init__(
        self,
        *,
        configuration: ServerConfiguration | None = None,
        opener: Callable[..., Any] = urllib.request.urlopen,
        clock: Callable[[], float] = time.time,
        ssl_context: ssl.SSLContext | None = None,
        diagnostics: SafeDiagnostics | None = None,
    ) -> None:
        self.configuration = configuration or ServerConfiguration.from_environment()
        self.opener = opener
        self.clock = clock
        self.diagnostics = diagnostics or stderr_diagnostics()
        self.ssl_context = (
            ssl_context
            if ssl_context is not None
            else tavily_ssl_context(self.diagnostics)
        )
        self.cache: dict[str, tuple[float, dict[str, Any]]] = {}

    @property
    def is_configured(self) -> bool:
        return bool(self.configuration.tavily_api_key)

    def retrieve_for_card(
        self,
        card: dict[str, Any],
        limit: int = 4,
    ) -> dict[str, Any] | None:
        label = normalize_label(str(card.get("primaryLabel") or "object"))
        return self.search(
            query=tavily_query_for(card),
            label=label,
            safety_notes=card.get("safetyNotes", []),
            suggested_risk=card.get("riskLevel"),
            limit=limit,
            cache_prefix="scan",
        )

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        search_question: str,
        limit: int = 4,
    ) -> dict[str, Any] | None:
        label = normalize_label(str(card.get("primaryLabel") or "object"))
        return self.search(
            query=question_search_query(card, search_question),
            label=label,
            safety_notes=card.get("safetyNotes", []),
            suggested_risk=card.get("riskLevel"),
            limit=limit,
            cache_prefix="question",
        )

    def search(
        self,
        *,
        query: str,
        label: str,
        safety_notes: list[str] | None = None,
        suggested_risk: str | None = None,
        limit: int = 4,
        cache_prefix: str = "scan",
    ) -> dict[str, Any] | None:
        if not self.is_configured:
            return None

        label = normalize_label(label)
        if risk_level_for(label, suggested_risk, safety_notes) == "high":
            return None

        query = clean_text(query, limit=220)
        if not query or not is_safe_fact_snippet(query):
            return None

        cache_key = f"{cache_prefix}:{query.lower()}"
        cached = self.cache.get(cache_key)
        if cached and self.clock() - cached[0] < self.configuration.tavily_cache_ttl:
            return cached[1]

        request = self._request(query)
        try:
            options: dict[str, Any] = {"timeout": self.configuration.tavily_timeout}
            if self.ssl_context is not None:
                options["context"] = self.ssl_context
            with self.opener(request, **options) as response:
                data = json.loads(response.read().decode("utf-8"))
        except urllib.error.HTTPError as error:
            error.read()
            self.diagnostics.failure(
                component="tavily",
                operation="search",
                error=error,
                status=error.code,
            )
            return None
        except Exception as error:
            self.diagnostics.failure(
                component="tavily",
                operation="search",
                error=error,
            )
            return None

        retrieved = self._sanitize_response(data, label, limit)
        if retrieved is not None:
            self.cache[cache_key] = (self.clock(), retrieved)
        return retrieved

    def _request(self, query: str) -> urllib.request.Request:
        payload = {
            "query": query,
            "search_depth": "basic",
            "chunks_per_source": 2,
            "max_results": 3,
            "topic": "general",
            "include_answer": False,
            "include_raw_content": False,
            "include_images": False,
            "include_image_descriptions": False,
            "include_favicon": False,
            "auto_parameters": False,
            "safe_search": True,
        }
        return urllib.request.Request(
            TAVILY_ENDPOINT,
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "Authorization": f"Bearer {self.configuration.tavily_api_key}",
                "Content-Type": "application/json",
            },
            method="POST",
        )

    @staticmethod
    def _sanitize_response(
        data: dict[str, Any],
        label: str,
        limit: int,
    ) -> dict[str, Any] | None:
        facts: list[str] = []
        sources: list[dict[str, str]] = []
        for result in data.get("results") or []:
            title = clean_text(result.get("title"), limit=100)
            url = re.sub(r"\s+", " ", str(result.get("url") or "")).strip()[:240]
            if title and url:
                sources.append({"title": title, "url": url})
            for candidate in split_fact_candidates(result.get("content") or ""):
                if (
                    is_good_retrieved_fact(candidate)
                    and is_relevant_retrieved_fact(candidate, label)
                    and candidate not in facts
                ):
                    facts.append(candidate)
                if len(facts) >= limit:
                    break
            if len(facts) >= limit:
                break
        if not facts:
            return None
        return {
            "label": label,
            "facts": facts[:limit],
            "safetyNotes": [
                "Ask a grown-up before opening, tasting, or using unfamiliar objects."
            ],
            "sources": sources[:3],
            "source": "tavily",
        }
