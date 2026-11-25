import io
import wave
from typing import Any

import pytest

from bingo.services.asr import RealtimeAsrProxy, _combine_transcript
from bingo.services.file_asr import _is_silent_pcm_wav


class _FailingConnection:
    async def __aenter__(self) -> None:
        raise OSError("test connection failure")

    async def __aexit__(self, *args: object) -> None:
        return None


class _Client:
    def __init__(self) -> None:
        self.events: list[dict[str, Any]] = []

    async def send_json(self, event: dict[str, Any]) -> None:
        self.events.append(event)


@pytest.mark.asyncio
async def test_realtime_asr_bypasses_environment_proxy(monkeypatch: pytest.MonkeyPatch) -> None:
    options: dict[str, Any] = {}

    def fake_connect(url: str, **kwargs: Any) -> _FailingConnection:
        options.update(kwargs)
        return _FailingConnection()

    monkeypatch.setattr("bingo.services.asr.connect", fake_connect)
    client = _Client()
    proxy = RealtimeAsrProxy(
        api_key="test-key",
        url="wss://example.com/asr",
        model="test-model",
        audio_format="pcm",
        sample_rate=16000,
        timeout_seconds=10,
    )

    await proxy.run(client)  # type: ignore[arg-type]

    assert options["proxy"] is None
    assert client.events[0]["type"] == "error"


def test_combine_transcript_keeps_trailing_partial_after_committed_sentences() -> None:
    combined = _combine_transcript(["我觉得一号是狼人。"], "建议直接投他")
    assert combined == "我觉得一号是狼人。建议直接投他"
    assert _combine_transcript(["我觉得一号是狼人。"], "是狼人。") == "我觉得一号是狼人。"
    assert _combine_transcript([], "我选真心话") == "我选真心话"


def test_file_asr_detects_pure_silence_wav_without_rejecting_speech() -> None:
    silent_buf = io.BytesIO()
    with wave.open(silent_buf, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(16000)
        wav.writeframes(b"\x00\x00" * 1600)
    assert _is_silent_pcm_wav(silent_buf.getvalue()) is True

    loud_buf = io.BytesIO()
    with wave.open(loud_buf, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(16000)
        wav.writeframes(b"\x00\x20" * 1600)
    assert _is_silent_pcm_wav(loud_buf.getvalue()) is False
