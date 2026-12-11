import asyncio
from types import SimpleNamespace

import pytest

from bingo.services.chat_speech import ChatSpeechService, split_speech_text
from bingo.utils.speech_text import spoken_text


def test_spoken_text_removes_images_and_urls_but_keeps_link_labels():
    assert (
        spoken_text("先看 ![校门](https://a.test/p.jpg) 再看[预约入口](https://a.test/tickets)。")
        == "先看 再看预约入口。"
    )
    assert split_speech_text("https://img1.baidu.com/it/u=1,2&f=JPEG?w=667&h=500", final=True) == (
        [],
        "",
    )


def test_streamed_links_are_not_spoken_across_chunks_or_length_limit():
    raw = "甲" * 99 + "https://a.test/photo.jpg?key=" + "x" * 220 + "&size=2!\n继续聊。"
    pending = ""
    pieces = []
    for character in raw:
        pending += character
        ready, pending = split_speech_text(pending)
        pieces.extend(ready)
    pieces.extend(split_speech_text(pending, final=True)[0])
    assert "".join(pieces) == "甲" * 99 + "继续聊。"


@pytest.mark.asyncio
async def test_image_only_persisted_message_never_opens_speech_provider():
    service = ChatSpeechService(None)
    assert [
        event async for event in service.message_events("https://a.test/photo.jpg", "voice")
    ] == [{"type": "audio_done"}]


@pytest.mark.asyncio
async def test_image_bubble_skips_speech_and_completes_its_audio_index():
    service = ChatSpeechService(None)
    image = "https://a.test/photo.jpg?size=large"
    received = []

    async def events():
        for text in ["先看看。", image, "再聊聊。"]:
            yield {"type": "segment", "content": text}
        yield {"type": "done"}

    async def synthesize(sentences, output, voice):
        while (item := await sentences.get()) is not None:
            received.append(item)
            await output.put({"type": "audio_segment_done", "segment_index": item["segment_index"]})
        await output.put({"type": "audio_done"})

    service._synthesize = synthesize
    result = [
        event
        async for event in service.events(
            SimpleNamespace(events=events), "u", "r", "v", synchronize_bubbles=True
        )
    ]
    assert received == [
        {"text": "先看看。", "segment_index": 0},
        {"text": "再聊聊。", "segment_index": 2},
    ]
    assert {"type": "audio_segment_done", "segment_index": 1} in result
    assert next(event for event in result if event.get("segment_index") == 1)["content"] == image


def test_speech_splits_inside_a_planning_bubble_and_flushes_tail():
    pieces, tail = split_speech_text("第一天上午：逛博物馆。午饭吃小吃。下午喝茶")
    assert pieces == ["第一天上午：逛博物馆。", "午饭吃小吃。"]
    assert split_speech_text(tail, final=True) == (["下午喝茶"], "")
    assert split_speech_text("甲" * 120) == (["甲" * 100], "甲" * 20)


@pytest.mark.asyncio
async def test_audio_arrives_before_model_finishes_without_changing_bubbles():
    released = asyncio.Event()
    service = ChatSpeechService(None)

    class Subscription:
        async def events(self):
            yield {"type": "start"}
            yield {"type": "text_delta", "content": "第一天上午：逛博物馆。"}
            await released.wait()
            yield {"type": "text_delta", "content": "午饭吃小吃。"}
            yield {"type": "segment", "content": "第一天上午：逛博物馆。午饭吃小吃。"}
            yield {"type": "done"}

    async def synthesize(sentences, output, voice):
        assert voice == "cloned-partner"
        while (sentence := await sentences.get()) is not None:
            await output.put({"type": "audio", "sentence": sentence})
        await output.put({"type": "audio_done"})

    service._synthesize = synthesize
    events = service.events(Subscription(), "user", "run", "cloned-partner")
    assert (await anext(events))["type"] == "start"
    assert (await asyncio.wait_for(anext(events), 1))["sentence"] == "第一天上午：逛博物馆。"
    released.set()
    remaining = [event async for event in events]
    assert (
        next(event for event in remaining if event["type"] == "segment")["content"]
        == "第一天上午：逛博物馆。午饭吃小吃。"
    )
    assert any(event["type"] == "audio_done" for event in remaining)
    assert service.tasks == {}


@pytest.mark.asyncio
async def test_provider_failure_does_not_fail_text_response():
    service = ChatSpeechService(None)

    async def fail(*args):
        raise ValueError("provider unavailable")

    async def events():
        yield {"type": "text_delta", "content": "你好。"}
        yield {"type": "segment", "content": "你好。"}
        yield {"type": "done"}

    service._synthesize = fail
    result = [
        event
        async for event in service.events(SimpleNamespace(events=events), "user", "run", "voice")
    ]
    assert {event["type"] for event in result} == {"segment", "done", "audio_error"}


