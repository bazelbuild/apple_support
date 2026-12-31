"""Test that the module map of the Xcode headers is not made for each target platform."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("//test:test_helpers.bzl", "find_action")

def _modulemap_config_test_impl(ctx):
    env = analysistest.begin(ctx)
    action = find_action(env, "CppCompile")
    if not action:
        return analysistest.end(env)

    modulemaps = [
        file
        for file in action.inputs.to_list()
        if file.basename == "layering_check.modulemap"
    ]
    asserts.equals(env, 1, len(modulemaps))
    for modulemap in modulemaps:
        asserts.false(
            env,
            modulemap.path.startswith(analysistest.target_bin_dir_path(env) + "/"),
            "{} is in the target configuration".format(modulemap.path),
        )

    return analysistest.end(env)

modulemap_config_test = analysistest.make(_modulemap_config_test_impl)
