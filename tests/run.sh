#!/bin/bash
# The Lua tests and a syntax check of every addon file (Linux and WSL: needs luajit)
cd "$(dirname "$0")/.."
fail=0
for f in $(git ls-files 'addon/*.lua'); do luajit -e "assert(loadfile([[$f]]))" || fail=1; done
cd tests && luajit test_xireport.lua || fail=1
luajit test_imguiscale.lua || fail=1
luajit lua51_check.lua || fail=1
exit $fail
