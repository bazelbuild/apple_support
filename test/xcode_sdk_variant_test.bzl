# Copyright 2026 The Bazel Authors. All rights reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Tests for the `xcode_sdk_variant` rule."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load(
    "@build_bazel_apple_support//xcode:providers.bzl",
    "XcodeSdkVariantInfo",
)
load(
    "@build_bazel_apple_support//xcode:xcode_sdk_variant.bzl",
    "xcode_sdk_variant",
)
load(":test_helpers.bzl", "FIXTURE_TAGS", "make_all_tests")

visibility("private")

# ------------------------------------------------------------------------------

def _read_sdk_variant_from_provider(namer):
    xcode_sdk_variant(
        name = namer("ios_sdk"),
        archs = ["arm64", "x86_64"],
        build_version = "24B8118",
        clangrt_name = "iossim",
        default_compiler = "com.apple.compilers.llvm.clang.1_0",
        device_families = {
            "pad": "2",
            "phone": "1",
        },
        llvm_triple_environment = "simulator",
        llvm_triple_os = "ios",
        llvm_triple_vendor = "apple",
        maximum_supported_os_version = "27.2.99",
        minimum_supported_os_version = "15.0",
        minimum_swift_concurrency_in_os_version = "15.0",
        minimum_swift_in_os_version = "12.2",
        platform_directory_name = "iPhoneSimulator",
        platform_family_name = "iOS",
        platform_name = "iphonesimulator",
        resources_platform_name = "iphonesimulator",
        swift_compatibility_library_in_os_versions = {
            "libswiftCompatibilitySpan.dylib": "26.0",
            "libswift_Concurrency.dylib": "15.0",
        },
        version = "27.2",
        tags = FIXTURE_TAGS,
    )

    _read_sdk_variant_from_provider_test(
        name = "read_sdk_variant_from_provider",
        target_under_test = namer(":ios_sdk"),
    )
    return ["read_sdk_variant_from_provider"]

def _read_sdk_variant_from_provider_test_impl(ctx):
    env = analysistest.begin(ctx)

    sdk = analysistest.target_under_test(env)[XcodeSdkVariantInfo]
    asserts.equals(env, ["arm64", "x86_64"], sdk.archs)
    asserts.equals(env, "24B8118", sdk.build_version)
    asserts.equals(env, "iossim", sdk.clangrt_name)
    asserts.equals(env, "com.apple.compilers.llvm.clang.1_0", sdk.default_compiler)
    asserts.equals(env, {"pad": "2", "phone": "1"}, sdk.device_families)
    asserts.equals(env, "simulator", sdk.llvm_triple_environment)
    asserts.equals(env, "ios", sdk.llvm_triple_os)
    asserts.equals(env, "apple", sdk.llvm_triple_vendor)
    asserts.equals(env, apple_common.dotted_version("27.2.99"), sdk.maximum_supported_os_version)
    asserts.equals(env, apple_common.dotted_version("15.0"), sdk.minimum_supported_os_version)
    asserts.equals(
        env,
        apple_common.dotted_version("15.0"),
        sdk.minimum_swift_concurrency_in_os_version,
    )
    asserts.equals(env, apple_common.dotted_version("12.2"), sdk.minimum_swift_in_os_version)
    asserts.equals(env, "iPhoneSimulator", sdk.platform_directory_name)
    asserts.equals(env, "iOS", sdk.platform_family_name)
    asserts.equals(env, "iphonesimulator", sdk.platform_name)
    asserts.equals(env, "iphonesimulator", sdk.resources_platform_name)
    asserts.equals(
        env,
        {
            "libswiftCompatibilitySpan.dylib": apple_common.dotted_version("26.0"),
            "libswift_Concurrency.dylib": apple_common.dotted_version("15.0"),
        },
        sdk.swift_compatibility_library_in_os_versions,
    )
    asserts.equals(env, "27.2", str(sdk.version))
    asserts.equals(env, apple_common.dotted_version("27.2.0"), sdk.version)

    return analysistest.end(env)

_read_sdk_variant_from_provider_test = analysistest.make(
    _read_sdk_variant_from_provider_test_impl,
)

# ------------------------------------------------------------------------------

def _read_empty_sdk_variant_from_provider(namer):
    xcode_sdk_variant(
        name = namer("empty_sdk"),
        tags = FIXTURE_TAGS,
    )

    _read_empty_sdk_variant_from_provider_test(
        name = "read_empty_sdk_variant_from_provider",
        target_under_test = namer(":empty_sdk"),
    )
    return ["read_empty_sdk_variant_from_provider"]

def _read_empty_sdk_variant_from_provider_test_impl(ctx):
    env = analysistest.begin(ctx)

    sdk = analysistest.target_under_test(env)[XcodeSdkVariantInfo]
    asserts.equals(env, [], sdk.archs)
    asserts.equals(env, "", sdk.default_compiler)
    asserts.equals(env, "", sdk.platform_family_name)
    asserts.equals(env, {}, sdk.swift_compatibility_library_in_os_versions)
    asserts.equals(env, None, sdk.version)

    return analysistest.end(env)

_read_empty_sdk_variant_from_provider_test = analysistest.make(
    _read_empty_sdk_variant_from_provider_test_impl,
)

# ------------------------------------------------------------------------------

def xcode_sdk_variant_test(name):
    make_all_tests(
        name = name,
        tests = [
            _read_sdk_variant_from_provider,
            _read_empty_sdk_variant_from_provider,
        ],
    )
