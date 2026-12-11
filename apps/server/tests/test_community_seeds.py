import asyncio
import base64
import json
from dataclasses import replace
from io import BytesIO

import pytest
from fastapi.testclient import TestClient
from PIL import Image
from sqlmodel import select

from bingo.config import Settings
from bingo.db.models import Conversation, Message, Role, RolePreference, User
from bingo.db.models.community import CharacterFavorite, CharacterInstall, CharacterShare
from bingo.db.models.groups import ChatGroup, GroupMember
from bingo.db.models.welcome import WelcomeJob
from bingo.db.repositories import RoleRepository
from bingo.db.session import Database
from bingo.main import create_app
from bingo.roles import role_id
from bingo.roles.community_catalog import (
    BUILTIN_COMMUNITY_CHARACTERS,
    COMMUNITY_AUTHOR_ID,
    COMMUNITY_CHARACTERS,
    community_share_id,
)
from bingo.schemas.avatar import validate_avatar
from bingo.schemas.roles import RolePayload
from bingo.services.roles import response_for_user
from tests.api_support import api_payload
from tests.test_added_companion_welcome import WelcomeModel, drain, register

P = "/api/v1"
CHARACTER = COMMUNITY_CHARACTERS[0].character


def test_avatar_thumbnail_preserves_original_and_authentication(client):
    register(client, "19900117899", "小林", "女")
    route = P + f"/community/characters/{community_share_id('chairman')}/avatar"
    original = client.get(route)
    thumb = client.get(route, params={"size": 320})
    assert original.status_code == thumb.status_code == 200
    assert original.headers["content-type"] == "image/png"
    assert thumb.headers["content-type"] == "image/webp"
    assert thumb.headers["cache-control"].startswith("private")
    assert len(thumb.content) < len(original.content) / 2
    with Image.open(BytesIO(thumb.content)) as image:
        assert max(image.size) <= 320
    assert client.get(route, params={"size": 4096}).status_code == 422
    assert client.get(route).content == original.content
    client.headers.pop("Authorization", None)
    client.cookies.clear()
    assert client.get(route, params={"size": 320}).status_code == 401


@pytest.fixture
def client(tmp_path):
    settings = Settings(
        app={"environment": "test"},
        model={"provider": "echo"},
        database={"url": f"sqlite+aiosqlite:///{tmp_path / 'community-seeds.db'}"},
    )
    with TestClient(create_app(settings)) as connection:
        connection.app.state.services.companion_welcome.model = WelcomeModel()
        connection.app.state.services.companion_welcome.sleep = lambda _: asyncio.sleep(0)
        yield connection


def test_defaults_stay_twelve_and_chairman_is_only_a_community_publication(client):
    register(client, "19900117201", "小林", "女")
    roles = api_payload(client.get(P + "/roles"))
    candidates = api_payload(client.get(P + "/onboarding/companions"))
    assert len(roles) == len(candidates) == 12
    assert all(role["id"] != role_id("chairman") for role in roles + candidates)
    assert client.post(P + f"/roles/{role_id('chairman')}/conversation").status_code == 404
    listing = api_payload(client.get(P + "/community/characters"))
    assert listing["total"] == len(COMMUNITY_CHARACTERS) + len(BUILTIN_COMMUNITY_CHARACTERS)
    share = next(row for row in listing["items"] if row["id"] == community_share_id("chairman"))
    assert share["id"] == community_share_id("chairman")
    assert share["name"] == CHARACTER.name and share["author_name"] == "Bingo 社区"
    assert share["installed_role_id"] is None
    assert share["has_avatar"] and not share["is_mine"]
    image = client.get(P + f"/community/characters/{share['id']}/avatar")
    assert image.status_code == 200
    assert image.headers["content-type"] == "image/png"
    assert image.content.startswith(b"\x89PNG\r\n\x1a\n")
    assert client.delete(P + f"/community/characters/{share['id']}").status_code == 404


