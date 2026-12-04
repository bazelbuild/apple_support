#!/bin/bash
# -*- coding: utf-8 -*-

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

# Unit tests for libtool.

# --- begin runfiles.bash initialization ---
# Copy-pasted from Bazel's Bash runfiles library (tools/bash/runfiles/runfiles.bash).
set -euo pipefail
if [[ ! -d "${RUNFILES_DIR:-/dev/null}" && ! -f "${RUNFILES_MANIFEST_FILE:-/dev/null}" ]]; then
  if [[ -f "$0.runfiles_manifest" ]]; then
    export RUNFILES_MANIFEST_FILE="$0.runfiles_manifest"
  elif [[ -f "$0.runfiles/MANIFEST" ]]; then
    export RUNFILES_MANIFEST_FILE="$0.runfiles/MANIFEST"
  elif [[ -f "$0.runfiles/bazel_tools/tools/bash/runfiles/runfiles.bash" ]]; then
    export RUNFILES_DIR="$0.runfiles"
  fi
fi
if [[ -f "${RUNFILES_DIR:-/dev/null}/bazel_tools/tools/bash/runfiles/runfiles.bash" ]]; then
  source "${RUNFILES_DIR}/bazel_tools/tools/bash/runfiles/runfiles.bash"
elif [[ -f "${RUNFILES_MANIFEST_FILE:-/dev/null}" ]]; then
  source "$(grep -m1 "^bazel_tools/tools/bash/runfiles/runfiles.bash " \
            "$RUNFILES_MANIFEST_FILE" | cut -d ' ' -f 2-)"
else
  echo >&2 "ERROR: cannot find @bazel_tools//tools/bash/runfiles:runfiles.bash"
  exit 1
fi
# --- end runfiles.bash initialization ---


# Load test environment
source "$(rlocation "apple_support/test/shell/unittest.bash")" \
  || { echo "unittest.bash not found!" >&2; exit 1; }
LIBTOOL=$(rlocation "apple_support/crosstool/apple-support-ar-wrapper")


# This env var tells libtool to log its command instead of running.
export __LIBTOOL_LOG_ONLY=1

function assert_command() {
  local expected=$1
  assert_equals "${expected}" "$(cat "${TEST_log}")"
}

function assert_archive_members() {
  local archive=$1
  shift
  # Apple ar also lists the symbol table.
  local members
  members=$(/usr/bin/xcrun ar t "${archive}" | sed -E '/^__\.SYMDEF(_64)?( SORTED)?$/d') || fail "list ${archive}"
  assert_equals "$(printf '%s\n' "$@")" "${members}"
}

function compile_function() {
  local name=$1
  local object=$2
  mkdir -p "$(dirname "${object}")"
  printf 'int %s(void) { return 0; }\n' "${name}" |
      /usr/bin/xcrun clang -x c -c - -o "${object}" || fail "compile ${object}"
}

function test_libtool_args() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" -D -no_warning_for_no_symbols -static -o output.a a.o b.o \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -D -no_warning_for_no_symbols -static -o output.a a.o b.o"
}

function test_ar_args() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs output.a a.o b.o \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a a.o b.o"
}

function test_ar_args_in_params_file() {
  params=$(mktemp)
  {
    echo "crs"
    echo "output.a"
    echo "a.o"
    echo "b.o"
  } > "${params}"

  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" "@${params}" \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a a.o b.o"
}

function test_ar_args_with_input_params_file() {
  params=$(mktemp)
  {
    echo "a.o"
    echo "b.o"
  } > "${params}"

  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs output.a "@${params}" \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a a.o b.o"
}

function test_ar_args_require_output_archive() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs \
      >"${TEST_log}" 2>&1 && fail "libtool succeeded";
  expect_log "expected output archive after ar flags 'crs'"
}

function test_libtool_args_with_archive_in_input_params_file() {
  local params="${TEST_TMPDIR}/inputs.params"
  printf '%s\n' a.o dep.a > "${params}"

  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" -static -o output.a "@${params}" \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -o output.a dep.a a.o"
}

function test_ar_args_with_archive_in_input_params_file() {
  local params="${TEST_TMPDIR}/inputs.params"
  printf '%s\n' a.o dep.a > "${params}"

  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs output.a "@${params}" \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a dep.a a.o"
}

function test_ar_args_with_nested_params_files() {
  local inputs="${TEST_TMPDIR}/inputs.params"
  local params="${TEST_TMPDIR}/archive.params"
  printf '%s\n' a.o dep.a > "${inputs}"
  printf '%s\n' output.a "@${inputs}" > "${params}"

  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs "@${params}" \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a dep.a a.o"
}

function test_ar_args_require_archive_extension() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs output.o input.o \
      >"${TEST_log}" 2>&1 && fail "libtool succeeded";
  expect_log "expected output archive after ar flags 'crs', got 'output.o'"
}

function test_ar_args_require_input_file() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crs output.a \
      >"${TEST_log}" 2>&1 && fail "libtool succeeded";
  expect_log "expected at least one input file after output archive 'output.a'"
}

function test_ar_args_rust() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" cq output.a a.o b.o \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a a.o b.o"
}

function test_deterministic_ar_args() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" crsD output.a a.o b.o \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a a.o b.o"
}

function test_reordered_ar_args() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" rcs output.a a.o b.o \
      >"${TEST_log}" || fail "libtool failed";
  assert_command "/usr/bin/xcrun libtool -static -D -o output.a a.o b.o"
}

