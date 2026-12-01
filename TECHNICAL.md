# imguiscale: technical details

How it scales, and how to build and release it. For installing and using imguiscale, see the [README](README.md).

## How it scales

Fonts are scaled through ImGui's `FontScaleDpi` (`FontGlobalScale` on an ImGui older than 1.92), spacing and sizes
through `ScaleAllSizes` when Ashita exposes it (otherwise only the text scales; `/imguiscale` says so).
`ScaleAllSizes` rounds each size down to whole pixels, so scaling by the ratio to the last scale would wear them down
a little with every change. Instead imguiscale copies every size it touches at its first frame, and each change puts
the copy back and scales it once. Unloading the addon puts both back exactly.

The style is written only in `d3d_present`, on the thread that draws. Ashita runs an addon's load, unload and
commands (and the settings library's callbacks) on another thread, ImGui isn't made for two threads, and other
addons push style values while they draw their windows: a copy taken then would keep a pushed value as the original,
and a restore then would be undone by their pop. So a command or a load only records the scale, and the next frame
writes it (in `d3d_present` no other addon is in the middle of a window). The unload is the one exception, as no frame
follows it: it writes only if the style was ever changed. (Another addon that changes ImGui sizes after
imguiscale loads, such as imguistyle, is overwritten by the next change of scale.) The scale is saved with
Ashita's settings library (`config\addons\imguiscale\<character>\settings.lua`). There is one for each screen size (`scales`, by ImGui's
display size, looked at every frame); on a new one it starts from the nearest in height, in proportion. With none set
yet, the scale is the system's own for the game window (`GetDpiForWindow` / 96, to a twentieth; Ashita runs
per-monitor DPI aware, so on Windows this is the monitor's own setting), not saved, so it follows the system until a
scale is set. `/imguiscale system` keeps `system` for the screen (and as `scale`) instead of a number: that screen,
and a new one nearest to it, follow the system. While the system is followed, its scale is read at each start and
change of screen, and again every 60 frames (one `GetDpiForWindow`), so another monitor at the same size or a new
system setting is followed. Where there is
none to read (no window yet, Windows older than 10 1607) it is 2.5. Under Wine (found by `wine_get_version` in its
ntdll) the DPI is Wine's own setting (winecfg, Graphics), not the desktop's scaling; Wine's default 96 is taken as
none, so an unconfigured Wine starts at 2.5 as before. Not yet tried under Wine.

## Build and install from source

```
.\tools\install.ps1 [-Ashita <ashita folder>] [-Version <version>]
```

Checks the Lua (LuaJIT, in WSL) and copies it to `addons\imguiscale`. The Ashita folder defaults to
`IMGUISCALE_ASHITA`, from the environment or from `local.env` beside the README (not committed), one line:
`IMGUISCALE_ASHITA=<folder>`. The installed `imguiscale.lua` is marked with this checkout's build version (Python 3
and git: `python tools/xiver.py build`): the release at its tag, else the release and how many commits along main's
line it is from it (1.5.0.7). The repo's own files always hold the last release's.

## Release

```
bash tools/ci.sh            # every check that needs no game: the Lua and its tests, nothing that must not be shared
bash tools/release.sh       # packs the release checked out
python tools/xiver.py check # the version and the change files follow the rules (pending: what is waiting)
```

Releases are made on GitHub, from main, by the maintainer: Actions, "prepare release"
([CONTRIBUTING.md](https://github.com/xirefined/imguiscale/blob/main/CONTRIBUTING.md#releases), "Releases"). It gathers
the `changes/` files into the changelog, sets the version (`tools/xiver.py release`), runs the two scripts above on
that, commits `X: release`, tags `vX` and pushes both. Packing refuses anything but a release as made
(`tools/xiver.py packable`: no change file waiting, the changelog's newest section the version), and makes
`build/release/imguiscale-<version>.zip` (`addons/imguiscale/`: the addon, `LICENSE`, the README, this file, the
changelog) and `build/release/notes.md` (that version's changelog section, for reading locally).

The tag's release is made by `.github/workflows/release.yml` (the same file in every xirefined repo) on GitHub's Ubuntu
runner. It runs `bash tools/release.sh`, checks every zip is that version's, writes `SHA256SUMS.txt`, and creates the
release `imguiscale <version>`: its notes are the `## <version> (date)` section of CHANGELOG.md and the SHA-256s, the
zip and `SHA256SUMS.txt` are attached, and it is marked a pre-release while the workflow's `PRERELEASE` is `'true'`.
