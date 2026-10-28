# imguiscale

Scales Ashita v4's ImGui windows (their fonts, spacing and sizes) for high-DPI screens. Ashita draws its windows at
1x, so on a 4K screen at 300% Windows scaling every addon window and the Ashita overlay come out a fraction of the
size of everything else. imguiscale scales them all by one factor, saved per character.

## Install

Needs [Ashita v4](https://www.ashitaxi.com/).

1. Download `imguiscale-<version>.zip` from the [releases](https://github.com/petreman/imguiscale/releases).
2. Extract it into your Ashita folder (the one with `addons` and `scripts` in it): it lands in `addons\imguiscale`.
3. In game, `/addon load imguiscale`, or put that line in `scripts\<your script>.txt` to load it at start-up.

## Commands

| Command | Effect |
|---|---|
| `/imguiscale` | Shows the current scale |
| `/imguiscale <n>` | Sets the scale, 0.5 to 6 (default 2.5), saved per character |

Fonts are scaled through ImGui's `FontScaleDpi`, spacing and sizes through `ScaleAllSizes` when Ashita exposes it
(otherwise only the text scales; `/imguiscale` says so). Unloading the addon puts both back.

## Build and install from source

```
.\tools\install.ps1 [-Ashita <ashita folder>]
```

Checks the Lua (LuaJIT, in WSL) and copies it to `addons\imguiscale`. The Ashita folder defaults to
`IMGUISCALE_ASHITA`, from the environment or from `local.env` beside the README (not committed), one line:
`IMGUISCALE_ASHITA=<folder>`.

```
bash tools/release.sh
```

Packs `build/release/imguiscale-<version>.zip` (`addons/imguiscale/`: the addon, `LICENSE`, this README), the file
to attach to a GitHub release tagged `v<version>`.

## Licence

MIT (`LICENSE`).