@pytest.mark.parametrize("entry", COMMUNITY_CHARACTERS, ids=lambda entry: entry.character.code)
def test_seed_install_uses_the_copy_voice_and_personalized_welcome(client, entry):
    character = entry.character
    user_id = register(client, "19900117202", "小林", "女")
    share_id = community_share_id(character.code)
    route = P + f"/community/characters/{share_id}/install"
    copied = api_payload(client.post(route))
    assert not copied["builtin"]
    assert copied["character_name"] == character.name
    assert copied["relationship"] == character.relationship
    assert copied["speaking_style"] == character.speaking_style
    assert copied["background"] == character.background
    assert copied["personality_tags"] == list(character.personality_tags)
    assert copied["source_publication_id"] == share_id
    assert validate_avatar(copied["avatar_data"]) == copied["avatar_data"]
    assert base64.b64decode(copied["avatar_data"]).startswith(b"\x89PNG\r\n\x1a\n")
    assert copied["voice_source_id"] == role_id(character.code)
    # Validate the current editor fields rather than its legacy personality alias.
    editor_payload = {
        key: copied[key]
        for key in (
            "character_name",
            "relationship",
            "speaking_style",
            "personality_tags",
            "background",
            "avatar_data",
            "voice_source_id",
            "categories",
        )
    }
    RolePayload.model_validate(editor_payload)
    assert api_payload(client.post(route))["id"] == copied["id"]
    drain(client)
    opened = api_payload(client.post(P + f"/roles/{copied['id']}/conversation"))
    messages = api_payload(client.get(P + f"/conversations/{opened['id']}/messages"))
    assert len(messages) == 2
    assert messages[0]["content"].startswith(f"小林，我是{character.name}。")
    assert len(api_payload(client.get(P + "/roles"))) == 13
    assert len(api_payload(client.get(P + "/onboarding/companions"))) == 12
    saved = client.put(P + f"/roles/{copied['id']}", json=editor_payload)
    assert saved.status_code == 200, saved.text
    edited = client.put(
        P + f"/roles/{copied['id']}",
        json={
            "character_name": character.name,
            "background": "虚构的董事长，喜欢聊产品和生活。",
            "speaking_style": "简洁自然，平等交流。",
            "voice_source_id": copied["id"],
        },
    )
    assert edited.status_code == 200, edited.text

    async def verify():
        async with client.app.state.database.session_factory() as session:
            source = await session.get(Role, role_id(character.code))
            role = await session.get(Role, copied["id"])
            assert role.owner_id == user_id
            assert role.voice == source.voice
            assert role.voice_source_id == source.id
            jobs = (await session.exec(select(WelcomeJob))).all()
            assert len(jobs) == 1

    client.portal.call(verify)


def test_initialization_repairs_old_seed_portraits_without_replacing_user_edits(client):
    register(client, "19900117209", "小林", "女")
    copied = api_payload(
        client.post(P + f"/community/characters/{community_share_id('chairman')}/install")
    )
    correct = copied["avatar_data"]
    malformed = "data:image/png;base64," + correct

    async def check():
        database = client.app.state.database
        async with database.session_factory() as session:
            source = await session.get(Role, role_id("chairman"))
            installed = await session.get(Role, copied["id"])
            source.avatar_data = installed.avatar_data = malformed
            session.add(source)
            session.add(installed)
            await session.commit()
        await database.initialize()
        async with database.session_factory() as session:
            installed = await session.get(Role, copied["id"])
            assert installed.avatar_data == correct
            installed.avatar_data = "user-edited-portrait"
            session.add(installed)
            await session.commit()
        await database.initialize()
        async with database.session_factory() as session:
            assert (await session.get(Role, copied["id"])).avatar_data == "user-edited-portrait"

    client.portal.call(check)


