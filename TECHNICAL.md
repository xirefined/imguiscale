# imguiscale: technical details

How it scales, and how to build and release it. For installing and using imguiscale, see the [README](README.md).

## How it scales

Fonts are scaled through ImGui's `FontScaleDpi`, spacing and sizes through `ScaleAllSizes` when Ashita exposes it
(otherwise only the text scales; `/imguiscale` says so). Each change scales the sizes by the ratio to the scale
applied before, so setting a new scale never compounds. Unloading the addon puts both back. The scale is saved with
Ashita's settings library (`config\addons\imguiscale\<character>\settings.lua`).

It was uiscale, a local addon, until 1.1; uiscale's saved settings carry over by copying `config\addons\uiscale` to
`config\addons\imguiscale`.

## Build and install from source

```
.\tools\install.ps1 [-Ashita <ashita folder>]
```

Checks the Lua (LuaJIT, in WSL) and copies it to `addons\imguiscale`. The Ashita folder defaults to
`IMGUISCALE_ASHITA`, from the environment or from `local.env` beside the README (not committed), one line:
`IMGUISCALE_ASHITA=<folder>`.

## Release

```
bash tools/release.sh
```

Packs `build/release/imguiscale-<version>.zip` (`addons/imguiscale/`: the addon, `LICENSE`, the README), the file
to attach to a GitHub release tagged `v<version>`.
