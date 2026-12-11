import asyncio
import json
import logging
import re
from html.parser import HTMLParser
from typing import Any
from urllib.parse import urlencode, urlparse

import httpx

from bingo.services.logging import log_event
from bingo.tools.base import BaseTool, ToolContext, ToolResult
from bingo.utils.http_client import shared_tls_context

_SEARCH_URL = "https://cn.bing.com/search"
_IMAGE_SEARCH_URL = "https://cn.bing.com/images/async"
_BAIDU_IMAGE_SEARCH_URL = "https://image.baidu.com/search/acjson"
logger = logging.getLogger(__name__)
_HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/140 Safari/537.36"
    ),
    "Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8",
}


# DuckDuckGo Lite 搜索效果通常优于必应，但仅适用于能够访问外网的环境。
_DUCKDUCKGO_SEARCH_URL = "https://lite.duckduckgo.com/lite/"
_NEWS_QUERY_SUFFIX = re.compile(r"(?:有(?:什么|啥))?的?(?:最新)?(?:新闻|资讯)[？?。.!！]*$")
_QUERY_PREFIXES = (
    "麻烦帮我",
    "帮我",
    "请帮我",
    "请",
    "查一下",
    "查查",
    "搜索",
    "搜一下",
    "看一下",
    "看看",
)
_TIME_PREFIXES = ("今天", "今日", "最近", "当前")
_IMAGE_QUERY_SUFFIX = re.compile(
    r"(?:校园(?:风光|风景|实景)?|实景|高清|图片|照片|摄影|图集|壁纸)[\s，,。.!！?？]*$"
)


def _normalize_image_query(query: str) -> str:
    """Keep the named subject rather than generic trailing picture qualifiers."""
    subject = query.strip()
    while match := _IMAGE_QUERY_SUFFIX.search(subject):
        shortened = subject[: match.start()].rstrip(" 的，,")
        if not shortened:
            break
        subject = shortened
    return subject


def _image_matches_query(query: str, title: str) -> bool:
    subject = re.sub(r"[^\w\u4e00-\u9fff]", "", query).casefold()
    title = re.sub(r"<[^>]+>", "", title)
    title = re.sub(r"[^\w\u4e00-\u9fff]", "", title).casefold()
    if subject and subject in title:
        return True
    if len(subject) < 4:
        return False
    # Keep qualifiers such as a particular campus: matching just the province or
    # parent university must not count as a match for that more specific subject.
    pairs = {subject[i : i + 2] for i in range(len(subject) - 1)}
    return sum(pair in title for pair in pairs) / len(pairs) >= 0.7


def _baidu_image_results(data: Any, query: str) -> list[dict[str, str]]:
    results = []
    seen = set()
    if not isinstance(data, dict) or not isinstance(data.get("data"), list):
        return results
    for item in data["data"]:
        if not isinstance(item, dict):
            continue
        thumbnail = _public_http_url(item.get("middleURL")) or _public_http_url(
            item.get("thumbURL")
        )
        title = str(item.get("fromPageTitleEnc") or "")
        if not thumbnail or thumbnail in seen or not _image_matches_query(query, title):
            continue
        replacement = item.get("replaceUrl")
        replacement = replacement[0] if isinstance(replacement, list) and replacement else {}
        replacement = replacement if isinstance(replacement, dict) else {}
        # Baidu's raw fromURL/objURL fields can be obfuscated. Only accept actual
        # HTTP URLs, using the search page as provenance when no page URL is given.
        source = _public_http_url(replacement.get("FromURL")) or _public_http_url(
            item.get("fromURL")
        )
        source = source or "https://image.baidu.com/search/index?" + urlencode(
            {"tn": "baiduimage", "word": query}
        )
        original = _public_http_url(replacement.get("ObjURL")) or thumbnail
        seen.add(thumbnail)
        results.append(
            {
                "id": f"img_{len(results) + 1}",
                "title": title,
                "image_url": thumbnail,
                "thumbnail_url": thumbnail,
                "original_url": original,
                "source_url": source,
            }
        )
    return results