def test_reinitialization_preserves_moderation_dates_and_favorites(client):
    register(client, "19900117203", "小林", "女")
    share_id = community_share_id("chairman")
    route = P + f"/community/characters/{share_id}"
    original = api_payload(client.get(route))
    client.put(route + "/favorite", json={"favorite": True})

    async def verify():
        database = client.app.state.database
        async with database.session_factory() as session:
            publication = await session.get(CharacterShare, share_id)
            publication.status = "withdrawn"
            await session.commit()
        await database.initialize()
        await database.initialize()
        async with database.session_factory() as session:
            shares = (await session.exec(select(CharacterShare))).all()
            assert len(shares) == len(COMMUNITY_CHARACTERS) + len(BUILTIN_COMMUNITY_CHARACTERS)
            publication = await session.get(CharacterShare, share_id)
            assert publication.status == "withdrawn"
            assert publication.created_at.isoformat() == original["created_at"]
            assert publication.author_id == COMMUNITY_AUTHOR_ID
            assert len((await session.exec(select(User))).all()) == 1
            assert len((await session.exec(select(CharacterInstall))).all()) == 0
            assert len((await session.exec(select(CharacterFavorite))).all()) == 1

    client.portal.call(verify)
    favorites = api_payload(client.get(P + "/community/characters", params={"scope": "favorites"}))
    assert favorites["total"] == 0  # Withdrawing hides it without deleting the favorite row.


@pytest.mark.asyncio
async def test_migrating_previous_default_keeps_chat_group_voice_and_private_style(tmp_path):
    database = Database(f"sqlite+aiosqlite:///{tmp_path / 'legacy-chairman.db'}")
    await database.initialize()
    async with database.session_factory() as session:
        source = await session.get(Role, role_id("chairman"))
        source.source_publication_id = None
        source.name = "董事长"
        source.display_name = None
        source.role_type = None
        publication = await session.get(CharacterShare, community_share_id("chairman"))
        await session.delete(publication)
        user = User(phone="19900117204", password_hash="unchanged", role_id=source.id)
        stranger = User(phone="19900117205", password_hash="unchanged")
        session.add(user)
        session.add(stranger)
        await session.flush()
        conversation = Conversation(user_id=user.id, role_id=source.id)
        group = ChatGroup(owner_id=user.id, name="旧群聊")
        session.add(conversation)
        session.add(group)
        await session.flush()
        message = Message(
            conversation_id=conversation.id, role="assistant", content="以前聊过的话。"
        )
        session.add(message)
        session.add(
            GroupMember(
                group_id=group.id,
                role_id=source.id,
                name="老雷",
                role_name="董事长",
                avatar_asset="chairman.png",
            )
        )
        session.add(
            RolePreference(
                user_id=user.id,
                role_id=source.id,
                personality="幽默风趣",
                speaking_style="像老朋友一样简洁交流。",
            )
        )
        await session.commit()
        user_id, stranger_id, conversation_id = user.id, stranger.id, conversation.id
        group_id, message_id, voice = group.id, message.id, source.voice
    try:
        await database.initialize()
        await database.initialize()
        async with database.session_factory() as session:
            user = await session.get(User, user_id)
            stranger = await session.get(User, stranger_id)
            source = await session.get(Role, role_id("chairman"))
            repository = RoleRepository(session)
            assert await repository.can_access(user, source)
            assert not await repository.can_access(stranger, source)
            assert len(await repository.list_enabled(user_id)) == 13
            assert len(await repository.list_enabled(stranger_id)) == 12
            assert len(await repository.list_enabled()) == 12
            assert source.voice == voice and user.role_id == source.id
            assert (await session.get(Conversation, conversation_id)).role_id == source.id
            assert (await session.get(Message, message_id)).content == "以前聊过的话。"
            assert await session.get(GroupMember, (group_id, source.id))
            info = await response_for_user(session, user, source)
            assert not info["builtin"] and not info["identity_editable"]
            assert info["speaking_style"] == "像老朋友一样简洁交流。"
            installs = (await session.exec(select(CharacterInstall))).all()
            assert len(installs) == 1 and installs[0].role_id == source.id
            assert (
                json.loads(
                    (
                        await session.get(CharacterShare, community_share_id("chairman"))
                    ).snapshot_json
                )["name"]
                == CHARACTER.name
            )
            assert (await session.exec(select(WelcomeJob))).all() == []
    finally:
        await database.dispose()


