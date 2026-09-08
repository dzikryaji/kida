"""Fact-retrieval orchestration against local and remote ports."""

from __future__ import annotations

from typing import Any, Protocol

from kida_server.domain.retrieval import merge_retrieved_facts


class LocalFactRetrieving(Protocol):
    entries: list[dict[str, Any]]

    def retrieve(self, label_candidates: list[str], limit: int = 6) -> dict[str, Any]: ...


class RemoteFactRetrieving(Protocol):
    @property
    def is_configured(self) -> bool: ...

    def retrieve_for_card(self, card: dict[str, Any], limit: int = 4) -> dict[str, Any] | None: ...

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        search_question: str,
        limit: int = 4,
    ) -> dict[str, Any] | None: ...


class FactRetrievalService:
    def __init__(
        self,
        *,
        local: LocalFactRetrieving,
        remote: RemoteFactRetrieving,
    ) -> None:
        self.local = local
        self.remote = remote

    @property
    def fact_count(self) -> int:
        return len(self.local.entries)

    @property
    def remote_is_configured(self) -> bool:
        return self.remote.is_configured

    def retrieve_for_scan(
        self,
        card: dict[str, Any],
        label_candidates: list[str],
    ) -> dict[str, Any]:
        local = self.local.retrieve(label_candidates)
        remote = self.remote.retrieve_for_card(card)
        return merge_retrieved_facts(local, remote)

    def retrieve_for_question(
        self,
        card: dict[str, Any],
        label_candidates: list[str],
        search_question: str,
    ) -> tuple[dict[str, Any], str]:
        local = self.local.retrieve(label_candidates)
        remote = self.remote.retrieve_for_question(card, search_question)
        retrieved = merge_retrieved_facts(local, remote)
        source = "tavily+local" if remote else str(local.get("source") or "local")
        retrieved["source"] = source
        return retrieved, source
