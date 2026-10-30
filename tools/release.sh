#!/bin/bash
# Checks the Lua, then packs build/release/imguiscale-<version>.zip for a GitHub release:
#   addons/imguiscale/imguiscale.lua, xiupdate.lua, xireport.lua, LICENSE, README.md, TECHNICAL.md, CHANGELOG.md
# Extracted into an Ashita v4 folder, it lands in addons\imguiscale.
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
lua="$root/addon/imguiscale/imguiscale.lua"
ver="$(sed -n "s/^addon.version *= *'\([^']*\)'.*/\1/p" "$lua")"
[ -n "$ver" ] || { echo "no addon.version in $lua"; exit 1; }
# LuaJIT from the PATH, else in WSL (as install.ps1 does), run from the addon's folder so the path needs no translating.
if command -v luajit >/dev/null; then lj=(luajit); elif command -v wsl >/dev/null; then lj=(wsl -e luajit);
else echo "no LuaJIT to check the Lua: install luajit, or WSL with luajit in it"; exit 1; fi
for f in imguiscale.lua xiupdate.lua xireport.lua; do
    (cd "$(dirname "$lua")" && "${lj[@]}" -e "assert(loadfile([[$f]]))") || { echo "syntax error in $f"; exit 1; }
done
(cd "$root/tests" && "${lj[@]}" test_xireport.lua) || { echo "report test failed (tests/test_xireport.lua)"; exit 1; }
mkdir -p "$root/build/release"
# python3, else python (on Windows python3 can be the Store's stub, which runs nothing).
py=; for p in python3 python; do "$p" -c '' 2>/dev/null && { py=$p; break; }; done
[ -n "$py" ] || { echo "no Python to pack the zip"; exit 1; }
"$py" - "$root" "$ver" <<'EOF'
import sys, zipfile
root, ver = sys.argv[1:]
with zipfile.ZipFile(f'{root}/build/release/imguiscale-{ver}.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for src, name in (('addon/imguiscale/imguiscale.lua', 'imguiscale.lua'), ('addon/imguiscale/xiupdate.lua', 'xiupdate.lua'), ('addon/imguiscale/xireport.lua', 'xireport.lua'),('LICENSE', 'LICENSE'), ('README.md', 'README.md'), ('TECHNICAL.md', 'TECHNICAL.md'), ('CHANGELOG.md', 'CHANGELOG.md')):
        z.write(f'{root}/{src}', f'addons/imguiscale/{name}')
EOF
echo "packed build/release/imguiscale-$ver.zip"
