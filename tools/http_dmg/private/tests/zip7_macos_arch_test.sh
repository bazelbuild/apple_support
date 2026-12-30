#!/bin/bash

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

# Usage: zip7_macos_arch_test.sh <binary> <arch> [<binary> <arch>]...
# Checks that each Mach-O binary contains code for its architecture.

set -euo pipefail

fail() {
  echo "FAILURE: $1" >&2
  exit 1
}

# Prints `count` bytes of `file` from `offset` as one hex string.
hex() {
  od -An -v -tx1 -j "$2" -N "$3" "$1" | tr -d ' \n'
}

cpu_name() {
  case "$1" in
    01000007) echo "x86_64" ;;
    0100000c) echo "arm64" ;;
    *) echo "cputype_$1" ;;
  esac
}

# Prints the architecture of each slice of a thin or universal Mach-O binary.
archs() {
  local binary="$1"
  local magic
  magic=$(hex "$binary" 0 4)
  case "$magic" in
    cffaedfe)
      local cputype
      cputype=$(hex "$binary" 4 4)
      cpu_name "${cputype:6:2}${cputype:4:2}${cputype:2:2}${cputype:0:2}"
      ;;
    cafebabe | cafebabf)
      local entry_size=20
      if [[ "$magic" == "cafebabf" ]]; then
        entry_size=32
      fi
      local count
      count=$((16#$(hex "$binary" 4 4)))
      local i
      for ((i = 0; i < count; i++)); do
        cpu_name "$(hex "$binary" $((8 + i * entry_size)) 4)"
      done
      ;;
    *)
      echo "not_macho_$magic"
      ;;
  esac
}

if (($# == 0 || $# % 2 != 0)); then
  fail "expected <binary> <arch> pairs, got $# arguments"
fi

while (($#)); do
  binary="$1"
  expected="$2"
  shift 2
  found=$(archs "$binary")
  if ! grep -qx "$expected" <<<"$found"; then
    fail "$binary contains [$(paste -sd ' ' - <<<"$found")], expected $expected"
  fi
done
