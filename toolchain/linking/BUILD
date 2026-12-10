load("@rules_cc//cc/toolchains:args.bzl", "cc_args")
load("@rules_cc//cc/toolchains:feature.bzl", "cc_feature")
load("@rules_cc//cc/toolchains:nested_args.bzl", "cc_nested_args")

# TODO: Remove these Apple-specific targets and use the rules_cc feature once we drop 8.x
cc_feature(
    name = "feature",
    args = [":libraries_to_link"],
    overrides = "@rules_cc//cc/toolchains/features/legacy:libraries_to_link",
    visibility = ["//toolchain:__pkg__"],
)

cc_args(
    name = "libraries_to_link",
    actions = ["@rules_cc//cc/toolchains/actions:link_actions"],
    nested = [
        ":thinlto_param_file",
        ":libraries_to_link_args",
    ],
)

cc_nested_args(
    name = "thinlto_param_file",
    args = ["-Wl,@{param_file}"],
    format = {"param_file": "@rules_cc//cc/toolchains/variables:thinlto_param_file"},
    requires_not_none = "@rules_cc//cc/toolchains/variables:thinlto_param_file",
)

cc_nested_args(
    name = "libraries_to_link_args",
    nested = [":iterate_over_libraries_to_link"],
    requires_not_none = "@rules_cc//cc/toolchains/variables:libraries_to_link",
)

cc_nested_args(
    name = "iterate_over_libraries_to_link",
    iterate_over = "@rules_cc//cc/toolchains/variables:libraries_to_link",
    nested = [":single_library_args"],
)

cc_nested_args(
    name = "single_library_args",
    nested = [
        ":optional_object_file_group",
        ":optional_object_file",
        ":optional_interface_library",
        ":optional_static_library",
        ":optional_dynamic_library",
        ":apple_optional_versioned_dynamic_library",
    ],
)

alias(
    name = "optional_object_file_group",
    actual = ":apple_optional_object_file_group",
)

cc_nested_args(
    name = "apple_optional_object_file_group",
    iterate_over = "@rules_cc//cc/toolchains/variables:libraries_to_link.object_files",
    nested = [":optional_object_file_group_maybe_force_load"],
    requires_equal = "@rules_cc//cc/toolchains/variables:libraries_to_link.type",
    requires_equal_value = "object_file_group",
)

cc_nested_args(
    name = "optional_object_file_group_maybe_force_load",
    nested = [
        ":optional_object_file_group_maybe_force_load_force_load_library",
        ":optional_object_file_group_maybe_force_load_no_force_load_library",
    ],
)

cc_nested_args(
    name = "optional_object_file_group_maybe_force_load_force_load_library",
    args = ["-Wl,-force_load,{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.object_files"},
    requires_true = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

cc_nested_args(
    name = "optional_object_file_group_maybe_force_load_no_force_load_library",
    args = ["{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.object_files"},
    requires_false = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

alias(
    name = "optional_object_file",
    actual = ":apple_optional_object_file",
)

cc_nested_args(
    name = "apple_optional_object_file",
    nested = [":optional_object_file_maybe_force_load"],
    requires_equal = "@rules_cc//cc/toolchains/variables:libraries_to_link.type",
    requires_equal_value = "object_file",
)

cc_nested_args(
    name = "optional_object_file_maybe_force_load",
    nested = [
        ":optional_object_file_maybe_force_load_force_load_library",
        ":optional_object_file_maybe_force_load_no_force_load_library",
    ],
)

cc_nested_args(
    name = "optional_object_file_maybe_force_load_force_load_library",
    args = ["-Wl,-force_load,{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_true = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

cc_nested_args(
    name = "optional_object_file_maybe_force_load_no_force_load_library",
    args = ["{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_false = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

alias(
    name = "optional_interface_library",
    actual = ":apple_optional_interface_library",
)

cc_nested_args(
    name = "apple_optional_interface_library",
    nested = [":optional_interface_library_maybe_force_load"],
    requires_equal = "@rules_cc//cc/toolchains/variables:libraries_to_link.type",
    requires_equal_value = "interface_library",
)

cc_nested_args(
    name = "optional_interface_library_maybe_force_load",
    nested = [
        ":optional_interface_library_maybe_force_load_force_load_library",
        ":optional_interface_library_maybe_force_load_no_force_load_library",
    ],
)

cc_nested_args(
    name = "optional_interface_library_maybe_force_load_force_load_library",
    args = ["-Wl,-force_load,{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_true = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

cc_nested_args(
    name = "optional_interface_library_maybe_force_load_no_force_load_library",
    args = ["{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_false = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

alias(
    name = "optional_static_library",
    actual = ":apple_optional_static_library",
)

cc_nested_args(
    name = "apple_optional_static_library",
    nested = [":optional_static_library_maybe_force_load"],
    requires_equal = "@rules_cc//cc/toolchains/variables:libraries_to_link.type",
    requires_equal_value = "static_library",
)

cc_nested_args(
    name = "optional_static_library_maybe_force_load",
    nested = [
        ":optional_static_library_maybe_force_load_force_load_library",
        ":optional_static_library_maybe_force_load_no_force_load_library",
    ],
)

cc_nested_args(
    name = "optional_static_library_maybe_force_load_force_load_library",
    args = ["-Wl,-force_load,{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_true = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

cc_nested_args(
    name = "optional_static_library_maybe_force_load_no_force_load_library",
    args = ["{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_false = "@rules_cc//cc/toolchains/variables:libraries_to_link.is_whole_archive",
)

cc_nested_args(
    name = "optional_dynamic_library",
    args = ["-l{library}"],
    format = {"library": "@rules_cc//cc/toolchains/variables:libraries_to_link.name"},
    requires_equal = "@rules_cc//cc/toolchains/variables:libraries_to_link.type",
    requires_equal_value = "dynamic_library",
)

cc_nested_args(
    name = "apple_optional_versioned_dynamic_library",
    args = ["{library_path}"],
    format = {"library_path": "@rules_cc//cc/toolchains/variables:libraries_to_link.path"},
    requires_equal = "@rules_cc//cc/toolchains/variables:libraries_to_link.type",
    requires_equal_value = "versioned_dynamic_library",
)
