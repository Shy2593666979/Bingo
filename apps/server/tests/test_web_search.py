import json
from html import escape
from typing import Any

import httpx
import pytest

from bingo.tools import web_search
from bingo.tools.base import ToolResult


def test_search_schema_has_only_one_query_field_with_one_to_three_items():
    schema = web_search.WebSearchTool.parameters
    assert schema["required"] == ["query"]
    assert "queries" not in schema["properties"]
    assert schema["properties"]["query"]["type"] == "array"
    assert schema["properties"]["query"]["minItems"] == 1
    assert schema["properties"]["query"]["maxItems"] == 3


@pytest.mark.asyncio
@pytest.mark.parametrize("fail_last", [False, True])
async def test_query_list_searches_concurrently_merges_limits_and_keeps_provenance(
    monkeypatch, fail_last
):
    import asyncio

    tool = web_search.WebSearchTool()
    monkeypatch.setattr(tool, "_get_client", lambda: object())
    queries = ["平原湖校区 校门", "平原湖校区 图书馆", "平原湖校区 宿舍"]
    started = set()
    ready = asyncio.Event()

    async def search(client, query, search_query, max_results, max_images):
        started.add(query)
        if len(started) == 3:
            ready.set()
        await asyncio.wait_for(ready.wait(), timeout=1)
        if fail_last and query == queries[-1]:
            raise httpx.ReadTimeout("unavailable")
        index = queries.index(query)
        return ToolResult(
            content=json.dumps(
                {
                    "query": query,
                    "results": [
                        {"url": f"https://example.com/{index}", "title": query},
                        {"url": "https://example.com/shared", "title": "共同网页"},
                    ],
                    "images": [
                        {"id": "img_1", "image_url": f"https://images.test/{index}.jpg"},
                        {
                            "id": "img_2",
                            "image_url": f"https://images.test/shared.jpg?size={index}",
                            "original_url": "https://images.test/shared-original.jpg",
                        },
                    ],
                }
            )
        )

    monkeypatch.setattr(tool, "_search_with_images", search)
    data = json.loads(
        (
            await tool.run(None, query=queries, include_images=True, max_results=4, max_images=4)
        ).content
    )
    assert started == set(queries)
    assert data["query"] == queries
    successful = queries[:-1] if fail_last else queries
    assert [row["url"] for row in data["results"][: len(successful)]] == [
        f"https://example.com/{i}" for i in range(len(successful))
    ]
    assert len(data["results"]) == len(successful) + 1
    assert data["results"][-1]["matched_queries"] == successful
    assert len(data["images"]) == len(successful) + 1
    assert data["images"][-1]["matched_queries"] == successful
    assert len({image["id"] for image in data["images"]}) == len(data["images"])
    if fail_last:
        assert data["errors"] == {queries[-1]: {"search": "unavailable"}}
    else:
        assert "errors" not in data
    limited = json.loads(
        (
            await tool.run(None, query=queries, include_images=True, max_results=2, max_images=1)
        ).content
    )
    assert len(limited["results"]) == 2
    assert len(limited["images"]) == 1


@pytest.mark.asyncio
@pytest.mark.parametrize(
    "arguments",
    [
        {},
        {"queries": ["故宫"]},
        {"query": []},
        {"query": "故宫"},
        {"query": ["故宫"] * 4},
        {"query": ["故宫", " "]},
        {"query": [None]},
        {"queries": ["故宫"], "query": ["故宫"]},
        {"query": ["故宫"], "include_images": "false"},
    ],
)
async def test_query_list_rejects_invalid_arguments_before_requests(monkeypatch, arguments):
    tool = web_search.WebSearchTool()
    monkeypatch.setattr(tool, "_get_client", lambda: pytest.fail("must validate before searching"))
    with pytest.raises(ValueError):
        await tool.run(None, **arguments)


@pytest.mark.asyncio
async def test_query_list_deduplicates_queries_and_keeps_plain_text_contract(monkeypatch):
    requests = []

    class Client(_Client):
        async def get(self, url, **options):
            requests.append(options["params"]["q"])
            if requests[-1] == "失败":
                raise httpx.ReadTimeout("unavailable")
            return _Response()

    monkeypatch.setattr(web_search.httpx, "AsyncClient", Client)
    tool = web_search.WebSearchTool()
    data = json.loads((await tool.run(None, query=[" 故宫 ", "故宫", "失败"])).content)
    assert requests == ["故宫", "失败"]
    assert data["query"] == ["故宫", "失败"]
    assert data["results"]
    assert data["results"][0]["matched_queries"] == ["故宫"]
    assert "images" not in data
    assert "失败" in data["errors"]
    all_failed = json.loads((await tool.run(None, query=["失败"])).content)
    assert all_failed["results"] == []
    assert all_failed["errors"]
    await tool.aclose()


