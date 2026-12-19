"""Tests for compilation behavior."""

load("@bazel_features//:features.bzl", "bazel_features")
load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("@rules_cc//cc:action_names.bzl", "ACTION_NAMES")
load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/toolchains:args.bzl", "cc_args")
load("@rules_cc//cc/toolchains:feature.bzl", "cc_feature")
load(
    "//test/rules:action_command_line_test.bzl",
    "make_action_command_line_test_rule",
)
load(":cc_toolchain_forwarder.bzl", "CcWrapperInfo")

default_test = make_action_command_line_test_rule()

copt_order_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:conlyopt": ["-DFROM_CONLY_FLAG=1"],
        "//command_line_option:copt": ["-DFROM_COPTS_FLAG=1"],
        "//command_line_option:cxxopt": ["-DFROM_CXX_FLAG=1"],
        "//command_line_option:objccopt": ["-DFROM_OBJCCOPTS_FLAG=1"],
        "//command_line_option:process_headers_in_dependencies": "true",
    },
)

extra_enabled_features_order_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        str(Label("//toolchain:extra_enabled_features")): str(Label("//test:compiling_extra_enabled_feature")),
    },
)

extra_known_features_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:features": ["apple_support_test_extra_known_feature"],
        str(Label("//toolchain:extra_known_features")): str(Label("//test:compiling_extra_known_feature")),
    },
)

opt_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
    },
)

ios_simulator_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:platforms": "@@//platforms:ios_sim_arm64",  # buildifier: disable=canonical-repository
    },
)

# The compiler wrappers must remain macOS-configured even when a Linux
# execution platform is preferred, and their Xcode commands must run on macOS.
linux_first_ios_simulator_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:platforms": str(Label("//platforms:ios_sim_arm64")),
        "//command_line_option:extra_execution_platforms": [
            str(Label("//test/linux_toolchain:linux_x86_64")),
            str(Label("@bazel_tools//tools:host_platform")),
        ],
    },
)

ios_device_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:platforms": "@@//platforms:ios_arm64",  # buildifier: disable=canonical-repository
    },
)

fastbuild_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:compilation_mode": "fastbuild",
    },
)

dbg_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:compilation_mode": "dbg",
    },
)

save_temps_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:features": ["treat_warnings_as_errors"],
        "//command_line_option:save_temps": True,
    },
)

_EMPTY_XCODE_CONFIG = {
    "//command_line_option:xcode_version_config": str(Label("//test:empty_xcode_config")),
    str(Label("//xcode:starlark_version_config")): str(Label("//test:empty_xcode_config")),
}

empty_xcodes_test = make_action_command_line_test_rule(config_settings = _EMPTY_XCODE_CONFIG)

def _clt_compile_env_test_impl(ctx):
    env = analysistest.begin(ctx)
    cc_toolchain = analysistest.target_under_test(env)[CcWrapperInfo].provider
    features = cc_common.configure_features(ctx = ctx, cc_toolchain = cc_toolchain)
    compile_env = cc_common.get_environment_variables(
        feature_configuration = features,
        action_name = ACTION_NAMES.cpp_compile,
        variables = cc_common.create_compile_variables(
            feature_configuration = features,
            cc_toolchain = cc_toolchain,
        ),
    )
    for variable, value in ctx.attr._clt_toolchain[platform_common.ToolchainInfo].env.items():
        asserts.equals(env, value, compile_env.get(variable), variable)
    asserts.false(env, "XCODE_VERSION_OVERRIDE" in compile_env)
    return analysistest.end(env)

_clt_compile_env_test = analysistest.make(
    _clt_compile_env_test_impl,
    attrs = {"_clt_toolchain": attr.label(default = "@apple_support_clt_env//:genrule_toolchain")},
    fragments = ["cpp"],
    config_settings = _EMPTY_XCODE_CONFIG,
)

disable_ns_block_assertions_feature_test = make_action_command_line_test_rule(
    config_settings = {
        "//command_line_option:compilation_mode": "opt",
        "//command_line_option:features": [
            "-ns_block_assertions",
        ],
    },
)

