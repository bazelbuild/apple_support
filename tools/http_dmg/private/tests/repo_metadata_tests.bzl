"""Tests for the reproducibility metadata `http_dmg` reports."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//tools/http_dmg/private:repo_metadata.bzl", "http_dmg_repo_metadata")

_ATTR_NAMES = ["integrity", "sha256", "urls"]

_DOWNLOAD_INTEGRITY = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="

def _repository_ctx(sha256 = "", integrity = ""):
    return struct(
        attr = struct(
            name = "dmg",
            integrity = integrity,
            sha256 = sha256,
            urls = ["https://example.com/image.dmg"],
        ),
        repo_metadata = lambda **kwargs: kwargs,
    )

def _pinned_repository_is_reproducible_test_impl(ctx):
    env = unittest.begin(ctx)
    for repository_ctx in [
        _repository_ctx(sha256 = "0" * 64),
        _repository_ctx(integrity = _DOWNLOAD_INTEGRITY),
    ]:
        asserts.equals(
            env,
            {"reproducible": True},
            http_dmg_repo_metadata(repository_ctx, _ATTR_NAMES, _DOWNLOAD_INTEGRITY),
        )
    return unittest.end(env)

pinned_repository_is_reproducible_test = unittest.make(_pinned_repository_is_reproducible_test_impl)

def _unpinned_repository_records_integrity_test_impl(ctx):
    env = unittest.begin(ctx)
    asserts.equals(
        env,
        {
            "attrs_for_reproducibility": {
                "integrity": _DOWNLOAD_INTEGRITY,
                "name": "dmg",
                "sha256": "",
                "urls": ["https://example.com/image.dmg"],
            },
        },
        http_dmg_repo_metadata(_repository_ctx(), _ATTR_NAMES, _DOWNLOAD_INTEGRITY),
    )
    return unittest.end(env)

unpinned_repository_records_integrity_test = unittest.make(_unpinned_repository_records_integrity_test_impl)

def repo_metadata_test_suite(name):
    """Declares the `http_dmg` reproducibility metadata tests.

    Args:
        name (str): The name of the test suite.
    """
    unittest.suite(
        name,
        pinned_repository_is_reproducible_test,
        unpinned_repository_records_integrity_test,
    )