def _image_markup(**overrides):
    metadata = {
        "murl": "https://images.example.com/palace.jpg",
        "turl": "https://images.example.com/thumb.jpg",
        "purl": "https://example.com/palace",
        "t": "故宫 & 花园",
        **overrides,
    }
    return f'<a class="iusc other" m="{escape(json.dumps(metadata), quote=True)}"></a>'


@pytest.mark.parametrize(
    ("query", "expected"),
    [
        ("河南师范大学 校园 照片", "河南师范大学"),
        ("河南师范大学的校园实景图片", "河南师范大学"),
        ("故宫 高清 照片", "故宫"),
        ("图片", "图片"),
        ("校园图片", "校园"),
        ("河南师范大学 新乡校区", "河南师范大学 新乡校区"),
        ("中国地图", "中国地图"),
    ],
)
def test_image_query_keeps_subject_and_drops_generic_suffix(query, expected):
    assert web_search._normalize_image_query(query) == expected


def test_image_parser_reads_metadata_deduplicates_and_rejects_invalid_links():
    parser = web_search._BingImageParser()
    parser.feed(
        _image_markup()
        + _image_markup()
        + _image_markup(murl="javascript:alert(1)")
        + _image_markup(murl="https://images.example.com/2.jpg", purl="file:///private")
        + '<a class="iusc" m="invalid"></a><a class="iusc" m="[]"></a>'
        + '<img src="https://example.com/ad.jpg">'
    )
    assert parser.results == [
        {
            "id": "img_1",
            "title": "故宫 & 花园",
            "image_url": "https://images.example.com/thumb.jpg",
            "thumbnail_url": "https://images.example.com/thumb.jpg",
            "original_url": "https://images.example.com/palace.jpg",
            "source_url": "https://example.com/palace",
        }
    ]


@pytest.mark.asyncio
async def test_unrelated_primary_images_trigger_relevant_fallback(monkeypatch):
    requests = []

    class JsonResponse(_Response):
        def json(self):
            return {
                "data": [
                    {
                        "fromPageTitleEnc": "河南城市风光",
                        "thumbURL": "https://img1.baidu.com/it?u=bad",
                    },
                    {
                        "fromPageTitleEnc": "河南师范大学平原湖校区南门",
                        "middleURL": "https://img1.baidu.com/it/u=1,2&fm=253",
                        "replaceUrl": [
                            {
                                "ObjURL": "https://images.example.com/campus.jpg",
                                "FromURL": "https://www.htu.edu.cn/pyh/gallery.htm",
                            }
                        ],
                    },
                ]
            }

    class Client(_Client):
        async def get(self, url, **options):
            requests.append(url)
            if url == web_search._BAIDU_IMAGE_SEARCH_URL:
                assert options["params"]["word"] == "河南师范大学平原湖校区"
                return JsonResponse()
            response = _Response()
            if url == web_search._IMAGE_SEARCH_URL:
                response.text = _image_markup(t="河南省城市旅游风光")
            return response

    monkeypatch.setattr(web_search.httpx, "AsyncClient", Client)
    tool = web_search.WebSearchTool()
    result = json.loads(
        (await tool.run(None, query=["河南师范大学平原湖校区图片"], include_images=True)).content
    )
    assert len(result["images"]) == 1
    assert result["images"][0]["title"] == "河南师范大学平原湖校区南门"
    assert result["images"][0]["source_url"].startswith("https://www.htu.edu.cn/pyh/")
    assert requests.count(web_search._BAIDU_IMAGE_SEARCH_URL) == 1
    assert result["results"]
    await tool.aclose()


def test_campus_specificity_is_not_satisfied_by_province_or_parent_university():
    query = "河南师范大学平原湖校区"
    assert not web_search._image_matches_query(query, "河南城市风景")
    assert not web_search._image_matches_query(query, "河南师范大学西区校门")
    assert web_search._image_matches_query(query, "欢迎来到河南师范大学平原湖校区")


def test_fallback_ignores_malformed_records_and_obfuscated_urls():
    result = web_search._baidu_image_results(
        {
            "data": [
                None,
                {},
                {
                    "fromPageTitleEnc": "平原湖校区图书馆",
                    "middleURL": "https://img1.baidu.com/it?u=1,2",
                    "fromURL": "ippr_z2C$qAzdH3F...",
                    "replaceUrl": ["invalid"],
                },
            ]
        },
        "平原湖校区",
    )
    assert len(result) == 1
    assert result[0]["source_url"].startswith("https://image.baidu.com/search/index?")


