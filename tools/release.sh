#!/bin/bash
# Checks the Lua, then packs build/release/imguiscale-<version>.zip for a GitHub release:
#   addons/imguiscale/imguiscale.lua, LICENSE, README.md, TECHNICAL.md
# Extracted into an Ashita v4 folder, it lands in addons\imguiscale.
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
lua="$root/addon/imguiscale/imguiscale.lua"
ver="$(sed -n "s/^addon.version *= *'\([^']*\)'.*/\1/p" "$lua")"
[ -n "$ver" ] || { echo "no addon.version in $lua"; exit 1; }
luajit -e "assert(loadfile([[$lua]]))"
mkdir -p "$root/build/release"
python3 - "$root" "$ver" <<'EOF'
import sys, zipfile
root, ver = sys.argv[1:]
with zipfile.ZipFile(f'{root}/build/release/imguiscale-{ver}.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for src, name in (('addon/imguiscale/imguiscale.lua', 'imguiscale.lua'), ('LICENSE', 'LICENSE'), ('README.md', 'README.md'), ('TECHNICAL.md', 'TECHNICAL.md')):
        z.write(f'{root}/{src}', f'addons/imguiscale/{name}')
EOF
echo "packed build/release/imguiscale-$ver.zip"
