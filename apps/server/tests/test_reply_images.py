import json

import pytest

from bingo.utils.reply_images import ReplyImageReferences
from bingo.utils.segments import split_complete_segments
from bingo.utils.speech_text import spoken_text


def register(resolver, urls):
    return json.loads(
        resolver.register(
            json.dumps({"images": [{"id": "img_1", "image_url": url} for url in urls]})
        )
    )


@pytest.mark.parametrize("chunk_size", [1, 2, 7, 19, 1000])
def test_streamed_image_selection_preserves_order_and_never_speaks_links(chunk_size):
    resolver = ReplyImageReferences()
    data = register(resolver, ["https://images.test/palace.jpg", "https://images.test/tower.jpg"])
    assert [r["id"] for r in data["images"]] == ["img_1", "img_2"]
    source = "这张是太和殿。\n[[image:img_1]]\n接着看看角楼。\n[[image:img_2]]"
    reply = "".join(
        resolver.feed(source[i : i + chunk_size]) for i in range(0, len(source), chunk_size)
    )
    reply += resolver.feed("", final=True)
    segments, pending = split_complete_segments(reply, final=True)
    assert pending == ""
    assert segments == [
        "这张是太和殿。",
        "https://images.test/palace.jpg",
        "接着看看角楼。",
        "https://images.test/tower.jpg",
    ]
    assert spoken_text(reply).split() == ["这张是太和殿。", "接着看看角楼。"]
    assert "[[image:" not in reply
    assert resolver.delivered_count == 2


def test_ids_are_scoped_to_the_reply_across_multiple_searches():
    resolver = ReplyImageReferences()
    first = register(resolver, ["https://images.test/a.jpg"])
    second = register(resolver, ["https://images.test/b.jpg", "https://images.test/a.jpg"])
    assert first["images"][0]["id"] == "img_1"
    assert [r["id"] for r in second["images"]] == ["img_2", "img_1"]
    assert "b.jpg" in resolver.feed("[[image:img_2]]")
    assert "a.jpg" in resolver.feed("[[image:img_1]]")
    assert resolver.feed("[[image:img_1]]") == ""
    assert ReplyImageReferences().feed("[[image:img_1]]") == ""


def test_unknown_invalid_and_incomplete_references_do_not_create_images():
    resolver = ReplyImageReferences()
    data = register(
        resolver,
        [
            "file:///private.png",
            "javascript:alert(1)",
            "https://user:pass@example.com/image.jpg",
            "https://images.test/a.jpg",
        ],
    )
    assert len(data["images"]) == 1
    assert resolver.feed("你好[[image:img_99]]世界") == "你好世界"
    assert resolver.feed("[[image:img_1", final=True) == ""
    assert resolver.feed("[[im", final=True) == ""
    assert resolver.delivered_count == 0
    assert resolver.feed("普通网址 https://example.com") == "普通网址 https://example.com"
    assert resolver.register("工具执行失败") == "工具执行失败"
