"""Bzlmod module extensions that are only used for tests"""

load("//tools/http_dmg:http_dmg.bzl", "http_dmg")
load("//tools/http_dmg/private:zip7.bzl", "ZIP7_SOURCES")

_BUILD_FILE_CONTENT = """\
alias(
    name = "info_plist",
    actual = "{file}",
    visibility = ["//visibility:public"],
)
"""

def _zip7_macos_binaries_impl(repository_ctx):
    binaries = []
    for host, source in ZIP7_SOURCES.items():
        if not host.startswith("macos_"):
            continue
        repository_ctx.download_and_extract(
            url = source.urls,
            output = host,
            integrity = source.integrity,
        )
        binaries.append("{}/{}".format(host, source.bin_path))
    repository_ctx.file("BUILD.bazel", "exports_files({})\n".format(repr(binaries)))

_zip7_macos_binaries = repository_rule(
    implementation = _zip7_macos_binaries_impl,
    doc = "Downloads the 7-Zip binary of every macOS host in `ZIP7_SOURCES`.",
)

def http_dmg_test_deps():
    """Download test dependencies for the `http_dmg` repository rule

    Returns:
        the names of instantiated repositories.
    """
    http_dmg(
        name = "http_dmg_test_firefox",
        urls = [
            "https://ftp.mozilla.org/pub/firefox/releases/141.0.3/mac/en-US/Firefox%20141.0.3.dmg",
        ],
        integrity = "sha256-u5Is2mkFQ73aofvDs8ulCMYHdIMmQ0UrwmZZUzH0LbE=",
        # Explicitly test `build_file`.
        build_file = Label("//tools/http_dmg/private/tests:BUILD.firefox.bazel"),
    )

    http_dmg(
        name = "http_dmg_test_firefox_strip_prefix",
        urls = [
            "https://ftp.mozilla.org/pub/firefox/releases/141.0.3/mac/en-US/Firefox%20141.0.3.dmg",
        ],
        integrity = "sha256-u5Is2mkFQ73aofvDs8ulCMYHdIMmQ0UrwmZZUzH0LbE=",
        strip_prefix = "Firefox.app",
        build_file_content = _BUILD_FILE_CONTENT.format(
            file = "Contents/Info.plist",
        ),
    )

    http_dmg(
        name = "http_dmg_test_firefox_patched",
        # Explicitly test `url`.
        url = "https://ftp.mozilla.org/pub/firefox/releases/141.0.3/mac/en-US/Firefox%20141.0.3.dmg",
        integrity = "sha256-u5Is2mkFQ73aofvDs8ulCMYHdIMmQ0UrwmZZUzH0LbE=",
        strip_prefix = "Firefox.app",
        add_prefix = "firefox",
        patches = [Label("//tools/http_dmg/private/tests:firefox_info.patch")],
        patch_strip = 1,
        build_file_content = _BUILD_FILE_CONTENT.format(
            file = "firefox/Contents/Info.plist",
        ),
    )

    http_dmg(
        name = "http_dmg_test_krita",
        urls = [
            "https://mirror.bazel.build/download.kde.org/Attic/krita/5.2.6/krita-5.2.6-release.dmg",
            "https://download.kde.org/Attic/krita/5.2.6/krita-5.2.6-release.dmg",
        ],
        integrity = "sha256-DVgCTYuccgEk+1b0d7c5mV/3haqzCVz7IBdYbYQfO/Y=",
        build_file_content = _BUILD_FILE_CONTENT.format(
            file = "krita.app/Contents/Info.plist",
        ),
    )

    http_dmg(
        name = "http_dmg_test_krita_strip_prefix",
        urls = [
            "https://mirror.bazel.build/download.kde.org/Attic/krita/5.2.6/krita-5.2.6-release.dmg",
            "https://download.kde.org/Attic/krita/5.2.6/krita-5.2.6-release.dmg",
        ],
        integrity = "sha256-DVgCTYuccgEk+1b0d7c5mV/3haqzCVz7IBdYbYQfO/Y=",
        strip_prefix = "krita.app",
        build_file_content = _BUILD_FILE_CONTENT.format(
            file = "Contents/Info.plist",
        ),
    )

    _zip7_macos_binaries(
        name = "http_dmg_test_zip7_macos",
    )

    return [
        "http_dmg_test_firefox",
        "http_dmg_test_firefox_patched",
        "http_dmg_test_firefox_strip_prefix",
        "http_dmg_test_krita",
        "http_dmg_test_krita_strip_prefix",
        "http_dmg_test_zip7_macos",
    ]
