import base64
import logging
import struct
import time

import httpx

from bingo.db.models import User
from bingo.services.context import ServiceContext
from bingo.services.exceptions import ServiceError
from bingo.services.logging import log_event

logger = logging.getLogger(__name__)
MAX_AUDIO_BYTES = 10 * 1024 * 1024
MIN_WAV_BYTES = 44
_SILENCE_PEAK_THRESHOLD = 60


def _is_silent_pcm_wav(audio: bytes) -> bool:
    """Detect pure/near-zero 16-bit PCM WAV buffers so ASR does not hallucinate filler text."""
    if len(audio) < 44 + 320 or audio[:4] != b"RIFF" or audio[8:12] != b"WAVE":
        return False
    audio_format, _, _, _, _, bits_per_sample = struct.unpack_from("<HHIIHH", audio, 20)
    if audio_format != 1 or bits_per_sample != 16:
        return False
    data_offset = audio.find(b"data", 36)
    if data_offset < 0 or data_offset + 8 >= len(audio):
        return False
    pcm = memoryview(audio)[data_offset + 8 :]
    usable = len(pcm) - (len(pcm) % 2)
    if usable < 320:
        return False
    # Sample every 4th int16 frame for fast O(N/4) peak check.
    peak = 0
    for offset in range(0, usable, 8):
        sample = abs(struct.unpack_from("<h", pcm, offset)[0])
        if sample > peak:
            peak = sample
            if peak >= _SILENCE_PEAK_THRESHOLD:
                return False
    return True


async def transcribe_audio(
    context: ServiceContext, user: User, audio: bytes, content_type: str
) -> dict[str, str]:
    started_at = time.perf_counter()
    settings = context.settings
    if not settings.asr.api_key:
        raise ServiceError(status_code=503, detail="后台未配置 DashScope 语音识别 API Key")
    if len(audio) < MIN_WAV_BYTES:
        raise ServiceError(status_code=422, detail="录音内容为空")
    if len(audio) > MAX_AUDIO_BYTES:
        raise ServiceError(status_code=413, detail="录音过长，请缩短后重试")
    if content_type.split(";", 1)[0] != "audio/wav":
        raise ServiceError(status_code=415, detail="仅支持 WAV 录音")
    if _is_silent_pcm_wav(audio):
        raise ServiceError(status_code=422, detail="没有检测到有效语音，请检查麦克风后重试")
    data_url = "data:audio/wav;base64," + base64.b64encode(audio).decode("ascii")
    payload = {
        "model": settings.asr.file.model,
        "input": {"messages": [{"role": "user", "content": [{"audio": data_url}]}]},
        "parameters": {"asr_options": {"language": settings.asr.file.language, "enable_itn": True}},
    }
    try:
        async with httpx.AsyncClient(timeout=settings.asr.file.timeout_seconds) as client:
            response = await client.post(
                settings.asr.file.base_url,
                headers={
                    "Authorization": f"Bearer {settings.asr.api_key}",
                    "X-DashScope-SSE": "disable",
                },
                json=payload,
            )
        response.raise_for_status()
        result = response.json()
        text = str(result["output"]["choices"][0]["message"]["content"][0]["text"]).strip()
    except httpx.HTTPStatusError as error:
        _log_file_asr_failure(user.id, started_at, len(audio), error)
        detail = _upstream_error(error.response)
        raise ServiceError(status_code=502, detail=f"语音识别失败：{detail}") from error
    except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError) as error:
        _log_file_asr_failure(user.id, started_at, len(audio), error)
        raise ServiceError(status_code=502, detail="语音识别服务暂时不可用") from error
    if not text:
        _log_file_asr_failure(user.id, started_at, len(audio), ValueError())
        raise ServiceError(status_code=422, detail="没有识别到清晰的语音")
    log_event(
        logger,
        logging.INFO,
        "asr.completed",
        user_id=user.id,
        audio_bytes=len(audio),
        duration_ms=round((time.perf_counter() - started_at) * 1000),
        outcome="file",
    )
    return {"text": text}


def _upstream_error(response: httpx.Response) -> str:
    try:
        payload = response.json()
        return str(
            payload.get("error", {}).get("message") or payload.get("message") or "上游服务错误"
        )
    except ValueError:
        return "上游服务错误"


def _log_file_asr_failure(
    user_id: str, started_at: float, audio_bytes: int, error: Exception
) -> None:
    log_event(
        logger,
        logging.ERROR,
        "asr.failed",
        user_id=user_id,
        audio_bytes=audio_bytes,
        duration_ms=round((time.perf_counter() - started_at) * 1000),
        error_type=type(error).__name__,
    )
