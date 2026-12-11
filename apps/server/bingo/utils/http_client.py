"""Reuse verified TLS contexts without changing environment proxy/CA settings."""

import os
import ssl
from functools import lru_cache

import certifi


@lru_cache(maxsize=4)
def _tls_context(cafile: str | None, capath: str | None) -> ssl.SSLContext:
    return ssl.create_default_context(cafile=cafile, capath=capath)


def shared_tls_context(*, trust_env: bool = True) -> ssl.SSLContext:
    # Match httpx's default CA selection, including custom deployment certificates.
    if trust_env and (cafile := os.environ.get("SSL_CERT_FILE")):
        return _tls_context(cafile, None)
    if trust_env and (capath := os.environ.get("SSL_CERT_DIR")):
        return _tls_context(None, capath)
    return _tls_context(certifi.where(), None)