function test_ar_args_reject_unsupported_flags() {
  env DEVELOPER_DIR=developer SDKROOT=sdk \
      "${LIBTOOL}" ctx output.a a.o b.o \
      >"${TEST_log}" 2>&1 && fail "libtool succeeded";
  expect_log "unsupported ar flags 'ctx'"
}

function test_ar_rejects_append_and_replace() {
  local flags
  for flags in qr rq crsqD; do
    env DEVELOPER_DIR=developer SDKROOT=sdk \
        "${LIBTOOL}" "${flags}" output.a a.o \
        >"${TEST_log}" 2>&1 && fail "accepted conflicting flags '${flags}'"
    expect_log "ar operations 'q' and 'r' are mutually exclusive"
  done
}

function test_ar_toc_only_existing_archive() {
  archive="${TEST_TMPDIR}/existing.a"
  touch "${archive}"
  "${LIBTOOL}" s "${archive}" \
    >"${TEST_log}" || fail "libtool failed";
  assert_command ""
}

function test_ar_toc_only_requires_existing_archive() {
  archive="${TEST_TMPDIR}/missing.a"
  "${LIBTOOL}" s "${archive}" \
    >"${TEST_log}" 2>&1 && fail "libtool succeeded";
  expect_log "archive file '${archive}' does not exist"
}

function test_ar_append_preserves_previous_batches() (
  unset __LIBTOOL_LOG_ONLY
  local first="${TEST_TMPDIR}/first.o"
  local second="${TEST_TMPDIR}/second.o"

  printf 'int first(void) { return 1; }\n' |
      /usr/bin/xcrun clang -x c -c - -o "${first}" || fail "compile first"
  printf 'int second(void) { return 2; }\n' |
      /usr/bin/xcrun clang -x c -c - -o "${second}" || fail "compile second"

  local flags
  for flags in cq cqD; do
    local archive="${TEST_TMPDIR}/batched-${flags}.a"
    local binary="${TEST_TMPDIR}/batched-${flags}"
    "${LIBTOOL}" "${flags}" "${archive}" "${first}" || fail "create archive (${flags})"
    "${LIBTOOL}" "${flags}" "${archive}" "${second}" || fail "append archive (${flags})"
    "${LIBTOOL}" s "${archive}" || fail "index archive (${flags})"
    printf 'int first(void); int second(void); int main(void) { return first() + second() != 3; }\n' |
        /usr/bin/xcrun clang -x c - -x none "${archive}" -o "${binary}" ||
        fail "link both batches (${flags})"
    "${binary}" || fail "run both batches (${flags})"
  done
)

function test_ar_replace_preserves_previous_members() (
  unset __LIBTOOL_LOG_ONLY
  local first="${TEST_TMPDIR}/first.o"
  local second="${TEST_TMPDIR}/second.o"
  compile_function first "${first}"
  compile_function second "${second}"

  local flags
  for flags in r cr crs crD; do
    local archive="${TEST_TMPDIR}/replace-${flags}.a"
    "${LIBTOOL}" "${flags}" "${archive}" "${first}" || fail "create archive (${flags})"
    "${LIBTOOL}" "${flags}" "${archive}" "${second}" || fail "update archive (${flags})"
    assert_archive_members "${archive}" first.o second.o
  done
)

function test_ar_replace_updates_members_by_name() (
  unset __LIBTOOL_LOG_ONLY
  cd "${TEST_TMPDIR}"
  compile_function old old/middle.o
  compile_function replacement "new objects/middle.o"
  compile_function first "z first.o"
  compile_function last "a last.o"
  compile_function added added.o
  compile_function another 'back\slash.o'

  local archive=replace.a
  "${LIBTOOL}" cr "${archive}" "z first.o" old/middle.o "a last.o" || fail "create archive"
  # Bazel escapes spaces and backslashes in GCC-style response files.
  printf '%s\n' 'back\\slash.o' 'new\ objects/middle.o' added.o > update.params
  "${LIBTOOL}" cr "${archive}" @update.params || fail "update archive"
  assert_archive_members "${archive}" "z first.o" middle.o "a last.o" 'back\slash.o' added.o
  /usr/bin/xcrun nm -gjU "${archive}" >"${TEST_log}" || fail "read archive symbols"
  expect_log '^_replacement$'
  expect_not_log '^_old$'
)

function test_ar_replace_rejects_duplicate_archive_members() (
  unset __LIBTOOL_LOG_ONLY
  cd "${TEST_TMPDIR}"
  compile_function first first/shared.o
  compile_function second second/shared.o
  compile_function added added.o
  "${LIBTOOL}" cq duplicates.a first/shared.o second/shared.o || fail "create archive"
  assert_archive_members duplicates.a shared.o shared.o
  cp duplicates.a original.a

  "${LIBTOOL}" r duplicates.a added.o >"${TEST_log}" 2>&1 && fail "accepted duplicate members"
  expect_log "duplicate archive member 'shared\.o'"
  cmp original.a duplicates.a || fail "modified archive after rejecting duplicates"
)

function test_ar_replace_requires_valid_archive() (
  unset __LIBTOOL_LOG_ONLY
  local archive="${TEST_TMPDIR}/invalid.a"
  echo "not an archive" > "${archive}"

  "${LIBTOOL}" cr "${archive}" a.o \
    >"${TEST_log}" 2>&1 && fail "libtool succeeded";
  expect_log "cannot update archive '${archive}'"
)

run_suite "libtool tests"