class _DuckDuckGoResultParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.results: list[dict[str, str]] = []
        self._capture_link = False
        self._capture_snippet = False
        self._current: dict[str, str] = {}
        self._buffer = ""

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attributes = dict(attrs)
        css_class = attributes.get("class", "") or ""
        if tag == "a" and "result-link" in css_class:
            self._current = {"url": attributes.get("href", "") or "", "title": ""}
            self._capture_link = True
            self._buffer = ""
        elif tag == "td" and "result-snippet" in css_class:
            self._capture_snippet = True
            self._buffer = ""

    def handle_data(self, data: str) -> None:
        if self._capture_link or self._capture_snippet:
            self._buffer += data

    def handle_endtag(self, tag: str) -> None:
        if self._capture_link and tag == "a":
            self._current["title"] = self._buffer.strip()
            self._capture_link = False
            self._buffer = ""
        elif self._capture_snippet and tag == "td":
            self._current["snippet"] = self._buffer.strip()
            self._capture_snippet = False
            self._buffer = ""
            if self._current.get("title"):
                self.results.append(self._current.copy())
                self._current = {}


class _BingResultParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.results: list[dict[str, str]] = []
        self._in_result = False
        self._nested_list_items = 0
        self._in_heading = False
        self._caption_depth = 0
        self._capture_link = False
        self._capture_snippet = False
        self._current: dict[str, str] = {}
        self._buffer = ""

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attributes = dict(attrs)
        classes = set((attributes.get("class", "") or "").split())
        if tag == "li":
            if self._in_result:
                self._nested_list_items += 1
            elif "b_algo" in classes:
                self._in_result = True
                self._current = {}
            return
        if not self._in_result:
            return
        if tag == "h2":
            self._in_heading = True
        elif tag == "a" and self._in_heading and not self._current.get("url"):
            self._current = {"url": attributes.get("href", "") or "", "title": ""}
            self._capture_link = True
            self._buffer = ""
        elif tag == "div":
            if self._caption_depth:
                self._caption_depth += 1
            elif "b_caption" in classes:
                self._caption_depth = 1
        elif tag == "p" and self._caption_depth:
            self._capture_snippet = True
            self._buffer = ""

    def handle_data(self, data: str) -> None:
        if self._capture_link or self._capture_snippet:
            self._buffer += data

    def handle_endtag(self, tag: str) -> None:
        if self._capture_link and tag == "a":
            self._current["title"] = self._buffer.strip()
            self._capture_link = False
            self._buffer = ""
        elif self._capture_snippet and tag == "p":
            self._current["snippet"] = self._buffer.strip()
            self._capture_snippet = False
            self._buffer = ""

        if tag == "h2":
            self._in_heading = False
        elif tag == "div" and self._caption_depth:
            self._caption_depth -= 1
        elif tag == "li" and self._in_result:
            if self._nested_list_items:
                self._nested_list_items -= 1
            else:
                if self._current.get("title") and self._current.get("url"):
                    self._current.setdefault("snippet", "")
                    self.results.append(self._current.copy())
                self._current = {}
                self._in_result = False
                self._in_heading = False
                self._caption_depth = 0


def _public_http_url(value: Any) -> str:
    if not isinstance(value, str):
        return ""
    try:
        parsed = urlparse(value)
        return (
            value
            if parsed.scheme in {"http", "https"} and parsed.hostname and not parsed.username
            else ""
        )
    except ValueError:
        return ""


class _BingImageParser(HTMLParser):
    """Read image search metadata, never arbitrary images embedded in result pages."""

    def __init__(self) -> None:
        super().__init__()
        self.results: list[dict[str, str]] = []
        self._seen: set[str] = set()

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attributes = dict(attrs)
        if tag != "a" or "iusc" not in (attributes.get("class") or "").split():
            return
        try:
            metadata = json.loads(attributes.get("m") or "{}")
        except (ValueError, TypeError):
            return
        if not isinstance(metadata, dict):
            return
        original = _public_http_url(metadata.get("murl"))
        source = _public_http_url(metadata.get("purl"))
        if not original or not source or original in self._seen:
            return
        self._seen.add(original)
        thumbnail = _public_http_url(metadata.get("turl"))
        self.results.append(
            {
                "id": f"img_{len(self.results) + 1}",
                "title": str(metadata.get("t") or attributes.get("aria-label") or ""),
                # Search-engine thumbnails avoid requiring the app to hotlink the
                # publisher's original (which may reject otherwise valid URLs).
                "image_url": thumbnail or original,
                "thumbnail_url": thumbnail or original,
                "original_url": original,
                "source_url": source,
            }
        )


