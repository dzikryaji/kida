"""HTTP-shaped application dispatch with injected services and settings."""

from __future__ import annotations

from collections.abc import Callable
from typing import Any, Protocol

from kida_server.api.auth import UNAUTHORIZED_MESSAGE, is_authorized
from kida_server.api.handler import HTTPRequest, HTTPResponse, json_response
from kida_server.api.routes import Route, is_protected, route_for
from kida_server.api.schemas import (
    RetrievalRequest,
    StickerRequest,
    UnderstandRequest,
    error_response,
    health_response,
    retrieval_response,
    sticker_response,
    understanding_response,
)
from kida_server.config import ServerConfiguration
from kida_server.services.object_understanding import ObjectUnderstandingResult
from kida_server.services.question_retrieval import QuestionRetrievalResult
from kida_server.services.sticker_generation import (
    StickerGenerationResult,
    StickerUnavailableError,
)


ConfigurationProvider = Callable[[], ServerConfiguration]


class FactRetrievalStatus(Protocol):
    @property
    def fact_count(self) -> int: ...

    @property
    def remote_is_configured(self) -> bool: ...


class UnderstandingApplicationService(Protocol):
    def understand(self, request: UnderstandRequest) -> ObjectUnderstandingResult: ...


UnderstandingServiceFactory = Callable[[float], UnderstandingApplicationService]


class QuestionRetrievalApplicationService(Protocol):
    def retrieve(self, request: RetrievalRequest) -> QuestionRetrievalResult: ...


class StickerGenerationApplicationService(Protocol):
    @property
    def is_available(self) -> bool: ...

    @property
    def status(self) -> dict[str, Any]: ...

    def ensure_available(self) -> None: ...

    def generate(self, request: StickerRequest) -> StickerGenerationResult: ...


class KidaApplication:
    """Map HTTP-shaped requests to injected application services."""

    def __init__(
        self,
        *,
        configuration_provider: ConfigurationProvider,
        fact_retrieval: FactRetrievalStatus,
        understanding_service_factory: UnderstandingServiceFactory,
        question_retrieval_service: QuestionRetrievalApplicationService,
        sticker_generation_service: StickerGenerationApplicationService,
        token_provider: Callable[[], str],
        vlm_timeout_provider: Callable[[], float],
        sticker_available_provider: Callable[[], bool] | None = None,
    ) -> None:
        self.configuration_provider = configuration_provider
        self.fact_retrieval = fact_retrieval
        self.understanding_service_factory = understanding_service_factory
        self.question_retrieval_service = question_retrieval_service
        self.sticker_generation_service = sticker_generation_service
        self.token_provider = token_provider
        self.vlm_timeout_provider = vlm_timeout_provider
        self.sticker_available_provider = (
            sticker_available_provider
            or (lambda: bool(self.sticker_generation_service.is_available))
        )

    def handle(self, request: HTTPRequest) -> HTTPResponse:
        route = route_for(request.method, request.path)
        if route is Route.HEALTH:
            configuration = self.configuration_provider()
            return json_response(
                health_response(
                    fastvlm_configured=bool(configuration.fastvlm_command),
                    vlm_source=configuration.vlm_source,
                    fact_count=self.fact_retrieval.fact_count,
                    tavily_configured=self.fact_retrieval.remote_is_configured,
                    sticker_backend=self.sticker_available_provider(),
                    sticker_warmup=self.sticker_generation_service.status,
                )
            )
        if route is None:
            return HTTPResponse.error(404)

        if is_protected(route) and not is_authorized(
            configured_token=self.token_provider(),
            authorization_header=request.header("Authorization"),
            token_header=request.header("X-Kida-Token"),
        ):
            return json_response(error_response(UNAUTHORIZED_MESSAGE), status=401)

        if route is Route.STICKER:
            return self.handle_sticker(request)
        if route is Route.RETRIEVE:
            return self.handle_question_retrieval(request)

        try:
            understand_request = UnderstandRequest.from_payload(request.json())
            result = self.understanding_service_factory(
                self.vlm_timeout_provider()
            ).understand(understand_request)
            return json_response(
                understanding_response(
                    card=result.card,
                    retrieved=result.retrieved,
                    suggested_questions=result.suggested_questions,
                    source=result.source,
                )
            )
        except Exception as error:
            return json_response(error_response(error), status=400)

    def handle_question_retrieval(self, http_request: HTTPRequest) -> HTTPResponse:
        try:
            request = RetrievalRequest.from_payload(http_request.json())
            result = self.question_retrieval_service.retrieve(request)
            return json_response(
                retrieval_response(
                    retrieved=result.retrieved,
                    source=result.source,
                    search_question=result.search_question,
                    tavily_configured=result.tavily_configured,
                )
            )
        except Exception as error:
            return json_response(error_response(error), status=400)

    def handle_sticker(self, http_request: HTTPRequest) -> HTTPResponse:
        try:
            self.sticker_generation_service.ensure_available()
        except StickerUnavailableError as error:
            return json_response(error_response(error), status=501)

        try:
            request = StickerRequest.from_payload(http_request.json())
            result = self.sticker_generation_service.generate(request)
            return json_response(
                sticker_response(
                    png=result.png,
                    width=result.width,
                    height=result.height,
                    source=result.source,
                )
            )
        except Exception as error:
            return json_response(error_response(error), status=400)


def build_application(
    *,
    configuration_provider: ConfigurationProvider,
    fact_retrieval: FactRetrievalStatus,
    understanding_service_factory: UnderstandingServiceFactory,
    question_retrieval_service: QuestionRetrievalApplicationService,
    sticker_generation_service: StickerGenerationApplicationService,
    token_provider: Callable[[], str],
    vlm_timeout_provider: Callable[[], float],
    sticker_available_provider: Callable[[], bool] | None = None,
) -> KidaApplication:
    return KidaApplication(
        configuration_provider=configuration_provider,
        fact_retrieval=fact_retrieval,
        understanding_service_factory=understanding_service_factory,
        question_retrieval_service=question_retrieval_service,
        sticker_generation_service=sticker_generation_service,
        token_provider=token_provider,
        vlm_timeout_provider=vlm_timeout_provider,
        sticker_available_provider=sticker_available_provider,
    )
