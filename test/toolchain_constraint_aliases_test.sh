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

# Fails if toolchain constraints name an alias such as @platforms//os:macos
# instead of the constraint value it points at. A toolchain() declaration that
# names an alias depends on the configuration.

set -euo pipefail

status=0
for file in "$@"; do
  if grep -n -E '@platforms//(os:macos|cpu:(arm64|arm))"' "$file"; then
    echo "ERROR: $file names a constraint alias; use os:osx, cpu:aarch64 or cpu:aarch32" >&2
    status=1
  fi
done
exit "$status"
