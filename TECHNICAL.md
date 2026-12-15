# imguiscale: technical details

How it scales, and how to build and release it. For installing and using imguiscale, see the [README](README.md).

## Map

### Contents

- [How it scales](#how-it-scales) says how fonts and sizes are scaled, when the style is written, and where the scale comes from; [With xihdui](#with-xihdui) what xihdui's settings rely on.
- [Build and install from source](#build-and-install-from-source) gives the install command and the version it stamps.
- [Release](#release) gives the release checks and how a release is made on GitHub.

### Codemap

| Path | What lives there |
|---|---|
| `addon/imguiscale/imguiscale.lua` | The whole addon. It holds the commands, the saved scale for each screen size, the system's scale, and the writes to ImGui's style. |
| `addon/imguiscale/xiupdate.lua`, `addon/imguiscale/xireport.lua` | The suite's update check and bug report. |
| `tests/test_imguiscale.lua` | The addon on stand-ins for Ashita and ImGui: the copy and restore, the clamp, the scales per screen, no `ScaleAllSizes`, and the messages short (one line at load, the status at most 6 lines with the report's line in `status all`, help one line). |
| `tests/run.sh` | Loads every addon file and runs the Lua tests. |
| `tests/test_xireport.lua`, `tests/lua51_check.lua` | The suite's tests. The second checks Windower's files, finds none here, and passes. |
| `tools/install.ps1` | Checks the Lua and copies the addon into Ashita, stamped with this checkout's build. |
| `tools/ci.sh` | The checks that need no game. GitHub runs them on every push and pull request. |
| `tools/release.sh` | Packs a release's zip into `build/release/`. |
| `tools/xiver.py`, `tools/test_xiver.py` | The version and changelog tool, and its test. |
| `tools/docscheck.py` | Checks the docs against the repo: links, anchors, and the commands named in the docs and the code. `tools/ci.sh` runs it. |
| `changes/` | One file per change waiting for the next release. `changes/README.md` says how to write one. |
| `.github/workflows/` | `checks.yml` runs on every push and pull request; `prepare-release.yml` and `release.yml` make a release. |

### Invariants

- **Invariant:** ImGui's style is written only in `d3d_present`, by `write()`. The load, the commands and the settings callback only record the scale (`apply()`). The unload is the one exception, and writes only if the style was ever changed.
- **Invariant:** every size is scaled from the copy taken at the first write, never from what the style holds now. `write()` puts the copy back, then scales it once.
- **Invariant:** imguiscale has no DLL and reads no game memory. It changes only ImGui's style and IO. From Windows, `imguiscale.lua` asks only the game window's DPI, and whether `ntdll.dll` has `wine_get_version` (the suite's `xireport.lua` and `xiupdate.lua` ask more, for a report and the update check).
- **Invariant:** the repo's `imguiscale.lua` always holds the last release's version. `tools/install.ps1` stamps a build's version only into the installed copy, and a pull request that sets the version is refused.
- **Invariant:** the suite's shared files are changed only in xihdui, whose `tools/suite.py` copies them here. They are `addon/imguiscale/xiupdate.lua`, `addon/imguiscale/xireport.lua`, `tests/lua51_check.lua`, `tests/test_xireport.lua`, `tools/xiver.py`, `tools/test_xiver.py`, `tools/docscheck.py`, `docs/ai.md` and the three workflows.

## How it scales

Fonts are scaled through ImGui's `FontScaleDpi` (`FontGlobalScale` on an ImGui older than 1.92), spacing and sizes through `ScaleAllSizes` when Ashita exposes it (otherwise only the text scales; `/imguiscale` says so). `ScaleAllSizes` rounds each size down to whole pixels, so scaling by the ratio to the last scale would wear them down a little with every change. Instead imguiscale copies every size it touches at its first frame, and each change puts the copy back and scales it once. Unloading the addon puts both back exactly. ImGui 1.92's `ScaleAllSizes` also multiplies the style's `_MainScale`, which is copied and put back with the sizes, so it holds the scale in use rather than every scale set multiplied together. (Whether anything in Ashita's ImGui reads it is not measured.)

The style is written only in `d3d_present`, on the thread that draws. Ashita runs an addon's load, unload and commands (and the settings library's callbacks) on another thread, ImGui isn't made for two threads, and other addons push style values while they draw their windows: a copy taken then would keep a pushed value as the original, and a restore then would be undone by their pop. So a command or a load only records the scale, and the next frame writes it (in `d3d_present` no other addon is in the middle of a window). The unload is the one exception, as no frame follows it: it writes only if the style was ever changed. That write can lose a race: if it lands while another addon has a style value pushed (between its `PushStyleVar` and `PopStyleVar`, as xihdui's settings window or imguistyle do), that addon's pop puts back the scaled value it saved, and that one size stays scaled. Loading imguiscale again does not put it right, as it takes the style it finds as the original; restarting the game does. How often it happens is not measured. (Another addon that changes ImGui sizes after imguiscale loads, such as imguistyle, is overwritten by the next change of scale.) The scale is saved with Ashita's settings library (`config\addons\imguiscale\<character>\settings.lua`). There is one for each screen size (`scales`, by ImGui's display size, looked at every frame); on a new one it starts from the nearest in height, in proportion. A size set while no screen is known yet (before the first frame, as from a script line right after the load, or in the frame after a character's settings load) is kept as pending, and the next frame keeps it for the screen it finds. With none set yet, the scale is the system's own for the game window (`GetDpiForWindow` / 96, to a twentieth; Ashita runs per-monitor DPI aware, so on Windows this is the monitor's own setting), not saved, so it follows the system until a scale is set. `/imguiscale system` keeps `system` for the screen (and as `scale`) instead of a number: that screen, and a new one nearest to it, follow the system. While the system is followed, its scale is read at each start and change of screen, and again every 60 frames (one `GetDpiForWindow`), so another monitor at the same size or a new system setting is followed. Where there is none to read (no window yet, Windows older than 10 1607) it is 2.5 at 2160 high, in proportion to the screen's height to a quarter (1.75 at 1440, 1.25 at 1080), never under 1; 2.5 before any screen is seen. Under Wine (found by `wine_get_version` in its ntdll) the DPI is Wine's own setting (winecfg, Graphics), not the desktop's scaling; Wine's default 96 is taken as none, so an unconfigured Wine starts at the size from the screen's height. Not yet tried under Wine.

### Under VanaCore

VanaCore runs Ashita addons in its own layer, and imguiscale stays off there: it never writes ImGui's style. It knows VanaCore by the `vana` table VanaCore gives its addons. VanaCore's /vana window sizes its own text and spacing from the screen's height (its `draw.lua`: `S()` and `PushFont` at a size), and lays the window out in those pixels. ImGui's font scale multiplies its text a second time, so the text no longer fits the layout. VanaCore scales an addon's window itself, by drawing it bigger (/vana, Addons > Layout, kept in `config\layout.json`), which needs no style change. Seen in VanaCore 0.9.53's source.

### With xihdui

xihdui's Settings window (Ashita windows) has a size slider and a System button for imguiscale. The two talk only through these, so either can change otherwise:

- xihdui reads the size as ImGui's `style.FontScaleDpi`. **Invariant:** `FontScaleDpi` is its value at load times the size in use (1 at load, so it reads as the size).
- xihdui sends `/imguiscale <n>` (as `%.2f`, from its slider's 0.5 to 4) and `/imguiscale system`. **Invariant:** those two commands keep their words and meaning.

## Build and install from source

```
.\tools\install.ps1 [-Ashita <ashita folder>] [-Version <version>]
```

Checks the Lua (LuaJIT, in WSL) and copies it to `addons\imguiscale`. The Ashita folder defaults to `IMGUISCALE_ASHITA`, from the environment or from `local.env` beside the README (not committed), one line: `IMGUISCALE_ASHITA=<folder>`. The installed `imguiscale.lua` is marked with this checkout's build version (Python 3 and git: `python tools/xiver.py build`): the release at its tag, else the release and how many commits it has since it (1.5.0.7). The repo's own files always hold the last release's. One run works out the version once and stamps it into `imguiscale.lua`, the only file that holds one (`xiupdate.lua` and `xireport.lua` read `addon.version`). After `/addon reload imguiscale`, `/imguiscale` says the build running and when it loaded.

## Release

```
bash tools/ci.sh            # every check that needs no game: the Lua and its tests, nothing that must not be shared
bash tools/release.sh       # packs the release checked out
python tools/xiver.py check # the version and the change files follow the rules (pending: what is waiting)
```

`ci.sh`'s last check needs git: where git can't read the checkout (a worktree made on Windows, run from WSL) it says it skipped, and on GitHub that fails.

Releases are made on GitHub, from main, by the maintainer: Actions, "prepare release" ([CONTRIBUTING.md](https://github.com/xirefined/imguiscale/blob/main/CONTRIBUTING.md#releases), "Releases"). It gathers the `changes/` files into the changelog, sets the version (`tools/xiver.py release`), runs the two scripts above on that, commits `X: release`, tags `vX` and pushes both. Packing refuses anything but a release as made (`tools/xiver.py packable`: no change file waiting, the changelog's newest section the version), and makes `build/release/imguiscale-<version>.zip` (`addons/imguiscale/`: the addon, `LICENSE`, the README, this file, the changelog) and `build/release/notes.md` (that version's changelog section, for reading locally).

The tag's release is made by `.github/workflows/release.yml` (the same file in every xirefined repo) on GitHub's Ubuntu runner. It runs `bash tools/release.sh`, checks every zip is that version's, writes `SHA256SUMS.txt`, and creates the release `imguiscale <version>`: its notes are the `## <version> (date)` section of CHANGELOG.md and the SHA-256s, the zip and `SHA256SUMS.txt` are attached, and it is marked a pre-release while the workflow's `PRERELEASE` is `'true'`.
