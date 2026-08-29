"""Focused contracts for local and Tavily fact retrieval adapters."""

from __future__ import annotations

import json
from types import SimpleNamespace

from fact_retrieval import FactRetrievalService
from kida_config import ServerConfiguration
from local_fact_store import LocalFactStore
from tavily_fact_retriever import TavilyFactRetriever


def test_local_store_ranks_aliases_and_preserves_unknown_fallback() -> None:
    store = LocalFactStore(entries=[
        {
            "label": "cup",
            "aliases": ["coffee mug"],
            "facts": ["A cup holds water."],
            "safetyNotes": ["Use care with hot drinks."],
            "suggestedQuestions": ["What can it hold?"],
        }
    ])

    matched = store.retrieve(["coffee mug"], limit=1)
    unknown = store.retrieve(["fictional gizmo"])

    assert matched == {
        "label": "cup",
        "facts": ["A cup holds water."],
        "safetyNotes": ["Use care with hot drinks."],
        "suggestedQuestions": ["What can it hold?"],
    }
    assert unknown["label"] == "fictional gizmo"
    assert len(unknown["facts"]) == 2
    assert len(unknown["suggestedQuestions"]) == 3


def test_tavily_builds_request_sanitizes_response_and_caches() -> None:
    calls: list[tuple[object, dict]] = []
    response_body = {
        "results": [
            {
                "title": " Cup facts ",
                "url": "https://example.test/cup",
                "content": (
                    "A cup can hold water for drinking. "
                    "Watch this video for reviews. "
                    "A laptop has a keyboard."
                ),
            }
        ]
    }

    def opener(request: object, **kwargs: object) -> FakeResponse:
        calls.append((request, kwargs))
        return FakeResponse(response_body)

    retriever = TavilyFactRetriever(
        configuration=make_configuration(
            tavily_api_key="fixture-key",
            tavily_timeout=2.5,
            tavily_cache_ttl=60,
        ),
        opener=opener,
        clock=lambda: 100.0,
        ssl_context=None,
    )
    card = {
        "primaryLabel": "coffee mug",
        "brand": "Kida",
        "material": "ceramic",
        "shape": "round",
        "colors": ["blue"],
    }

    first = retriever.retrieve_for_card(card)
    second = retriever.retrieve_for_card(card)

    assert first == second
    assert first is not None
    assert first["facts"] == ["A cup can hold water for drinking"]
    assert first["sources"] == [{"title": "Cup facts", "url": "https://example.test/cup"}]
    assert len(calls) == 1
    request, kwargs = calls[0]
    assert request.full_url == "https://api.tavily.com/search"
    assert request.get_header("Authorization") == "Bearer fixture-key"
    assert kwargs["timeout"] == 2.5
    payload = json.loads(request.data)
    assert payload["safe_search"] is True
    assert "Kida cup ceramic round blue" in payload["query"]


def test_tavily_skips_unavailable_unsafe_and_high_risk_requests() -> None:
    calls = 0

    def opener(*_args: object, **_kwargs: object) -> FakeResponse:
        nonlocal calls
        calls += 1
        return FakeResponse({"results": []})

    unavailable = TavilyFactRetriever(configuration=make_configuration(), opener=opener)
    configured = TavilyFactRetriever(
        configuration=make_configuration(tavily_api_key="key"),
        opener=opener,
    )

    assert unavailable.retrieve_for_card({"primaryLabel": "cup"}) is None
    assert configured.search(query="How could this kill someone?", label="cup") is None
    assert configured.retrieve_for_card({"primaryLabel": "knife"}) is None
    assert configured.retrieve_for_card({
        "primaryLabel": "candle",
        "riskLevel": "high",
        "safetyNotes": ["A visible flame is burning."],
    }) is None
    assert calls == 0


def test_tavily_transport_failure_returns_none() -> None:
    def opener(*_args: object, **_kwargs: object) -> FakeResponse:
        raise TimeoutError("fixture timeout")

    retriever = TavilyFactRetriever(
        configuration=make_configuration(tavily_api_key="key"),
        opener=opener,
    )

    assert retriever.retrieve_for_card({"primaryLabel": "cup"}) is None


def test_service_owns_local_remote_merge_and_source_policy() -> None:
    local_result = {
        "label": "cup",
        "facts": ["A cup holds liquids."],
        "safetyNotes": [],
        "suggestedQuestions": ["What can it hold?"],
    }
    remote_result = {
        "label": "cup",
        "facts": ["A cup can hold water for drinking"],
        "safetyNotes": ["Ask a grown-up about hot drinks."],
        "sources": [{"title": "Source", "url": "https://example.test"}],
        "source": "tavily",
    }
    local = SimpleNamespace(entries=[{}], retrieve=lambda *_args, **_kwargs: dict(local_result))
    remote = FakeRemote(remote_result)
    service = FactRetrievalService(local=local, remote=remote)

    scan = service.retrieve_for_scan({"primaryLabel": "cup"}, ["cup"])
    question, source = service.retrieve_for_question(
        {"primaryLabel": "cup"},
        ["cup"],
        "What can it hold?",
    )

    assert scan["source"] == "tavily+local"
    assert scan["facts"] == [
        "A cup holds liquids.",
        "A cup can hold water for drinking",
    ]
    assert question["sources"] == remote_result["sources"]
    assert source == "tavily+local"
    assert remote.card_calls == 1
    assert remote.question_calls == 1


class FakeResponse:
    def __init__(self, payload: dict) -> None:
        self.payload = payload

    def __enter__(self) -> "FakeResponse":
        return self

    def __exit__(self, *_args: object) -> None:
        return None

    def read(self) -> bytes:
        return json.dumps(self.payload).encode("utf-8")


class FakeRemote:
    def __init__(self, result: dict | None) -> None:
        self.result = result
        self.card_calls = 0
        self.question_calls = 0

    @property
    def is_configured(self) -> bool:
        return True

    def retrieve_for_card(self, _card: dict, limit: int = 4) -> dict | None:
        self.card_calls += 1
        return self.result

    def retrieve_for_question(
        self,
        _card: dict,
        _question: str,
        limit: int = 4,
    ) -> dict | None:
        self.question_calls += 1
        return self.result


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
