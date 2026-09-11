#!/usr/bin/env bash
#
# Installs the toolchain and Wally packages, then regenerates the sourcemap and
# the package type exports.
#
# Run this after cloning, and again whenever you add or change a Wally package.

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

if ! command -v rokit >/dev/null; then
  echo "rokit is not on PATH. Install it from https://github.com/rojo-rbx/rokit" >&2
  exit 1
fi

# Fetches the versions pinned in rokit.toml. Skipping this leaves the shims in
# ~/.rokit/bin pointing at tools that were never downloaded, and every call to
# them fails with "No such file or directory (os error 2)".
echo "==> Installing toolchain"
rokit install

echo "==> Installing Wally packages"
wally install

echo "==> Generating sourcemap"
rojo sourcemap default.project.json --output sourcemap.json

# wally-package-types exits 0 even when it cannot read the sourcemap, so a
# failed rojo step would otherwise pass silently and leave the exports stale.
if [[ ! -f sourcemap.json ]]; then
  echo "rojo did not produce sourcemap.json" >&2
  exit 1
fi

echo "==> Writing package type exports"
wally-package-types --sourcemap sourcemap.json Packages/

echo "==> Done"
