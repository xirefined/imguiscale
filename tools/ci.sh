#!/bin/bash
# What can be checked without the game, on Linux or in WSL (luajit, python3): the Lua parses and its tests pass, and
# nothing that must not be shared was added. .github/workflows/checks.yml runs it on every push and pull request, and
# "prepare release" on the release it makes.
#   bash tools/ci.sh
set -e
cd "$(dirname "$0")/.."
step() { echo "== $1"; }
step 'Lua tests'; bash tests/run.sh
step 'The docs agree with the repo'; python3 -I tools/docscheck.py
step 'Nothing that must not be shared'
bad=$(git ls-files | grep -iE '\.(tex|bin|dat|dll|exe|npz|bmp|log|ttf|otf|ttc)$' || true)
if [ -n "$bad" ]; then echo "$bad"; exit 1; fi
echo "ci: every check passed"
