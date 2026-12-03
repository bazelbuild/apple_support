"""Configure the Apple CC toolchain"""

load("@bazel_features//:features.bzl", "bazel_features")

_DISABLE_ENV_VARS = ["BAZEL_NO_APPLE_CPP_TOOLCHAIN", "BAZEL_USE_CPP_ONLY_TOOLCHAIN"]

def _apple_cc_autoconf_toolchains_impl(repository_ctx):
    disabled_by = [var for var in _DISABLE_ENV_VARS if repository_ctx.os.environ.get(var) == "1"]
    if disabled_by:
        repository_ctx.file("BUILD", "# Apple CC toolchain autoconfiguration was disabled by {} env variable.".format(disabled_by[0]))
    else:
        repository_ctx.template("BUILD", Label("//crosstool:BUILD.toolchains"))

    if hasattr(repository_ctx, "repo_metadata"):
        return repository_ctx.repo_metadata(reproducible = True)
    return None

_apple_cc_autoconf_toolchains = repository_rule(
    environ = _DISABLE_ENV_VARS,
    implementation = _apple_cc_autoconf_toolchains_impl,
    configure = True,
)

def _empty_repo_impl(repository_ctx):
    repository_ctx.file("BUILD")
    if hasattr(repository_ctx, "repo_metadata"):
        return repository_ctx.repo_metadata(reproducible = True)
    return None

_empty_repo = repository_rule(implementation = _empty_repo_impl)

def _apple_cc_configure_extension_impl(module_ctx):
    _apple_cc_autoconf_toolchains(name = "local_config_apple_cc_toolchains")

    # Published rules_apple and rules_swift versions still import this name.
    _empty_repo(name = "local_config_apple_cc")
    if bazel_features.external_deps.extension_metadata_has_reproducible:
        return module_ctx.extension_metadata(reproducible = True)
    return None

apple_cc_configure_extension = module_extension(implementation = _apple_cc_configure_extension_impl)