@pytest.mark.asyncio
async def test_stop_is_account_scoped_and_disconnect_cleans_tasks():
    service = ChatSpeechService(None)
    waiting = asyncio.Event()

    async def events():
        yield {"type": "start"}
        await waiting.wait()

    async def synthesize(*args):
        await asyncio.Event().wait()

    service._synthesize = synthesize
    stream = service.events(SimpleNamespace(events=events), "owner", "run", "voice")
    await anext(stream)
    await service.stop("other", "run")
    assert not service.tasks[("owner", "run")].done()
    await asyncio.wait_for(stream.aclose(), 1)
    assert not service.tasks


@pytest.mark.asyncio
async def test_stopping_audio_keeps_text_running():
    service = ChatSpeechService(None)
    released = asyncio.Event()

    async def events():
        yield {"type": "start"}
        await released.wait()
        yield {"type": "text_delta", "content": "继续回复。"}
        yield {"type": "segment", "content": "继续回复。"}
        yield {"type": "done"}

    async def synthesize(*args):
        await asyncio.Event().wait()

    service._synthesize = synthesize
    stream = service.events(SimpleNamespace(events=events), "owner", "run", "voice")
    await anext(stream)
    await service.stop("owner", "run")
    released.set()
    assert [event["type"] async for event in stream] == ["segment", "done"]
    assert not service.tasks


@pytest.mark.asyncio
async def test_bubble_speech_is_indexed_and_generated_before_later_text_finishes():
    service = ChatSpeechService(None)
    released = asyncio.Event()
    received = []

    async def events():
        yield {"type": "start"}
        yield {"type": "text_delta", "content": "早呀。"}
        yield {"type": "segment", "content": "早呀。"}
        await released.wait()
        yield {"type": "text_delta", "content": "昨晚睡得怎么样？"}
        yield {"type": "segment", "content": "昨晚睡得怎么样？"}
        yield {"type": "done"}

    async def synthesize(sentences, output, voice):
        while (item := await sentences.get()) is not None:
            received.append(item)
            await output.put({"type": "audio", "segment_index": item["segment_index"]})
            await output.put({"type": "audio_segment_done", "segment_index": item["segment_index"]})
        await output.put({"type": "audio_done"})

    service._synthesize = synthesize
    stream = service.events(
        SimpleNamespace(events=events), "owner", "run", "voice", synchronize_bubbles=True
    )
    assert (await anext(stream))["type"] == "start"
    assert await anext(stream) == {"type": "segment", "content": "早呀。", "segment_index": 0}
    assert await asyncio.wait_for(anext(stream), 1) == {"type": "audio", "segment_index": 0}
    assert received == [{"text": "早呀。", "segment_index": 0}]
    released.set()
    remaining = [event async for event in stream]
    assert received == [
        {"text": "早呀。", "segment_index": 0},
        {"text": "昨晚睡得怎么样？", "segment_index": 1},
    ]
    assert {"type": "audio_segment_done", "segment_index": 1} in remaining
    assert not service.tasks


@pytest.mark.asyncio
async def test_synthesizer_tags_all_chunks_and_ends_only_after_whole_bubble(monkeypatch):
    import json

    import bingo.services.chat_speech as speech_module

    class Socket:
        def __init__(self):
            self.responses = asyncio.Queue()
            self.responses.put_nowait({"type": "session.updated"})
            self.texts = []

        async def send(self, raw):
            event = json.loads(raw)
            if event["type"] == "conversation.item.create":
                self.texts.append(event["item"]["content"][0]["text"])
            if event["type"] == "response.create":
                self.responses.put_nowait({"type": "response.audio.delta", "delta": "AAA="})
                self.responses.put_nowait({"type": "response.done", "response": {}})

        async def recv(self):
            return json.dumps(await self.responses.get())

        async def __aenter__(self):
            return self

        async def __aexit__(self, *args):
            return None

    socket = Socket()
    monkeypatch.setattr(speech_module, "connect", lambda *args, **kwargs: socket)
    cloning = SimpleNamespace(
        realtime_url="wss://example.test",
        settings=SimpleNamespace(realtime_call=SimpleNamespace(api_key="test")),
    )
    service = ChatSpeechService(cloning)
    sentences = asyncio.Queue()
    output = asyncio.Queue()
    await sentences.put(
        {"text": "第一句。![照片](https://a.test/p.jpg)第二句！", "segment_index": 7}
    )
    await sentences.put(None)
    await service._synthesize(sentences, output, "voice")
    result = []
    while not output.empty():
        result.append(output.get_nowait())
    assert socket.texts == ["第一句。", "第二句！"]
    assert [event["type"] for event in result] == [
        "audio",
        "audio",
        "audio_segment_done",
        "audio_done",
    ]
    assert all(event["segment_index"] == 7 for event in result[:-1])
