"""Remove non-spoken links while leaving stored/displayed replies untouched."""

import re

URL = re.compile(r"""(?:https?://|www\.)[^\s<>“”‘’，。！？；、\]\)"']*""", re.I)
IMAGE = re.compile(r"!\[[^\]\n]*\]\((?:https?://|www\.)[^\s<>]*?\)", re.I)
LINK = re.compile(r"(?<!!)\[([^\]\n]+)\]\((?:https?://|www\.)[^\s<>]*?\)", re.I)
LINK_PREFIXES = (
    "h",
    "ht",
    "htt",
    "http",
    "https",
    "http:",
    "https:",
    "http:/",
    "https:/",
    "w",
    "ww",
    "www",
    "www.",
)


def spoken_text(text: str) -> str:
    text = IMAGE.sub(" ", text)
    text = LINK.sub(r"\1", text)
    text = URL.sub(" ", text)
    return re.sub(r"[ \t]+", " ", text).strip()


def protected_speech_ranges(text: str, *, final: bool) -> list[tuple[int, int]]:
    ranges = [
        (match.start(), match.end())
        for regex in (URL, IMAGE, LINK)
        for match in regex.finditer(text)
    ]
    if not final:
        # Don't send the start of a URL when its scheme spans model deltas or the
        # 100-character speech limit. The next delta will complete the token.
        lower = text.lower()
        ranges.extend(
            (len(text) - len(prefix), len(text))
            for prefix in LINK_PREFIXES
            if lower.endswith(prefix)
        )
        image_start = text.rfind("![")
        if image_start > text.rfind(")"):
            ranges.append((image_start, len(text)))
    return sorted(ranges)
