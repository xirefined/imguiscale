#!/bin/bash
# imguiscale's releases (docs: CONTRIBUTING.md, "Releases"). Versions: a release is three numbers (1.5.0), a build
# between releases four (1.5.0.1); tools/version.py reads and sets them.
#
#   tools/release.sh release [--minor | --major | --version X]
#       Makes release X (by default the next patch; --minor 1.6.0, --major 2.0.0) from a clean tree: stops if
#       CHANGELOG.md's "## Unreleased" is missing or empty, renames it "## X (date)", sets X in the addon's entry, runs
#       the checks below, commits "X: release" and tags vX (annotated). Nothing is pushed. Commits as whoever the git
#       identity says (GIT_AUTHOR_NAME and the rest, when set).
#   tools/release.sh
#       Packs the release that is checked out as build/release/imguiscale-<version>.zip (refused for a build, or with
#       lines under "## Unreleased"): addons/imguiscale/ imguiscale.lua, xiupdate.lua, xireport.lua, LICENSE,
#       README.md, TECHNICAL.md, CHANGELOG.md. Extracted into an Ashita v4 folder, it lands in addons\imguiscale.
#       Also writes build/release/notes.md, the release's CHANGELOG section.
#   tools/release.sh check
#       Only the checks: the Lua's syntax, the tests (tests/*.lua, tools/test_version.py).
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
# python3, else python (on Windows python3 can be the Store's stub, which runs nothing).
py=; for p in python3 python; do "$p" -c '' 2>/dev/null && { py=$p; break; }; done
[ -n "$py" ] || { echo "no Python (tools/version.py, the zip)"; exit 1; }
ver() { "$py" "$root/tools/version.py" "$@"; }
entry=addon/imguiscale/imguiscale.lua

checks() {
    local lj
    ver current >/dev/null || return 1
    # LuaJIT from the PATH, else in WSL (as install.ps1 does), run from the folder so the paths need no translating.
    if command -v luajit >/dev/null; then lj=(luajit); elif command -v wsl >/dev/null; then lj=(wsl -e luajit);
    else echo "no LuaJIT to check the Lua: install luajit, or WSL with luajit in it"; return 1; fi
    for f in "$root"/addon/imguiscale/*.lua; do
        (cd "$(dirname "$f")" && "${lj[@]}" -e "assert(loadfile([[$(basename "$f")]]))") || { echo "syntax error in $f"; return 1; }
    done
    for t in test_imguiscale test_xireport lua51_check; do
        (cd "$root/tests" && "${lj[@]}" $t.lua >/dev/null) || { echo "tests failed (tests/$t.lua)"; return 1; }
    done
    "$py" "$root/tools/test_version.py" >/dev/null || { echo "tests failed (tools/test_version.py)"; return 1; }
}

case "${1:-}" in
check)
    checks || exit 1; echo "checks pass ($(ver current))"; exit 0 ;;
release)
    shift
    cd "$root"
    [ -z "$(git status --porcelain)" ] || { echo "the working tree has changes: commit or drop them first"; exit 1; }
    x="$(ver release "$@")"
    if ! checks; then git checkout -- CHANGELOG.md "$entry"; exit 1; fi
    git add CHANGELOG.md "$entry"
    git commit -q -m "$x: release"
    git tag -a "v$x" -m "imguiscale $x"
    echo "released $x: commit $(git rev-parse --short HEAD), tag v$x (local; nothing pushed)"
    exit 0 ;;
"") ;;
*)
    sed -n '2,17p' "$0"; exit 1 ;;
esac

why="$(ver packable)" || { echo "not packed: $why"; exit 1; }
v="$(ver current)"
checks || exit 1
mkdir -p "$root/build/release"
"$py" - "$root" "$v" <<'EOF'
import sys, zipfile
root, ver = sys.argv[1:]
files = [(f'addon/imguiscale/{f}', f) for f in ('imguiscale.lua', 'xiupdate.lua', 'xireport.lua')]
files += [(f, f) for f in ('LICENSE', 'README.md', 'TECHNICAL.md', 'CHANGELOG.md')]
with zipfile.ZipFile(f'{root}/build/release/imguiscale-{ver}.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for src, name in files:
        z.write(f'{root}/{src}', f'addons/imguiscale/{name}')
EOF
ver notes > "$root/build/release/notes.md"
echo "packed build/release/imguiscale-$v.zip (notes: build/release/notes.md)"