@pytest.mark.asyncio
async def test_multiple_community_characters_can_share_the_same_relationship(tmp_path, monkeypatch):
    from bingo.db.seeds import community

    first = COMMUNITY_CHARACTERS[0]
    another = replace(
        first, character=replace(first.character, code="another-chairman", name="另一位董事长")
    )
    monkeypatch.setattr(community, "COMMUNITY_CHARACTERS", (first, another))
    database = Database(f"sqlite+aiosqlite:///{tmp_path / 'same-relationship.db'}")
    try:
        await database.initialize()
        await database.initialize()
        async with database.session_factory() as session:
            one = await session.get(Role, role_id(first.character.code))
            two = await session.get(Role, role_id(another.character.code))
            assert one.id != two.id and one.name != two.name
            assert one.relationship == two.relationship == first.character.relationship
            assert len((await session.exec(select(CharacterShare))).all()) == 2 + len(
                BUILTIN_COMMUNITY_CHARACTERS
            )
            assert len(await RoleRepository(session).list_enabled()) == 12
    finally:
        await database.dispose()


def test_unselected_builtin_companions_appear_in_community_and_can_be_added_without_duplicates(
    client,
):
    auth = api_payload(
        client.post(
            P + "/auth/register",
            json={
                "phone": "19900117288",
                "password": "TestPassword2026",
                "companion_selection": True,
            },
        )
    )
    client.headers["Authorization"] = f"Bearer {auth['access_token']}"
    assert (
        client.put(
            P + "/me/user-profile",
            json={"username": "小新", "birthday": "2000-01-01", "gender": "女"},
        ).status_code
        == 200
    )
    selected_ids = [role_id("girlfriend"), role_id("boyfriend")]
    assert (
        client.post(P + "/onboarding/companions", json={"role_ids": selected_ids}).status_code
        == 200
    )
    drain(client)

    listing = api_payload(client.get(P + "/community/characters", params={"limit": 40}))
    by_id = {row["id"]: row for row in listing["items"]}
    # Selected built-ins show as already added, unselected built-ins show as available to add.
    gf_share = by_id[community_share_id("girlfriend")]
    bestie_share = by_id[community_share_id("bestie")]
    assert gf_share["author_name"] == "Bingo 官方"
    assert gf_share["installed_role_id"] == role_id("girlfriend")
    assert bestie_share["installed_role_id"] is None

    recommended = api_payload(
        client.get(P + "/community/characters", params={"scope": "recommended", "limit": 40})
    )
    rec_ids = {row["id"] for row in recommended["items"]}
    assert community_share_id("girlfriend") not in rec_ids
    assert community_share_id("bestie") in rec_ids

    # Re-installing an already-selected built-in returns the same built-in role without duplicating.
    reinstalled = api_payload(
        client.post(P + f"/community/characters/{community_share_id('girlfriend')}/install")
    )
    assert reinstalled["id"] == role_id("girlfriend")
    assert len(api_payload(client.get(P + "/roles"))) == 2

    # Installing an unselected built-in grants the real official role,
    # rather than a duplicate clone.
    added = api_payload(
        client.post(P + f"/community/characters/{community_share_id('bestie')}/install")
    )
    assert added["id"] == role_id("bestie")
    assert added["builtin"] is True
    assert len(api_payload(client.get(P + "/roles"))) == 3
    updated_share = api_payload(
        client.get(P + f"/community/characters/{community_share_id('bestie')}")
    )
    assert updated_share["installed_role_id"] == role_id("bestie")
    recommended_after = api_payload(
        client.get(P + "/community/characters", params={"scope": "recommended", "limit": 40})
    )
    assert community_share_id("bestie") not in {row["id"] for row in recommended_after["items"]}