class WebSearchTool(BaseTool):
    def __init__(self) -> None:
        self._client: httpx.AsyncClient | None = None

    def _get_client(self) -> httpx.AsyncClient:
        if self._client is None or self._client.is_closed:
            self._client = httpx.AsyncClient(
                timeout=10, follow_redirects=True, verify=shared_tls_context()
            )
        return self._client

    async def start(self) -> None:
        # Load certificates before accepting requests, off the event loop.
        await asyncio.to_thread(shared_tls_context)
        self._get_client()

    async def aclose(self) -> None:
        if self._client is not None:
            client, self._client = self._client, None
            await client.aclose()

    name = "web_search"
    description = (
        "搜索互联网以获取最新信息，返回标题、网址和摘要。"
        "query 为1至3组关键词的列表，并行搜索，围绕同一目标换表达，保留校区等限定条件；"
        "数量上限作用于合并去重后的全部结果。"
        "旅游、景点、美食等需要配图时可开启 include_images，返回带 ID 的候选图片；"
        "图片标题用于选图，不代表已经核实画面内容。"
    )
    parameters = {
        "type": "object",
        "properties": {
            "query": {
                "type": "array",
                "items": {"type": "string", "minLength": 1},
                "minItems": 1,
                "maxItems": 3,
                "description": "同一目标的1至3组搜索关键词，并行检索后合并去重，保留目标限定条件",
            },
            "max_results": {
                "type": "integer",
                "description": "合并去重后的网页结果总数，1 到 8，默认 5",
                "minimum": 1,
                "maximum": 8,
            },
            "include_images": {
                "type": "boolean",
                "description": "是否同时搜索相关图片，默认 false",
            },
            "max_images": {
                "type": "integer",
                "description": "合并去重后的候选图片总数，1 到 6，默认 3；仅开启图片时生效",
                "minimum": 1,
                "maximum": 6,
            },
        },
        "required": ["query"],
        "additionalProperties": False,
    }

    async def _run_one(self, context: ToolContext, **arguments: Any) -> ToolResult:
        query = str(arguments.get("query", "")).strip()
        if not query:
            raise ValueError("query 不能为空")
        max_results = max(1, min(int(arguments.get("max_results", 5)), 8))
        include_images = arguments.get("include_images", False)
        if not isinstance(include_images, bool):
            raise ValueError("include_images 必须是布尔值")
        max_images = max(1, min(int(arguments.get("max_images", 3)), 6))
        search_query = _normalize_search_query(query)
        client = self._get_client()
        if include_images:
            return await self._search_with_images(
                client, query, search_query, max_results, max_images
            )
        response = await client.get(
            _SEARCH_URL,
            params={"q": search_query, "setlang": "zh-hans"},
            headers=_HEADERS,
        )
        response.raise_for_status()
        parser = _BingResultParser()
        parser.feed(response.text)
        return ToolResult(
            content=json.dumps(
                {"query": query, "results": parser.results[:max_results]},
                ensure_ascii=False,
            )
        )

    async def run(self, context: ToolContext, **arguments: Any) -> ToolResult:
        if "queries" in arguments:
            raise ValueError("只使用 query 字段，值为1至3个关键词的列表")
        raw = arguments.get("query")
        if not isinstance(raw, list) or not 1 <= len(raw) <= 3:
            raise ValueError("query 必须是包含1至3组关键词的列表")
        if any(not isinstance(query, str) or not query.strip() for query in raw):
            raise ValueError("query 中的关键词必须是非空字符串")
        queries = list(dict.fromkeys(query.strip() for query in raw))
        options = {key: value for key, value in arguments.items() if key != "query"}
        max_results = max(1, min(int(options.get("max_results", 5)), 8))
        max_images = max(1, min(int(options.get("max_images", 3)), 6))
        include_images = options.get("include_images", False)
        if not isinstance(include_images, bool):
            raise ValueError("include_images 必须是布尔值")

        async def search(query):
            try:
                async with asyncio.timeout(10):
                    result = await self._run_one(context, query=query, **options)
                return json.loads(result.content)
            except (httpx.HTTPError, TimeoutError):
                return {
                    "query": query,
                    "results": [],
                    "images": [],
                    "errors": {"search": "unavailable"},
                }

        batches = await asyncio.gather(*(search(query) for query in queries))

        def merge(field, limit):
            items = {}
            # Interleave groups so the first query cannot consume the whole budget.
            for index in range(max(len(batch.get(field, [])) for batch in batches)):
                for query, batch in zip(queries, batches, strict=True):
                    rows = batch.get(field, [])
                    if index >= len(rows):
                        continue
                    row = rows[index]
                    key = (
                        row.get("url")
                        if field == "results"
                        else row.get("original_url") or row["image_url"]
                    )
                    if key not in items:
                        items[key] = {**row, "matched_queries": []}
                    if query not in items[key]["matched_queries"]:
                        items[key]["matched_queries"].append(query)
            merged = list(items.values())[:limit]
            if field == "images":
                for index, row in enumerate(merged, 1):
                    row["id"] = f"img_{index}"
            return merged

        content = {"query": queries, "results": merge("results", max_results)}
        if include_images:
            content["images"] = merge("images", max_images)
        errors = {
            query: batch["errors"]
            for query, batch in zip(queries, batches, strict=True)
            if batch.get("errors")
        }
        if errors:
            content["errors"] = errors
        log_event(
            logger,
            logging.INFO,
            "web_search.results",
            queries=queries,
            include_images=include_images,
            image_count=len(content.get("images", [])),
            count=len(content["results"]),
            outcome="partial_error" if errors else "ok",
        )
        return ToolResult(content=json.dumps(content, ensure_ascii=False))

    async def _search_with_images(self, client, query, search_query, max_results, max_images):
        async def fetch(url, params, parser):
            try:
                async with asyncio.timeout(6):
                    response = await client.get(url, params=params, headers=_HEADERS)
                    response.raise_for_status()
                    parser.feed(response.text)
                return parser.results, None
            except (httpx.HTTPError, TimeoutError):
                return [], "unavailable"

        async def image_search():
            image_query = _normalize_image_query(search_query)
            images, error = await fetch(
                _IMAGE_SEARCH_URL,
                {"q": image_query, "async": "1", "first": "1", "count": 35, "adlt": "moderate"},
                _BingImageParser(),
            )
            relevant = [
                image for image in images if _image_matches_query(image_query, image["title"])
            ]
            if relevant:
                return relevant, None
            try:
                async with asyncio.timeout(3):
                    response = await client.get(
                        _BAIDU_IMAGE_SEARCH_URL,
                        params={"tn": "resultjson_com", "word": image_query, "pn": 0, "rn": 15},
                        headers=_HEADERS,
                    )
                    response.raise_for_status()
                    fallback = _baidu_image_results(response.json(), image_query)
                return fallback, None if fallback else "no_relevant_results"
            except (httpx.HTTPError, TimeoutError, ValueError):
                return [], error or "unavailable"

        (results, text_error), (images, image_error) = await asyncio.gather(
            fetch(_SEARCH_URL, {"q": search_query, "setlang": "zh-hans"}, _BingResultParser()),
            image_search(),
        )
        content = {"query": query, "results": results[:max_results], "images": images[:max_images]}
        errors = {
            key: error for key, error in (("web", text_error), ("images", image_error)) if error
        }
        if errors:
            content["errors"] = errors
        return ToolResult(content=json.dumps(content, ensure_ascii=False))


def _normalize_search_query(query: str) -> str:
    match = _NEWS_QUERY_SUFFIX.search(query)
    if match is None:
        return query

    topic = query[: match.start()].strip()
    changed = True
    while changed:
        changed = False
        for prefix in (*_QUERY_PREFIXES, *_TIME_PREFIXES):
            if topic.startswith(prefix):
                topic = topic[len(prefix) :].strip()
                changed = True
                break
    return f"{topic} 最新新闻" if topic else query
