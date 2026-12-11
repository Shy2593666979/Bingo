from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException

from bingo.services.exceptions import ServiceError


async def service_error(_: Request, error: ServiceError) -> JSONResponse:
    return JSONResponse(
        status_code=error.status_code,
        content={"code": error.status_code, "message": error.message, "data": None},
        headers=error.headers,
    )


async def http_error(_: Request, error: HTTPException) -> JSONResponse:
    return JSONResponse(
        status_code=error.status_code,
        content={"code": error.status_code, "message": str(error.detail), "data": None},
        headers=error.headers,
    )


async def validation_error(request: Request, error: RequestValidationError) -> JSONResponse:
    fields = [
        {"field": ".".join(map(str, item["loc"])), "message": item["msg"]}
        for item in error.errors()
    ]
    labels = {
        "name": "人物名称",
        "character_name": "人物名称",
        "background": "人物背景",
        "prompt": "人物背景",
        "speaking_style": "说话风格",
        "relationship": "人物关系",
        "role_type": "人物关系",
        "personality_tags": "性格标签",
        "traits": "性格标签",
        "voice_id": "人物声音",
        "voice_source_id": "人物声音",
        "description": "一句话介绍",
    }
    message = "请求参数错误"
    first = error.errors()[0] if error.errors() else {}
    field = str(first.get("loc", ("",))[-1])
    if field == "avatar_data":
        message = "头像无法使用，请重新选择或上传头像"
    elif "/roles" in request.url.path and field in labels:
        label = labels[field]
        kind = first.get("type")
        if field in {"personality_tags", "traits"}:
            message = "请选择2～3个有效且不重复的性格标签"
        elif kind == "string_too_long":
            limit = first.get("ctx", {}).get("max_length")
            message = f"{label}不能超过{limit}个字"
        elif kind in {"missing", "string_too_short"}:
            message = f"请填写{label}"
        else:
            message = f"请检查{label}的填写内容"
    return JSONResponse(status_code=422, content={"code": 422, "message": message, "data": fields})


def register_exception_handlers(app: FastAPI) -> None:
    app.add_exception_handler(ServiceError, service_error)
    app.add_exception_handler(HTTPException, http_error)
    app.add_exception_handler(RequestValidationError, validation_error)
    app.add_exception_handler(Exception, unexpected_error)


async def unexpected_error(_: Request, error: Exception) -> JSONResponse:
    return JSONResponse(
        status_code=500,
        content={"code": 500, "message": "服务暂时不可用，请稍后重试", "data": None},
    )
