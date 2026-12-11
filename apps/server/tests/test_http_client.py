import ssl
from functools import lru_cache

from bingo.utils import http_client


def test_shared_tls_context_keeps_certificate_verification():
    context = http_client.shared_tls_context(trust_env=False)
    assert context is http_client.shared_tls_context(trust_env=False)
    assert context.verify_mode == ssl.CERT_REQUIRED
    assert context.check_hostname is True


def test_shared_tls_context_respects_environment_ca_selection(monkeypatch):
    @lru_cache(maxsize=4)
    def context(cafile, capath):
        return {"cafile": cafile, "capath": capath}

    monkeypatch.setattr(http_client, "_tls_context", context)
    monkeypatch.setenv("SSL_CERT_FILE", "custom-ca.pem")
    monkeypatch.setenv("SSL_CERT_DIR", "custom-ca-directory")
    custom = http_client.shared_tls_context()
    assert custom == {"cafile": "custom-ca.pem", "capath": None}
    assert custom is http_client.shared_tls_context()
    assert http_client.shared_tls_context(trust_env=False) != custom
    monkeypatch.delenv("SSL_CERT_FILE")
    assert http_client.shared_tls_context() == {"cafile": None, "capath": "custom-ca-directory"}
