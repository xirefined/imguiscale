# imguiscale

Makes Ashita's windows, and every addon's settings window, readable on high-resolution screens.

Ashita v4 only · pre-release · MIT · changes no game files · checks GitHub once a day for a newer version

<!-- screenshots: the maintainer adds them here (taken by hand; none generated) -->

## What you get

- **Every Ashita window scaled up together**: Ashita's own and every addon's, text and layout alike.
- **One size for each screen size**, remembered for each character.
- **Your system's display scale, followed.** Until you choose a size, imguiscale uses the scale set in Windows for
  that monitor.
- **Everything back to normal size** when you unload it.

## Requirements

- [Ashita v4](https://www.ashitaxi.com/). There's no Windower build: Windower has no ImGui windows to scale.
- Windows. Linux and Wine: untested.
- Like every addon that changes the game, it's outside Square Enix's terms of service: use it at your own risk.
  Private servers have their own rules for addons, so check yours first.

## Install

1. Download `imguiscale-<version>.zip` from [Releases](https://github.com/xirefined/imguiscale/releases). Take the zip
   under Assets, not the green Code button.
2. Extract it into your Ashita folder, the one with `ashita-cli.exe` in it (on HorizonXI: `HorizonXI\Game`). The files
   land in `addons\imguiscale`.
3. In game, type `/addon load imguiscale`.
4. Check it works: `/imguiscale` says the version running and the size. To change the size: `/imguiscale 2` (twice
   the normal size, kept for this screen size). To go back to your system's display scale: `/imguiscale system`.

Optional: to load it every time, add `/addon load imguiscale` to your Ashita script. That's the `.txt` file in Ashita's
`scripts` folder that your launcher profile runs (often `default.txt`). To load the whole suite, see
[Works with](#works-with).

## Update

1. Download the new zip.
2. Extract it where you extracted the first one, over the old files.
3. Type `/addon reload imguiscale`.

Your sizes are kept. imguiscale says in the chat log when a newer release is out. It checks GitHub at most once a day
and reads only the version number. `/imguiscale update off` turns the check off.

## Commands

| Command | What it does |
|---|---|
| `/imguiscale` or `/imguiscale status` | Says the version running and when it loaded, then the current size, and what this Ashita can't scale |
| `/imguiscale status all` | The same, then what a bug report needs: the size in use and saved, and your system's display scale |
| `/imguiscale help` | Says the main commands |
| `/imguiscale <n>` | Sets the size, from 0.5 to 6 (2 to 3 suits a 4K screen). A percent works too, as Windows says it: `125%` is 1.25 |
| `/imguiscale +` / `/imguiscale -` | Makes it one step (0.25) bigger or smaller |
| `/imguiscale reset` | Goes back to normal size (1) |
| `/imguiscale system` | Follows your system's display scale on this screen size. Setting a size stops it |
| `/imguiscale report` | Makes a bug report (see [Troubleshooting](#troubleshooting)) |
| `/imguiscale update on` / `off` / `now` | Turns the daily check for a newer release on or off, or checks at once |

## Settings

- **Where they're kept:** for each character, in `config\addons\imguiscale\<character>\` in your Ashita folder.
  Before you log in (the title screen, the character list) there's a set of its own. A character with no sizes yet
  starts as if none was set (below), whatever you set before logging in.
- **One size for each screen size** you play on. On a screen size it hasn't seen, it starts from the size kept for the
  nearest one, made bigger or smaller with the screen.
- **Before you choose a size,** it follows your system's display scale: on Windows, Settings > Display > Scale, where
  125% is 1.25. Moving the game to another monitor, or changing that
  setting, is followed within a second. Where the system reports no scale, it's 2.5 on a 4K screen and as much
  smaller as your screen is (1.75 at 1440 high, 1.25 at 1080), never under 1.
- **Under Wine** (macOS, Linux), the system's scale is Wine's dpi setting (winecfg > Graphics), not your
  desktop's. At Wine's default of 96 it counts as none, so the size is the one from the screen's height until you set
  Wine's dpi or a size.

## Works with

<!-- xirefined:load (the same in every xirefined README; xihdui's tools/suite.py checks it) -->
- Works on its own, and with the rest of the suite: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys. To load
  them all on Ashita, put these lines in your Ashita script in this order, xihdui first, right after `/load addons`
  (so the title screen never flickers):

  ```
  /addon load xihdui
  /addon load imguiscale
  /addon load xiperf
  /addon load xiwide
  /addon load xirange
  /addon load ximap
  /addon load xikeys
  ```

  On Windower, add `lua load xihdui`, `lua load xiperf`, `lua load xiwide`, `lua load xirange`, `lua load ximap` and
  `lua load xikeys` to `Windower\scripts\init.txt`, in that order. imguiscale is Ashita only.
<!-- /xirefined:load -->
- **xihdui's Settings window** (Ashita windows) has a size slider and a System button that set imguiscale's size, the
  same as `/imguiscale <n>` and `/imguiscale system`.
- **Every addon that draws its windows with ImGui**, the toolkit Ashita gives addons for their windows, is scaled with
  it. Text an addon draws on screen its own way, and the game's own windows, aren't affected.

## Troubleshooting

- **Nothing happens after loading it:** the folder must be `addons\imguiscale`, not `addons\imguiscale\imguiscale`
  or `addons\imguiscale-main`. Move the files so `imguiscale.lua` is directly in `addons\imguiscale`.
- **Only the text grows, not the spacing:** your Ashita doesn't let addons scale ImGui's spacing (`ScaleAllSizes`),
  only its text. `/imguiscale` says so ("Text only").
- **To report a problem:** type `/imguiscale report`, open a
  [new issue](https://github.com/xirefined/imguiscale/issues/new/choose) and paste it. It's on the clipboard, and in
  `addons\imguiscale\report.txt`. The report holds the versions, the size you use and the addons loaded, and no paths
  or names.

## Uninstall

1. Type `/addon unload imguiscale`. Ashita's windows go back to normal size.
2. Delete `addons\imguiscale`.
3. Remove its line from your Ashita script.
4. Optional: delete `config\addons\imguiscale` too. It holds your sizes and the update check's on/off.

## Build it yourself

imguiscale is Lua only: nothing is compiled. In Linux or WSL (Ubuntu: `sudo apt install luajit python3`), from a clone
at a release tag (between releases main holds changes not yet released, and the packer refuses it):

```bash
git checkout v<version>
bash tools/release.sh       # checks and tests, packs build/release/imguiscale-<version>.zip
```

`bash tools/ci.sh` runs the tests alone; none needs the game. GitHub builds each release's zip the same way from its
tag (`.github/workflows/release.yml`). More: [TECHNICAL.md](TECHNICAL.md#build-and-install-from-source).

## Contributing

Reports, ideas and fixes are welcome: see CONTRIBUTING.md in the [repository](https://github.com/xirefined/imguiscale/blob/main/CONTRIBUTING.md).

## Credits and licence

MIT ([LICENSE](LICENSE)). The code is written with AI (Claude, by Anthropic) and tested in game.
How it works and how to build it: [TECHNICAL.md](TECHNICAL.md). Changes: [CHANGELOG.md](CHANGELOG.md).
