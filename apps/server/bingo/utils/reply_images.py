"""Resolve model-selected search images before display, storage and speech."""

import json
from urllib.parse import urlparse


class ReplyImageReferences:
    def __init__(self) -> None:
        self._urls: dict[str, str] = {}
        self._ids_by_url: dict[str, str] = {}
        self._pending = ""
        self._delivered: set[str] = set()

    @property
    def delivered_count(self) -> int:
        return len(self._delivered)

    def register(self, content: str) -> str:
        """Scope IDs to one reply, including replies that use several searches."""
        try:
            data = json.loads(content)
        except (ValueError, TypeError):
            return content
        if not isinstance(data, dict) or not isinstance(data.get("images"), list):
            return content
        images = []
        for row in data["images"]:
            if not isinstance(row, dict):
                continue
            url = row.get("image_url")
            if not isinstance(url, str) or any(c.isspace() or c in "<>()" for c in url):
                continue
            try:
                parsed = urlparse(url)
                if (
                    parsed.scheme not in {"http", "https"}
                    or not parsed.hostname
                    or parsed.username is not None
                ):
                    continue
            except ValueError:
                continue
            identifier = self._ids_by_url.setdefault(url, f"img_{len(self._urls) + 1}")
            self._urls[identifier] = url
            images.append({**row, "id": identifier})
        data["images"] = images
        if images:
            data["image_delivery"] = (
                "向用户展示图片时，必须在对应文字之后单独输出 [[image:图片ID]]，"
                "例如 [[image:" + images[0]["id"] + "]]。"
                "只选择与请求相关的图片，不要只说找到了图片而没有输出图片标记。"
                "不要抄写图片网址，标记由服务端转换成图片。"
            )
        return json.dumps(data, ensure_ascii=False)

    def feed(self, text: str, *, final: bool = False) -> str:
        buffer = self._pending + text
        self._pending = ""
        output = []
        prefix = "[[image:"
        while buffer:
            start = buffer.lower().find(prefix)
            if start < 0:
                held = 0
                for size in range(1, min(len(prefix), len(buffer) + 1)):
                    if buffer[-size:].lower() == prefix[:size]:
                        held = size
                if final and held < 2:
                    held = 0
                output.append(buffer[:-held] if held else buffer)
                self._pending = buffer[-held:] if held and not final else ""
                break
            output.append(buffer[:start])
            end = buffer.find("]]", start + len(prefix))
            if end < 0:
                if not final:
                    self._pending = buffer[start:]
                break
            identifier = buffer[start + len(prefix) : end].strip()
            url = self._urls.get(identifier)
            if url and url not in self._delivered:
                # Existing clients recognize search thumbnails and image URLs.
                # A bare URL also survives older clients' sentence splitting.
                output.append(f"\n{url}\n")
                self._delivered.add(url)
            buffer = buffer[end + 2 :]
        return "".join(output)
