"""Detect the installed Command Line Tools version."""

def _clt_env(repository_ctx):
    if not repository_ctx.os.name.startswith("mac os"):
        return {}

    developer_dir = "/Library/Developer/CommandLineTools"
    sdkroot = developer_dir + "/SDKs/MacOSX.sdk"
    env = {
        "DEVELOPER_DIR": developer_dir,
        "SDKROOT": sdkroot,
    }

    clang = repository_ctx.path(developer_dir + "/usr/bin/clang")
    repository_ctx.watch(clang)
    if clang.exists:
        result = repository_ctx.execute([
            "/usr/bin/env",
            "-i",
            "DEVELOPER_DIR={}".format(developer_dir),
            clang,
            "--version",
        ])
        if result.return_code == 0:
            env["APPLE_CLT_CLANG_VERSION"] = result.stdout.split("\n", 1)[0]

    sdk_settings = repository_ctx.path(sdkroot + "/SDKSettings.json")
    repository_ctx.watch(sdk_settings)
    if sdk_settings.exists:
        version = json.decode(repository_ctx.read(sdk_settings))["Version"]
        env["APPLE_CLT_SDK_VERSION"] = version

    return env

def _clt_env_impl(repository_ctx):
    repository_ctx.file("BUILD.bazel", """\
load("@apple_support//rules/private:apple_genrule.bzl", "apple_genrule_toolchain")
load("@rules_cc//cc/toolchains:args.bzl", "cc_args")

_CLT_ENV = %s

cc_args(
    name = "clt_env",
    actions = ["@rules_cc//cc/toolchains/actions:all_actions"],
    env = _CLT_ENV | {"ZERO_AR_DATE": "1"},
    visibility = ["@apple_support//toolchain:__pkg__"],
)

apple_genrule_toolchain(
    name = "genrule_toolchain",
    env = _CLT_ENV,
    visibility = [
        "@apple_support//:__subpackages__",
    ],
)
""" % repr(_clt_env(repository_ctx)))

    if hasattr(repository_ctx, "repo_metadata"):
        return repository_ctx.repo_metadata(reproducible = True)
    return None

clt_env = repository_rule(
    implementation = _clt_env_impl,
    configure = True,
)
