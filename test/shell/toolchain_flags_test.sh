#!/bin/bash

set -euo pipefail

script_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_path"/unittest.bash

function test_quoted_copts_reach_the_compiler() {
  (
    unset TEST_TMPDIR
    bazel_cmd aquery --repo_env=$'BAZEL_COPTS=-DAPPLE_SUPPORT_QUOTE="value":-DAPPLE_SUPPORT_CTRL=alpha\fbeta:-DAPPLE_SUPPORT_APOSTROPHE=O\'Brien' --output=textproto \
      'mnemonic("CppCompile", //test/test_data:cc_lib)'
  ) &> "$TEST_log" || fail "Expected C++ action analysis to succeed"
  grep -Fq 'arguments: "-DAPPLE_SUPPORT_QUOTE=\"value\""' "$TEST_log" || fail "Expected the quoted compiler flag"
  grep -Fq 'arguments: "-DAPPLE_SUPPORT_CTRL=alpha\fbeta"' "$TEST_log" || fail "Expected the control character in the compiler flag"
  grep -Fq "arguments: \"-DAPPLE_SUPPORT_APOSTROPHE=O\\'Brien\"" "$TEST_log" || fail "Expected the apostrophe in the compiler flag"
}

function test_quoted_include_directory_reaches_the_toolchain() {
  (
    unset TEST_TMPDIR
    bazel_cmd cquery --repo_env='USER=quote"probe' --output=starlark \
      --starlark:expr='"/Users/quote\"probe/Applications/" in providers(target)["ToolchainInfo"].cc.built_in_include_directories' \
      'kind("cc_toolchain rule", deps(//test/test_data:cc_lib))'
  ) &> "$TEST_log" || fail "Expected C++ toolchain analysis to succeed"
  grep -Fxq 'True' "$TEST_log" || fail "Expected the quoted include directory"
}

function test_save_temps_with_warnings_as_errors() {
  (
    unset TEST_TMPDIR
    bazel_cmd build --save_temps --features=treat_warnings_as_errors \
      --output_groups=+temp_files -- //test/test_data:cc_lib
  ) &> "$TEST_log" || fail "Expected the build to save temporary files with warnings as errors"
  expect_log '/cc_lib\.ii$'
  expect_log '/cc_lib\.s$'
}

function test_generated_objects_are_each_force_loaded() {
  local bazel_bin params actual expected
  (
    unset TEST_TMPDIR
    bazel_cmd build --materialize_param_files //test:linking_source_tree_test
  ) &> "$TEST_log" || fail "Expected the generated-source link to succeed"
  bazel_bin="$(unset TEST_TMPDIR; bazel_cmd info bazel-bin 2>> "$TEST_log")" || fail "Could not locate Bazel's binary output directory"
  params="$bazel_bin/test/linking_source_tree_test-0.params"
  [[ -f "$params" ]] || fail "Expected a linker response file at $params"
  cat "$params" >> "$TEST_log"
  if grep -Eq -- '--start-lib|--end-lib' "$params"; then
    fail "Unexpected archive markers in the linker response file"
  fi

  actual="$(sed -n 's|bazel-out/[^[:space:]]*/test/_objs/linking_source_tree_test/||p' "$params" | LC_ALL=C sort)"
  expected=$'-Wl,-force_load,generated_sources/extra.o\n-Wl,-force_load,generated_sources/main.o'
  assert_equals "$expected" "$actual"
}

run_suite "toolchain flags tests"
