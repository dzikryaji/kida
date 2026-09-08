"""Compatibility facade for fact-retrieval package modules."""

from kida_server.domain.retrieval import (
    FACT_VERB_WORDS,
    FIRST_SECOND_PERSON_WORDS,
    FRAGMENT_START_WORDS,
    WEB_META_WORDS,
    clean_text,
    is_good_retrieved_fact,
    is_relevant_retrieved_fact,
    is_safe_fact_snippet,
    merge_retrieved_facts,
    question_search_query,
    split_fact_candidates,
    tavily_query_for,
    word_tokens,
)
from kida_server.services.fact_retrieval import (
    FactRetrievalService,
    LocalFactRetrieving,
    RemoteFactRetrieving,
)

__all__ = [
    "FACT_VERB_WORDS",
    "FIRST_SECOND_PERSON_WORDS",
    "FRAGMENT_START_WORDS",
    "WEB_META_WORDS",
    "FactRetrievalService",
    "LocalFactRetrieving",
    "RemoteFactRetrieving",
    "clean_text",
    "is_good_retrieved_fact",
    "is_relevant_retrieved_fact",
    "is_safe_fact_snippet",
    "merge_retrieved_facts",
    "question_search_query",
    "split_fact_candidates",
    "tavily_query_for",
    "word_tokens",
]