@pytest.mark.asyncio
@pytest.mark.parametrize("failed", [None, "web", "images"])
async def test_optional_images_run_in_parallel_and_keep_partial_results(monkeypatch, failed):
    import asyncio

    arrived = set()
    both_started = asyncio.Event()

    class Client(_Client):
        async def get(self, url, **options):
            if url == web_search._BAIDU_IMAGE_SEARCH_URL:
                raise httpx.ReadTimeout("fallback unavailable")
            kind = "images" if url == web_search._IMAGE_SEARCH_URL else "web"
            assert options["params"]["q"] == (
                "河南师范大学" if kind == "images" else "河南师范大学 校园 照片"
            )
            arrived.add(kind)
            if len(arrived) == 2:
                both_started.set()
            await asyncio.wait_for(both_started.wait(), timeout=1)
            if kind == failed:
                raise httpx.ReadTimeout("provider unavailable")
            response = _Response()
            response.text = (
                _image_markup(t="河南师范大学校门") if kind == "images" else _BING_RESULTS
            )
            return response

    monkeypatch.setattr(web_search.httpx, "AsyncClient", Client)
    result = await web_search.WebSearchTool().run(
        None, query=["河南师范大学 校园 照片"], include_images=True, max_results=1
    )
    content = json.loads(result.content)
    assert bool(content["results"]) == (failed != "web")
    assert bool(content["images"]) == (failed != "images")
    if failed:
        assert content["errors"] == {"河南师范大学 校园 照片": {failed: "unavailable"}}
    else:
        assert "errors" not in content


@pytest.mark.asyncio
async def test_image_flag_must_be_a_boolean():
    with pytest.raises(ValueError, match="布尔值"):
        await web_search.WebSearchTool().run(None, query=["故宫"], include_images="false")


_BING_RESULTS = """
<ol id="b_results">
  <li class="b_algo">
    <h2><a href="https://example.com/weather">北京今日天气</a></h2>
    <div class="b_caption"><p>今天晴朗，最高温度 25 度。</p></div>
  </li>
  <li class="b_algo">
    <h2><a href="https://example.com/news"><strong>人工智能</strong>新闻</a></h2>
    <div class="b_caption"><p>最新行业动态。</p></div>
  </li>
</ol>
"""


class _Response:
    text = _BING_RESULTS

    def raise_for_status(self) -> None:
        return None


class _Client:
    request: dict[str, Any] = {}

    def __init__(self, **options: Any) -> None:
        self.request["options"] = options
        self.is_closed = False

    async def aclose(self):
        self.is_closed = True

    async def __aenter__(self):
        return self

    async def __aexit__(self, *args: Any) -> None:
        return None

    async def get(self, url: str, **options: Any) -> _Response:
        self.request.update({"url": url, **options})
        return _Response()


@pytest.mark.asyncio
async def test_web_search_reuses_client_and_registry_releases_it(monkeypatch):
    from bingo.tools.registry import ToolRegistry

    clients = []

    class Client(_Client):
        def __init__(self, **options):
            super().__init__(**options)
            clients.append(self)

    monkeypatch.setattr(web_search.httpx, "AsyncClient", Client)
    tool = web_search.WebSearchTool()
    registry = ToolRegistry([tool])
    await registry.start()
    await tool.run(None, query=["故宫"])
    await tool.run(None, query=["天坛"])
    assert len(clients) == 1
    assert not clients[0].is_closed
    import ssl

    assert clients[0].request["options"]["verify"].verify_mode == ssl.CERT_REQUIRED
    await registry.aclose()
    await registry.aclose()
    assert clients[0].is_closed
    await tool.run(None, query=["颐和园"])
    assert len(clients) == 2
    await registry.aclose()


@pytest.mark.asyncio
async def test_web_search_uses_bing_and_parses_results(monkeypatch) -> None:
    monkeypatch.setattr(web_search.httpx, "AsyncClient", _Client)

    result = await web_search.WebSearchTool().run(None, query=[" 北京天气 "], max_results=1)
    content = json.loads(result.content)

    assert _Client.request["url"] == "https://cn.bing.com/search"
    assert _Client.request["params"] == {"q": "北京天气", "setlang": "zh-hans"}
    assert content == {
        "query": ["北京天气"],
        "results": [
            {
                "url": "https://example.com/weather",
                "title": "北京今日天气",
                "snippet": "今天晴朗，最高温度 25 度。",
                "matched_queries": ["北京天气"],
            }
        ],
    }


def test_bing_parser_keeps_nested_title_text() -> None:
    parser = web_search._BingResultParser()
    parser.feed(_BING_RESULTS)

    assert len(parser.results) == 2
    assert parser.results[1]["title"] == "人工智能新闻"


@pytest.mark.parametrize(
    ("query", "expected"),
    [
        ("北京的新闻", "北京 最新新闻"),
        ("帮我看一下今天北京的新闻", "北京 最新新闻"),
        ("中国有什么新闻", "中国 最新新闻"),
        ("AI 最新新闻", "AI 最新新闻"),
        ("新闻联播", "新闻联播"),
        ("FastAPI 官方文档", "FastAPI 官方文档"),
    ],
)
def test_normalize_news_queries(query: str, expected: str) -> None:
    assert web_search._normalize_search_query(query) == expected
