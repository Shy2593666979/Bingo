import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from bingo.agent.model_client import create_group_model_client, create_model_client
from bingo.agent.runtime import AgentRuntime
from bingo.api import (
    asr,
    auth,
    call_invitations,
    chat,
    community,
    conversations,
    device_actions,
    engagement,
    group_calls,
    group_chat,
    location,
    maps,
    memories,
    moments,
    party_games,
    party_voice,
    push,
    realtime_calls,
    roles,
    stickers,
    voices,
)
from bingo.api.exceptions import register_exception_handlers
from bingo.api.middleware import RequestLoggingMiddleware
from bingo.api.response import EnvelopeRoute
from bingo.background import EngagementService
from bingo.config import Settings, get_settings
from bingo.db.session import Database
from bingo.push import PushService, create_push_provider
from bingo.services.chat_runs import ChatRunService
from bingo.services.chat_speech import ChatSpeechService
from bingo.services.companion_welcome import CompanionWelcomeService
from bingo.services.context import ServiceContext
from bingo.services.group_chat import GroupChatService
from bingo.services.location import LocationService
from bingo.services.logging import configure_logging, log_event
from bingo.services.maps import MapsService
from bingo.services.voice_cloning import VoiceCloningService
from bingo.tools import create_tool_registry

logger = logging.getLogger(__name__)


def create_app(settings: Settings | None = None) -> FastAPI:
    resolved_settings = settings or get_settings()
    if resolved_settings.app.environment != "test":
        configure_logging(resolved_settings.logging)
    database = Database(resolved_settings.database.url)
    model_client = create_model_client(resolved_settings)
    push_service = PushService(
        database.session_factory,
        create_push_provider(resolved_settings),
        poll_seconds=resolved_settings.push.worker_poll_seconds,
    )
    location_service = LocationService(resolved_settings.redis.url)
    engagement_service = (
        None
        if resolved_settings.app.environment == "test"
        else EngagementService(
            database.session_factory,
            model_client,
            redis_url=resolved_settings.redis.url,
            follow_up_delays=resolved_settings.engagement.follow_up_delays_seconds,
            recommendation_delay=resolved_settings.engagement.recommendation_delay_seconds,
            poll_seconds=resolved_settings.engagement.worker_poll_seconds,
            push_service=push_service,
            timezone=resolved_settings.app.timezone,
            location=location_service,
        )
    )
    tool_registry = create_tool_registry()
    runtime = AgentRuntime(
        model_client,
        tool_registry,
        assistant_name=resolved_settings.agent.assistant_name,
        persona=resolved_settings.agent.assistant_persona,
        timezone=resolved_settings.app.timezone,
        engagement=engagement_service,
        location=location_service,
    )
    chat_runs = ChatRunService(database.session_factory, runtime)
    voice_cloning = VoiceCloningService(database, resolved_settings)
    chat_speech = ChatSpeechService(voice_cloning)
    from bingo.agent.decision_model_client import DecisionModelClient

    decision = (
        DecisionModelClient(resolved_settings.decision_model)
        if resolved_settings.decision_model.enabled
        else None
    )
    groups = GroupChatService(
        database,
        create_group_model_client(resolved_settings),
        resolved_settings.social_agent_runtime,
        decision_model=decision,
    )
    welcomes = CompanionWelcomeService(database, model_client, groups)
    from bingo.services.party_games import PartyGameService

    games = PartyGameService(database, groups.model, decision)

    @asynccontextmanager
    async def lifespan(application: FastAPI) -> AsyncIterator[None]:
        await database.initialize()
        await tool_registry.start()
        application.state.database = database
        application.state.runtime = runtime
        application.state.party_games = games
        await games.start()
        application.state.chat_runs = chat_runs
        application.state.tools = tool_registry
        application.state.engagement = engagement_service
        application.state.settings = resolved_settings
        application.state.push = push_service
        application.state.voice_cloning = voice_cloning
        application.state.location = location_service
        application.state.services = ServiceContext(
            resolved_settings,
            database,
            runtime,
            chat_runs,
            voice_cloning,
            engagement_service,
            location=location_service,
            maps=MapsService(resolved_settings.maps),
            chat_speech=chat_speech,
            group_chat=groups,
            companion_welcome=welcomes,
            party_games=games,
        )
        await groups.start(proactive=resolved_settings.app.environment != "test")
        if resolved_settings.app.environment != "test":
            await welcomes.start()
        await voice_cloning.start()
        await push_service.start()
        if engagement_service is not None:
            await engagement_service.start()
        log_event(logger, logging.INFO, "application.started")
        yield
        await welcomes.close()
        await games.close()
        await groups.close()
        await chat_runs.close()
        await chat_speech.close()
        await voice_cloning.close()
        await application.state.services.maps.close()
        await location_service.close()
        if engagement_service is not None:
            await engagement_service.close()
        await push_service.close()
        await tool_registry.aclose()
        if close_model := getattr(model_client, "aclose", None):
            await close_model()
        await database.dispose()
        log_event(logger, logging.INFO, "application.stopped")

    application = FastAPI(
        title=resolved_settings.app.name,
        version="1.0",
        lifespan=lifespan,
    )
    application.add_middleware(RequestLoggingMiddleware)
    application.router.route_class = EnvelopeRoute
    register_exception_handlers(application)
    application.add_middleware(
        CORSMiddleware,
        allow_origins=resolved_settings.server.cors_origins,
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @application.get(f"{resolved_settings.server.api_prefix}/health", tags=["system"])
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    application.include_router(auth.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(chat.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(moments.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(conversations.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(memories.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(device_actions.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(call_invitations.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(engagement.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(push.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(asr.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(realtime_calls.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(roles.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(voices.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(community.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(group_chat.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(party_games.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(party_voice.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(group_calls.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(stickers.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(location.router, prefix=resolved_settings.server.api_prefix)
    application.include_router(maps.router, prefix=resolved_settings.server.api_prefix)
    return application
