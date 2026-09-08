"""Package ownership and boundary contracts for fact retrieval."""

from __future__ import annotations

import json
from types import SimpleNamespace

import fact_retrieval as legacy_retrieval
import local_fact_store as legacy_local
import tavily_fact_retriever as legacy_tavily

from kida_server.adapters.local_facts import LocalFactStore
from kida_server.adapters.tavily_facts import TavilyFactRetriever
from kida_server.config import ServerConfiguration
from kida_server.domain.retrieval import question_search_query
from kida_server.services.fact_retrieval import FactRetrievalService


def configuration(**overrides: object) -> ServerConfiguration:
    values = {
        "host": "0.0.0.0",
        "port": 8787,
        "token": "",
        "fastvlm_timeout": 20.0,
        "fastvlm_command": "",
        "vlm_source": "local-vlm",
        "tavily_api_key": "fixture-key",
        "tavily_timeout": 2.5,
        "tavily_cache_ttl": 60.0,
        "sticker_warmup": True,
        "sticker_model": "birefnet-general-lite",
    }
    values.update(overrides)
    return ServerConfiguration(**values)


def test_legacy_retrieval_modules_are_identity_preserving_facades() -> None:
    assert legacy_retrieval.FactRetrievalService is FactRetrievalService
    assert legacy_local.LocalFactStore is LocalFactStore
    assert legacy_tavily.TavilyFactRetriever is TavilyFactRetriever
    assert legacy_retrieval.question_search_query is question_search_query


def test_local_store_loads_existing_default_json_resource() -> None:
    store = LocalFactStore()

    assert len(store.entries) > 0
    assert any(entry.get("label") == "cup" for entry in store.entries)
    assert store.retrieve(["coffee mug"], limit=1)["label"] == "cup"


def test_question_query_preserves_card_context_and_limits_input() -> None:
    query = question_search_query(
        {
            "primaryLabel": "coffee mug",
            "childDescription": " A blue ceramic cup. ",
            "functionality": " It holds a drink. ",
        },
        "What can this object safely hold?" + " extra" * 50,
    )

    assert query.startswith("kid friendly educational answer about a cup")
    assert "A blue ceramic cup." in query
    assert "It holds a drink." in query
    assert "What can this object safely hold?" in query
    assert len(query) < 400


def test_tavily_cache_separates_routes_and_expires_after_ttl() -> None:
    now = [100.0]
    calls: list[dict] = []

    def opener(request: object, **_kwargs: object) -> FakeResponse:
        calls.append(json.loads(request.data))
        return FakeResponse({
            "results": [{
                "title": "Cup facts",
                "url": "https://example.test/cup",
                "content": "A cup can hold water for drinking.",
            }]
        })

    retriever = TavilyFactRetriever(
        configuration=configuration(),
        opener=opener,
        clock=lambda: now[0],
        ssl_context=None,
    )
    card = {"primaryLabel": "cup", "childDescription": "A cup.", "functionality": "It holds drinks."}

    assert retriever.retrieve_for_card(card) is not None
    assert retriever.retrieve_for_card(card) is not None
    assert retriever.retrieve_for_question(card, "What is this used for?") is not None
    now[0] = 161.0
    assert retriever.retrieve_for_card(card) is not None

    assert len(calls) == 3
    assert calls[0]["query"] != calls[1]["query"]
    assert calls[0]["query"] == calls[2]["query"]


def test_service_preserves_local_only_question_source() -> None:
    local_result = {
        "label": "cup",
        "facts": ["A cup holds liquids."],
        "safetyNotes": [],
        "suggestedQuestions": [],
    }
    local = SimpleNamespace(entries=[{}], retrieve=lambda *_args, **_kwargs: dict(local_result))
    remote = SimpleNamespace(
        is_configured=False,
        retrieve_for_card=lambda *_args, **_kwargs: None,
        retrieve_for_question=lambda *_args, **_kwargs: None,
    )
    service = FactRetrievalService(local=local, remote=remote)

    scan = service.retrieve_for_scan({"primaryLabel": "cup"}, ["cup"])
    question, source = service.retrieve_for_question(
        {"primaryLabel": "cup"},
        ["cup"],
        "What is this used for?",
    )

    assert "source" not in scan
    assert question["source"] == "local"
    assert source == "local"


class FakeResponse:
    def __init__(self, payload: dict) -> None:
        self.payload = payload

    def __enter__(self) -> "FakeResponse":
        return self

    def __exit__(self, *_args: object) -> None:
        return None

    def read(self) -> bytes:
        return json.dumps(self.payload).encode("utf-8")
