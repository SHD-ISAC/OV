#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -eu

# Older sources explicitly select BCH4. Newer sources detect it at boot.
# Both known inputs must produce the same BCH8 / 4 KiB / 256 KiB image.
for file in 100-ap8220-1g-nand.patch 100-ap8220-1g-nand-auto-ecc.patch; do
  patch="${GITHUB_WORKSPACE:?}/Patches/$file"
  [[ -f "$patch" ]] || { echo "ERROR: missing $file" >&2; exit 1; }
  if LC_ALL=C grep -q $'\r' "$patch"; then
    echo "ERROR: $file contains CRLF line endings" >&2
    exit 1
  fi
  if git apply --check "$patch" 2>/dev/null; then
    echo "Applying $file"
    git apply "$patch"
    exit 0
  fi
done
echo "ERROR: unsupported AP8220 NAND layout; refusing to build the 1G image" >&2
exit 1
