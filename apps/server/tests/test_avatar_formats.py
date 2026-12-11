import base64
import io

import pytest
from PIL import Image

from bingo.schemas.avatar import validate_avatar


def encoded_image(format="WEBP", size=(32, 32)):
    output = io.BytesIO()
    with Image.new("RGBA", size, (223, 118, 82, 96)) as image:
        image.save(output, format=format, lossless=True)
    return base64.b64encode(output.getvalue()).decode("ascii")


def test_webp_avatar_is_normalized_to_png_and_preserves_transparency():
    result = validate_avatar(encoded_image())
    with Image.open(io.BytesIO(base64.b64decode(result))) as normalized:
        assert normalized.format == "PNG"
        assert normalized.size == (32, 32)
        assert normalized.getpixel((0, 0)) == (223, 118, 82, 96)
    assert validate_avatar(result) == result


def test_existing_png_avatar_is_unchanged():
    avatar = encoded_image("PNG")
    assert validate_avatar(avatar) == avatar
    assert validate_avatar(None) is None


@pytest.mark.parametrize(
    "avatar",
    [
        base64.b64encode(b"RIFF1234WEBPbroken").decode(),
        base64.b64encode(b"not an image").decode(),
        "not-base64",
    ],
)
def test_malformed_images_are_rejected(avatar):
    with pytest.raises(ValueError, match="请上传有效"):
        validate_avatar(avatar)


def test_oversized_webp_is_rejected_before_full_decode():
    with pytest.raises(ValueError, match="请上传有效"):
        validate_avatar(encoded_image(size=(1025, 32)))


def test_animated_webp_is_rejected():
    output = io.BytesIO()
    with Image.new("RGBA", (16, 16), "red") as first, Image.new("RGBA", (16, 16), "blue") as second:
        first.save(output, format="WEBP", save_all=True, append_images=[second], duration=50)
    with pytest.raises(ValueError, match="请上传有效"):
        validate_avatar(base64.b64encode(output.getvalue()).decode())
