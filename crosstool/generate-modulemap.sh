#!/bin/bash

set -euo pipefail

cd "${DEVELOPER_DIR:-/Library/Developer/CommandLineTools}"

echo 'module "crosstool" [system] {'

find . -type f \( -name "*.h" -o -name "*.def" -o -path "*/c++/*" \) \
  | LANG=C sort -u | LC_ALL=C sed 's|.*|  textual header "&"|'

echo "}"
