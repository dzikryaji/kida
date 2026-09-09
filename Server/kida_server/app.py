"""Kida server composition root and process startup."""

from __future__ import annotations

from collections.abc import Callable, Sequence
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any

from kida_server.adapters.heuristic_vlm import HeuristicCardProvider
from kida_server.adapters.local_facts import LocalFactStore
from kida_server.adapters.sticker import StickerAdapter
from kida_server.adapters.tavily_facts import TavilyFactRetriever
from kida_server.adapters.vlm_subprocess import FastVLMSubprocessAdapter
from kida_server.api.application import KidaApplication, build_application
from kida_server.api.handler import make_handler
from kida_server.config import ServerConfiguration, parse_server_configuration
from kida_server.domain.object_card import sanitized_card
from kida_server.domain.policy import (
    clean_text,
    is_safe_fact_snippet,
    is_safe_search_question,
    normalize_label,
    risk_level_for,
    sanitize_short_text,
)
from kida_server.observability import stderr_diagnostics
from kida_server.services.fact_retrieval import FactRetrievalService
from kida_server.services.object_understanding import ObjectUnderstandingService
from kida_server.services.question_retrieval import QuestionRetrievalService
from kida_server.services.sticker_generation import StickerGenerationService


TextOutput = Callable[[str], None]
DIAGNOSTICS = stderr_diagnostics()


LOCAL_FACT_STORE = LocalFactStore()
TAVILY_FACT_RETRIEVER = TavilyFactRetriever(diagnostics=DIAGNOSTICS)
FACT_RETRIEVAL = FactRetrievalService(
    local=LOCAL_FACT_STORE,
    remote=TAVILY_FACT_RETRIEVER,
)
FASTVLM = FastVLMSubprocessAdapter()
HEURISTIC = HeuristicCardProvider()
STICKER = StickerAdapter()


def _report_vlm_failure(_message: str) -> None:
    DIAGNOSTICS.provider_fallback(
        provider="fastvlm",
        fallback="heuristic",
    )


def _report_sticker_warmup(message: str) -> None:
    if message.startswith("Sticker warmup ready"):
        status = "ready"
    elif message.startswith("Sticker warmup skipped"):
        status = "unavailable"
    elif message.startswith("Sticker warmup failed"):
        status = "failed"
    else:
        status = "unknown"
    DIAGNOSTICS.warmup(component="sticker", status=status)


def _object_understanding_service(vlm_timeout: float) -> ObjectUnderstandingService:
    configuration = ServerConfiguration.from_environment()
    return ObjectUnderstandingService(
        vlm=FASTVLM,
        heuristic=HEURISTIC,
        retrieval=FACT_RETRIEVAL,
        vlm_source=configuration.vlm_source,
        vlm_timeout=vlm_timeout,
        report_vlm_failure=_report_vlm_failure,
    )


QUESTION_RETRIEVAL_SERVICE = QuestionRetrievalService(
    heuristic=HEURISTIC,
    retrieval=FACT_RETRIEVAL,
    clean_text=clean_text,
    is_safe_question=is_safe_search_question,
)


def _start_sticker_thread(target: Callable[[], None]) -> None:
    thread = threading.Thread(
        target=target,
        name="kida-sticker-warmup",
        daemon=True,
    )
    thread.start()


STICKER_SERVICE = StickerGenerationService(
    adapter=STICKER,
    model_source=lambda: ServerConfiguration.from_environment().sticker_model,
    warmup_enabled=lambda: ServerConfiguration.from_environment().sticker_warmup,
    clock=time.monotonic,
    log=_report_sticker_warmup,
    start_thread=_start_sticker_thread,
)


def _sticker_backend_available() -> bool:
    return STICKER_SERVICE.is_available


def start_sticker_warmup() -> None:
    STICKER_SERVICE.start_warmup()


def _handler_token() -> str:
    return KidaVLMHandler.token


def _handler_vlm_timeout() -> float:
    return KidaVLMHandler.fastvlm_timeout


KIDA_APPLICATION = build_application(
    configuration_provider=ServerConfiguration.from_environment,
    fact_retrieval=FACT_RETRIEVAL,
    understanding_service_factory=_object_understanding_service,
    question_retrieval_service=QUESTION_RETRIEVAL_SERVICE,
    sticker_generation_service=STICKER_SERVICE,
    token_provider=_handler_token,
    vlm_timeout_provider=_handler_vlm_timeout,
    sticker_available_provider=lambda: _sticker_backend_available(),
)
KidaVLMHandler = make_handler(KIDA_APPLICATION, diagnostics=DIAGNOSTICS)
KidaVLMHandler.token = ""
KidaVLMHandler.fastvlm_timeout = 20.0


def run_server(
    configuration: ServerConfiguration,
    *,
    handler: type[BaseHTTPRequestHandler] | None = None,
    server_factory: Callable[[tuple[str, int], Any], Any] | None = None,
    start_warmup: Callable[[], None] | None = None,
    output: TextOutput = print,
) -> None:
    selected_handler = handler or KidaVLMHandler
    selected_server_factory = server_factory or ThreadingHTTPServer
    selected_start_warmup = start_warmup or start_sticker_warmup
    selected_handler.token = configuration.token
    selected_handler.fastvlm_timeout = configuration.fastvlm_timeout

    server = selected_server_factory(
        (configuration.host, configuration.port),
        selected_handler,
    )
    output(
        f"Kida VLM server listening on "
        f"http://{configuration.host}:{configuration.port}"
    )
    output(f"FastVLM command configured: {bool(configuration.fastvlm_command)}")
    selected_start_warmup()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        output("\nStopping Kida VLM server.")


def main(arguments: Sequence[str] | None = None) -> None:
    run_server(parse_server_configuration(arguments))


__all__ = [
    "FACT_RETRIEVAL",
    "FASTVLM",
    "HEURISTIC",
    "DIAGNOSTICS",
    "KIDA_APPLICATION",
    "KidaApplication",
    "KidaVLMHandler",
    "LOCAL_FACT_STORE",
    "QUESTION_RETRIEVAL_SERVICE",
    "STICKER",
    "STICKER_SERVICE",
    "TAVILY_FACT_RETRIEVER",
    "ServerConfiguration",
    "ThreadingHTTPServer",
    "_sticker_backend_available",
    "build_application",
    "is_safe_fact_snippet",
    "is_safe_search_question",
    "main",
    "normalize_label",
    "parse_server_configuration",
    "risk_level_for",
    "run_server",
    "sanitize_short_text",
    "sanitized_card",
    "start_sticker_warmup",
    "threading",
]


if __name__ == "__main__":
    main()
