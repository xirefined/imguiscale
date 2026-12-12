# Checks imguiscale's Lua (in WSL, LuaJIT) and copies the addon into Ashita's addons\imguiscale, the copy of
# imguiscale.lua marked with this checkout's build version. Loading it is your step: /addon load imguiscale
#   .\tools\install.ps1 [-Ashita <ashita folder>] [-Version <version>]
# The Ashita folder defaults to IMGUISCALE_ASHITA, from the environment or local.env (not committed). The version
# defaults to this checkout's build (python tools\xiver.py build: the release, or between releases the release and a
# fourth number from git, 1.5.0.7); the repo's own files keep the release's.
param([string]$Ashita = $env:IMGUISCALE_ASHITA, [string]$Version)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$local = Join-Path $root 'local.env'
if (-not $Ashita -and (Test-Path $local)) {
    $m = Select-String -Path $local -Pattern '^IMGUISCALE_ASHITA=(.+)$'
    if ($m) { $Ashita = $m.Matches[0].Groups[1].Value.Trim() }
}
if (-not $Ashita) { throw 'no Ashita folder: pass -Ashita <folder>, or set IMGUISCALE_ASHITA (in local.env or the environment)' }
$lua = "$root\addon\imguiscale\imguiscale.lua"
$xiver = Join-Path $root 'tools\xiver.py'
if (-not $Version) {
    $Version = "$(python -I $xiver build)".Trim()
    if ($LASTEXITCODE -or -not $Version) { throw 'tools\xiver.py build failed (Python 3 and git needed)' }
}
wsl -e luajit -v | Out-Null
if ($LASTEXITCODE) { throw 'luajit not found in WSL (sudo apt install luajit)' }
Push-Location "$root\addon\imguiscale"
try {
    foreach ($f in 'imguiscale.lua', 'xiupdate.lua', 'xireport.lua') {
        wsl -e luajit -e "assert(loadfile([[$f]]))"
        if ($LASTEXITCODE) { throw "syntax error in $f" }
    }
} finally { Pop-Location }
Push-Location "$root\tests"
try {
    wsl -e luajit test_xireport.lua | Out-Null
    if ($LASTEXITCODE) { throw 'report test failed (tests\test_xireport.lua)' }
    wsl -e luajit test_imguiscale.lua | Out-Null
    if ($LASTEXITCODE) { throw 'addon test failed (tests\test_imguiscale.lua)' }
} finally { Pop-Location }
$dest = Join-Path $Ashita 'addons\imguiscale'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item $lua, "$root\addon\imguiscale\xiupdate.lua", "$root\addon\imguiscale\xireport.lua" $dest -Force
python -I $xiver stamp $Version (Join-Path $dest 'imguiscale.lua')   # (the copy's version: this build's)
if ($LASTEXITCODE) { throw "tools\xiver.py stamp failed" }
"imguiscale $Version installed in $dest"
