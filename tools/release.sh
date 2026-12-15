#!/bin/bash
# Packs imguiscale's release, as made by the "prepare release" workflow (CONTRIBUTING.md, "Releases"), as
# build/release/imguiscale-<version>.zip: addons/imguiscale/ imguiscale.lua, xiupdate.lua, xireport.lua, LICENSE,
# README.md, TECHNICAL.md, CHANGELOG.md, docs/ai.md. Extracted into an Ashita v4 folder, it lands in addons\imguiscale. Refused
# unless the checkout is a release as made (tools/xiver.py packable: nothing waiting in changes/, the changelog's
# newest section the version). Also writes build/release/notes.md, the release's CHANGELOG section. The Lua's syntax
# and the tests are checked first.
#   bash tools/release.sh
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
# python3, else python (on Windows python3 can be the Store's stub, which runs nothing).
py=; for p in python3 python; do "$p" -c '' 2>/dev/null && { py=$p; break; }; done
[ -n "$py" ] || { echo "no Python (tools/xiver.py, the zip)"; exit 1; }
ver() { "$py" "$root/tools/xiver.py" "$@"; }

checks() {
    local lj
    # LuaJIT from the PATH, else in WSL (as install.ps1 does), run from the folder so the paths need no translating.
    if command -v luajit >/dev/null; then lj=(luajit); elif command -v wsl >/dev/null; then lj=(wsl -e luajit);
    else echo "no LuaJIT to check the Lua: install luajit, or WSL with luajit in it"; return 1; fi
    for f in "$root"/addon/imguiscale/*.lua; do
        (cd "$(dirname "$f")" && "${lj[@]}" -e "assert(loadfile([[$(basename "$f")]]))") || { echo "syntax error in $f"; return 1; }
    done
    for t in test_imguiscale test_xireport lua51_check; do
        (cd "$root/tests" && "${lj[@]}" $t.lua >/dev/null) || { echo "tests failed (tests/$t.lua)"; return 1; }
    done
}

[ -z "${1:-}" ] || { sed -n '2,8p' "$0"; exit 1; }
ver packable || exit 1
v="$(ver current)"
checks || exit 1
mkdir -p "$root/build/release"
"$py" - "$root" "$v" <<'EOF'
import sys, zipfile
root, ver = sys.argv[1:]
files = [(f'addon/imguiscale/{f}', f) for f in ('imguiscale.lua', 'xiupdate.lua', 'xireport.lua')]
files += [(f, f) for f in ('LICENSE', 'README.md', 'TECHNICAL.md', 'CHANGELOG.md', 'docs/ai.md')]
with zipfile.ZipFile(f'{root}/build/release/imguiscale-{ver}.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for src, name in files:
        z.write(f'{root}/{src}', f'addons/imguiscale/{name}')
EOF
ver notes > "$root/build/release/notes.md"
echo "packed build/release/imguiscale-$v.zip (notes: build/release/notes.md)"