def compiling_test_suite(name):
    """Tests for compilation behavior.

    Args:
        name: The name to be included in test names and tags.
    """
    cc_args(
        name = "{}_extra_enabled_feature_args".format(name),
        actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
        args = ["-DFROM_EXTRA_ENABLED_FEATURE=1"],
    )

    cc_feature(
        name = "{}_extra_enabled_feature".format(name),
        feature_name = "apple_support_test_extra_enabled_feature",
        args = [":{}_extra_enabled_feature_args".format(name)],
        visibility = ["//visibility:public"],
    )

    cc_args(
        name = "{}_extra_known_feature_args".format(name),
        actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
        args = ["-DFROM_EXTRA_KNOWN_FEATURE=1"],
    )

    cc_feature(
        name = "{}_extra_known_feature".format(name),
        feature_name = "apple_support_test_extra_known_feature",
        args = [":{}_extra_known_feature_args".format(name)],
        visibility = ["//visibility:public"],
    )

    default_test(
        name = "{}_default_apple_macos_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-fdebug-prefix-map=__BAZEL_EXECUTION_ROOT__=.",
            "-DCOPTS_ENV=1",
            # NOTE: Validation is done in order
            "-std=c++17",
            "-DCXXOPTS_ENV=1",
            "-std=c++20",
        ],
        not_expected_argv = [
            "-DCONLY_ENV=1",
            "-DNS_BLOCK_ASSERTIONS=1",
            "-fexceptions",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_main",
    )

    default_test(
        name = "{}_default_c_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-fdebug-prefix-map=__BAZEL_EXECUTION_ROOT__=.",
            "-DCOPTS_ENV=1",
            "-DCONLY_ENV=1",
            "-std=c99",
        ],
        not_expected_argv = [
            "-std=c++17",
            "-DCXXOPTS_ENV=1",
            "-DNS_BLOCK_ASSERTIONS=1",
            "-fexceptions",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:c_main",
    )

    opt_test(
        name = "{}_opt_link_test".format(name),
        tags = [name],
        expected_argv = [
            "-DNDEBUG",
            "-DNS_BLOCK_ASSERTIONS=1",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_main",
    )

    default_test(
        name = "{}_objc_pch_test".format(name),
        tags = [name],
        expected_argv = [
            "-include",
            "test/test_data/pch.pch",
        ],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_pch_lib",
    )

    disable_ns_block_assertions_feature_test(
        name = "{}_disable_ns_block_assertions_feature_test".format(name),
        tags = [name],
        expected_argv = [
            "-DNDEBUG",
        ],
        not_expected_argv = [
            "-DNS_BLOCK_ASSERTIONS=1",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_main",
    )

    ios_simulator_test(
        name = "{}_ios_simulator_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-DOS_IOS",
            "-fno-autolink",
            "-fexceptions",
            "-fasm-blocks",
            "-fobjc-abi-version=2",
            "-fobjc-legacy-dispatch",
            "-DFROM_BUILD_COPTS=1",
        ],
        not_expected_argv = [
            "-DOS_MACOSX",
        ],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_lib",
    )

    linux_first_ios_simulator_test(
        name = "{}_ios_simulator_linux_first_compile_test".format(name),
        tags = [name],
        expected_argv = ["-DOS_IOS"],
        not_expected_argv = ["-DOS_MACOSX"],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_lib",
    )

    ios_device_test(
        name = "{}_ios_device_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-DOS_IOS",
            "-fno-autolink",
        ],
        not_expected_argv = [
            "-DOS_MACOSX",
            "-fexceptions",
            "-fasm-blocks",
            "-fobjc-abi-version=2",
            "-fobjc-legacy-dispatch",
        ],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_lib",
    )

    if bazel_features.apple.xcode_config_migrated:
        _clt_compile_env_test(
            name = "{}_clt_env_test".format(name),
            tags = [name, "requires_rules_based_toolchain"],
            target_under_test = "//test:default_cc_toolchain_forwarder",
        )
        empty_xcodes_test(
            name = "{}_empty_xcodes_target_test".format(name),
            tags = [name],
            expected_argv = [
                "-target",
                "arm64-apple-macosx10.11",
            ],
            mnemonic = "CppCompile",
            target_under_test = "//test/test_data:cc_lib",
        )

    default_test(
        name = "{}_macos_objc_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-DOS_MACOSX",
            "-fno-autolink",
        ],
        not_expected_argv = [
            "-DOS_IOS",
            "-fexceptions",
            "-fasm-blocks",
            "-fobjc-abi-version=2",
            "-fobjc-legacy-dispatch",
        ],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_lib",
    )

    default_test(
        name = "{}_framework_include_paths_objc_test".format(name),
        tags = [name],
        expected_argv = ["-Ftest/test_data/frameworks"],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_framework_includes_lib",
    )

    default_test(
        name = "{}_framework_include_paths_cpp_test".format(name),
        tags = [name],
        expected_argv = ["-Ftest/test_data/frameworks"],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:objc_framework_includes_lib",
    )

    default_test(
        name = "{}_objc_no_arc_test".format(name),
        tags = [name],
        expected_argv = ["-fno-objc-arc"],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_no_arc_lib",
    )

    copt_order_test(
        name = "{}_objc_copt_order_test".format(name),
        tags = [name],
        expected_argv = [
            "-D_FORTIFY_SOURCE=1",
            "-fstack-protector",
            "-O2",  # From --compilation_mode=opt
            "-Werror=incompatible-sysroot",  # default warning flags
            "-DFROM_BUILD_DEFINES=1",  # TODO: This should probably be below --copts
            "-DOS_MACOSX",
            "-fno-autolink",
            "-isysroot",
            "__BAZEL_XCODE_SDKROOT__",
            "-fobjc-arc",
            "-DCOPTS_ENV=1",
            "-DFROM_COPTS_FLAG=1",
            "-DFROM_OBJCCOPTS_FLAG=1",
            "-DFROM_BUILD_COPTS=1",
            "-D__DATE__=\"redacted\"",
        ],
        not_expected_argv = [
            "-DCONLY_ENV=1",
            "-DCXXOPTS_ENV=1",
        ],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objc_lib",
    )

    copt_order_test(
        name = "{}_objcpp_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-stdlib=libc++",  # Objc++ specific opts
            "-std=gnu++17",  # Objc++ specific opts
            "-D_FORTIFY_SOURCE=1",
            "-fstack-protector",
            "-O2",  # From --compilation_mode=opt
            "-Werror=incompatible-sysroot",  # default warning flags
            "-DFROM_BUILD_DEFINES=1",  # TODO: This should probably be below --copts
            "-DOS_MACOSX",
            "-fno-autolink",
            "-isysroot",
            "__BAZEL_XCODE_SDKROOT__",
            "-fobjc-arc",
            # "-DCXXOPTS_ENV=1", # TODO: Should this affect objcpp compiles?
            "-DFROM_COPTS_FLAG=1",
            # "-DFROM_CXX_FLAG=1", # TODO: broken on bazel 7.x
            "-DFROM_OBJCCOPTS_FLAG=1",
            "-DFROM_BUILD_COPTS=1",
            "-D__DATE__=\"redacted\"",
        ],
        not_expected_argv = [
            "-DCONLY_ENV=1",
        ],
        mnemonic = "ObjcCompile",
        target_under_test = "//test/test_data:objcpp_lib",
    )

    copt_order_test(
        name = "{}_cc_copt_order_test".format(name),
        tags = [name],
        expected_argv = [
            "-O2",  # From --compilation_mode=opt
            "-DFROM_BUILD_DEFINES=1",  # TODO: This should probably be below --copts
            "-isysroot",
            "__BAZEL_XCODE_SDKROOT__",
            "-DFROM_COPTS_FLAG=1",
            "-DFROM_BUILD_COPTS=1",
            "-D__DATE__=\"redacted\"",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    extra_enabled_features_order_test(
        name = "{}_extra_enabled_features_order_test".format(name),
        tags = [
            name,
            "requires_rules_based_toolchain",
        ],
        expected_argv = [
            "-DCOPTS_ENV=1",
            "-DFROM_EXTRA_ENABLED_FEATURE=1",
            "-DFROM_BUILD_COPTS=1",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    extra_known_features_test(
        name = "{}_extra_known_features_test".format(name),
        tags = [
            name,
            "requires_rules_based_toolchain",
        ],
        expected_argv = [
            "-DFROM_EXTRA_KNOWN_FEATURE=1",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    copt_order_test(
        name = "{}_header_parsing_copt_order_test".format(name),
        tags = [name],
        expected_argv = [
            "-xc++-header",
            "-fsyntax-only",
            "-O2",  # From --compilation_mode=opt
            "-isysroot",
            "__BAZEL_XCODE_SDKROOT__",
            "-DCOPTS_ENV=1",
            "-std=c++17",
            "-DCXXOPTS_ENV=1",
            "-DFROM_COPTS_FLAG=1",
            "-DFROM_CXX_FLAG=1",
            "-D__DATE__=\"redacted\"",
            "test/header_parsing/valid_header.h",
            "-o",
            "$(BIN_DIR)/test/header_parsing/_objs/valid_header/valid_header.h.processed",
        ],
        not_expected_argv = [
            "-c",  # Produces a clang warning since we don't compile anything in this action
            "-DCONLY_ENV=1",
            "-DFROM_CONLY_FLAG=1",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/header_parsing:valid_header",
    )

    copt_order_test(
        name = "{}_header_parsing_as_c_copt_order_test".format(name),
        tags = [name],
        expected_argv = [
            "-xc-header",
            "-fsyntax-only",
            "-O2",  # From --compilation_mode=opt
            "-isysroot",
            "__BAZEL_XCODE_SDKROOT__",
            "-DCOPTS_ENV=1",
            "-DCONLY_ENV=1",
            "-DFROM_COPTS_FLAG=1",
            "-D__DATE__=\"redacted\"",
            "test/header_parsing/c_only_header.h",
            "-o",
            "$(BIN_DIR)/test/header_parsing/_objs/c_only_header/c_only_header.h.processed",
        ],
        not_expected_argv = [
            "-c",  # Produces a clang warning since we don't compile anything in this action
            "-xc++-header",
            "-std=c++17",
            "-DCXXOPTS_ENV=1",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/header_parsing:c_only_header",
    )

    default_test(
        name = "{}_dependency_file_test".format(name),
        tags = [name],
        expected_argv = [
            "-MD",
            "-MF",
            "cc_lib.d",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    default_test(
        name = "{}_compiler_input_output_flags_test".format(name),
        tags = [name],
        expected_argv = [
            "-c",
            "test/test_data/cc_lib.cc",
            "-o",
            "cc_lib.o",
        ],
        not_expected_argv = [
            "-S",
            "-E",
            "-Qunused-arguments",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    save_temps_test(
        name = "{}_output_assembly_file_test".format(name),
        tags = [name],
        expected_argv = ["-Qunused-arguments", "-S", "-Werror"],
        not_expected_argv = ["-E"],
        argv_filter = "-S",
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    save_temps_test(
        name = "{}_output_preprocess_file_test".format(name),
        tags = [name],
        expected_argv = ["-Qunused-arguments", "-E", "-Werror"],
        not_expected_argv = ["-S"],
        argv_filter = "-E",
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_lib",
    )

    fastbuild_test(
        name = "{}_fastbuild_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-D_FORTIFY_SOURCE=1",
            "-fstack-protector",
            "-O0",
            "-DDEBUG",
        ],
        not_expected_argv = [
            "-DNDEBUG",
            "-g",
            "-g0",
            "-O2",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_main",
    )

    dbg_test(
        name = "{}_dbg_compile_test".format(name),
        tags = [name],
        expected_argv = [
            "-D_FORTIFY_SOURCE=1",
            "-fstack-protector",
            "-O0",
            "-DDEBUG",
            "-g",
        ],
        not_expected_argv = [
            "-DNDEBUG",
            "-g0",
            "-O2",
        ],
        mnemonic = "CppCompile",
        target_under_test = "//test/test_data:cc_main",
    )

    native.test_suite(
        name = name,
        tags = [name],
    )
