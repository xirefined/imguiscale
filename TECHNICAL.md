# imguiscale: technical details

How it scales, and how to build and release it. For installing and using imguiscale, see the [README](README.md).

## How it scales

Fonts are scaled through ImGui's `FontScaleDpi` (`FontGlobalScale` on an ImGui older than 1.92), spacing and sizes
through `ScaleAllSizes` when Ashita exposes it (otherwise only the text scales; `/imguiscale` says so).
`ScaleAllSizes` rounds each size down to whole pixels, so scaling by the ratio to the last scale would wear them down
a little with every change. Instead imguiscale copies every size it touches at load, and each change puts the copy
back and scales it once. Unloading the addon puts both back exactly. (Another addon that changes ImGui sizes after
imguiscale loads, such as imguistyle, is overwritten by the next change of scale.) The scale is saved with
Ashita's settings library (`config\addons\imguiscale\<character>\settings.lua`). There is one for each screen size (`scales`, by ImGui's
display size, looked at every frame); on a new one it starts from the nearest in height, in proportion.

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
