load("@bazel_skylib//:bzl_library.bzl", "bzl_library")
load("@rules_shell//shell:sh_test.bzl", "sh_test")
load("//rules:apple_genrule.bzl", "apple_genrule")
load(":apple_support_test.bzl", "apple_support_test")
load(":available_xcodes_test.bzl", "available_xcodes_test")
load(":selected_xcode_version_retriever_test.bzl", "selected_xcode_version_retriever_test")
load(":xcode_config_test.bzl", "xcode_config_test")
load(":xcode_sdk_variant_test.bzl", "xcode_sdk_variant_test")
load(":xcode_support_test.bzl", "xcode_support_test")
load(":xcode_version_at_least_test.bzl", "xcode_version_at_least_test")
load(":xcode_version_test.bzl", "xcode_version_test")

licenses(["notice"])

# Custom rules that test rule-context APIs. Check their implementations for more details.
apple_support_test(name = "apple_support_test")

available_xcodes_test(name = "available_xcodes_test")

selected_xcode_version_retriever_test(name = "selected_xcode_version_retriever_test")

xcode_config_test(name = "xcode_config_test")

xcode_sdk_variant_test(name = "xcode_sdk_variant_test")

xcode_support_test(name = "xcode_support_test")

xcode_version_at_least_test(name = "xcode_version_at_least_test")

xcode_version_test(name = "xcode_version_test")

# Test to ensure the environment variable contract of apple_genrule.
sh_test(
    name = "apple_genrule_test",
    size = "small",
    srcs = ["apple_genrule_test.sh"],
    args = ["$(location simple_genrule.txt)"],
    data = ["simple_genrule.txt"],
)

apple_genrule(
    name = "simple_genrule",
    outs = ["simple_genrule.txt"],
    cmd = "printenv | grep \"^\\(DEVELOPER_DIR\\|SDKROOT\\)\" > $(@)",
)

bzl_library(
    name = "starlark_tests_bzls",
    srcs = glob(["*.bzl"]),
    deps = [
        "//lib:apple_support",
        "//lib:xcode_support",
        "//xcode:available_xcodes",
        "//xcode:providers",
        "//xcode:selected_xcode_version_retriever",
        "//xcode:xcode_config",
        "//xcode:xcode_sdk_variant_bzl",
        "//xcode:xcode_version",
        "//xcode:xcode_version_at_least",
        "//xcode/private:providers",
        "@bazel_skylib//lib:unittest",
    ],
)
