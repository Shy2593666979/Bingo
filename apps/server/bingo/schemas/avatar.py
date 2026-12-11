import base64
import binascii
import io
import struct

from PIL import Image


def validate_avatar(value: str | None) -> str | None:
    if value is None:
        return None
    try:
        image = base64.b64decode(value, validate=True)
        if image[:4] == b"RIFF" and image[8:12] == b"WEBP":
            # Existing clients send the bundled WebP portraits directly.
            # Canonical PNG storage keeps avatar responses and sharing compatible.
            with Image.open(io.BytesIO(image)) as source:
                if source.format != "WEBP" or getattr(source, "n_frames", 1) != 1:
                    raise ValueError("头像格式无效")
                if not all(1 <= side <= 1024 for side in source.size):
                    raise ValueError("头像尺寸过大")
                source.load()
                with source.convert("RGBA") as normalized:
                    output = io.BytesIO()
                    normalized.save(output, format="PNG")
                    value = base64.b64encode(output.getvalue()).decode("ascii")
                    if len(value) > 3000000:
                        raise ValueError("头像文件过大")
            return value
        if image[:8] != b"\x89PNG\r\n\x1a\n" or len(image) < 24:
            raise ValueError("头像格式无效")
        width, height = struct.unpack(">II", image[16:24])
        if not 1 <= width <= 1024 or not 1 <= height <= 1024:
            raise ValueError("头像尺寸过大")
    except (ValueError, binascii.Error, OSError, Image.DecompressionBombError) as error:
        raise ValueError("请上传有效的裁剪头像") from error
    return value
