# Checks imguiscale's Lua (in WSL, LuaJIT) and copies the addon into Ashita's addons\imguiscale. Loading it is your
# step: /addon load imguiscale
#   .\tools\install.ps1 [-Ashita <ashita folder>]
# The Ashita folder defaults to IMGUISCALE_ASHITA, from the environment or local.env (not committed).
param([string]$Ashita = $env:IMGUISCALE_ASHITA)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$local = Join-Path $root 'local.env'
if (-not $Ashita -and (Test-Path $local)) {
    $m = Select-String -Path $local -Pattern '^IMGUISCALE_ASHITA=(.+)$'
    if ($m) { $Ashita = $m.Matches[0].Groups[1].Value.Trim() }
}
if (-not $Ashita) { throw 'no Ashita folder: pass -Ashita <folder>, or set IMGUISCALE_ASHITA (in local.env or the environment)' }
$lua = "$root\addon\imguiscale\imguiscale.lua"
$version = (Select-String -Path $lua -Pattern "addon.version\s*=\s*'([^']+)'").Matches[0].Groups[1].Value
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
} finally { Pop-Location }
$dest = Join-Path $Ashita 'addons\imguiscale'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item $lua, "$root\addon\imguiscale\xiupdate.lua", "$root\addon\imguiscale\xireport.lua" $dest -Force
"imguiscale $version installed in $dest"
