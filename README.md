# imguiscale

Makes Ashita's windows, and every addon's settings window, readable on high-resolution screens.

<!-- screenshots: the maintainer adds them here (taken by hand; none generated) -->

## What you get

- Ashita's own windows and all addon windows scaled up together, text and layout alike
- One size you choose for each screen size, remembered per character
- Everything back to normal size when you unload it

## Requirements

- [Ashita v4](https://www.ashitaxi.com/)
- Linux/Wine: untested.

## Install

1. Download `imguiscale-<version>.zip` from [Releases](https://github.com/xirefined/imguiscale/releases) (not the
   green Code button).
2. Extract it into your Ashita folder: the one with `ashita-cli.exe`, `addons` and `scripts` in it (on HorizonXI:
   `HorizonXI\Game`). It lands in `addons\imguiscale`.
3. In game: `/addon load imguiscale`. To load it every time, add that line to your Ashita script.

## Update

Extract the new zip over your `addons\imguiscale` folder, then `/addon reload imguiscale`. Your size is kept.

imguiscale tells you in the chat when a newer release is out (it checks GitHub at most once a day and only reads
the version number; nothing is downloaded). `/imguiscale update off` turns the check off.

## Commands

| Command | What it does |
|---|---|
| `/imguiscale` | Shows the current size |
| `/imguiscale <n>` | Sets the size, from 0.5 to 6 (2 to 3 suits a 4K screen) |
| `/imguiscale +` / `-` | One step bigger or smaller (0.25) |
| `/imguiscale reset` | Normal size (1) |
| `/imguiscale system` | Follows your system's own display scale on this screen size (on Windows: Settings, Display, Scale; 125% is 1.25), also after a restart or a change of monitor; setting a size stops it |
| `/imguiscale report` | Copies a bug report to the clipboard |
| `/imguiscale update [on \| off \| now]` | The check for a newer imguiscale on GitHub (once a day; it only tells you) |

## Settings

Kept per character in `config\addons\imguiscale\<character>\` in your Ashita folder: one size for each screen size you play on. On a screen size
it hasn't seen yet, it starts from the size kept for the nearest one, as much bigger or smaller as the screen is.
Until you set a size, or after `/imguiscale system`, it follows your system's own display scale for that monitor (on
Windows: Settings, Display, Scale; 125% is 1.25): read at each start and each change of screen, and again about once a
second, so moving the game to another monitor or changing the setting is followed. A screen size it hasn't seen,
nearest to one that follows the system, follows it too. It's 2.5 where the system doesn't report a scale. Under Wine (macOS, Linux) the scale it reports is Wine's
own dpi setting (winecfg, Graphics), not your desktop's; left at Wine's default of 96 it counts as none, so it's 2.5
there unless you set Wine's dpi or a size.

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
- Every addon that draws its windows with Ashita's ImGui is scaled with it; addons that draw their own way (on-screen
  text, the game's own windows) aren't affected.

## Troubleshooting

- **Nothing happens after `/addon load imguiscale`:** check the folder is `addons\imguiscale` (not
  `addons\imguiscale\imguiscale` or `addons\imguiscale-main`).
- **Only the text grows, not the spacing:** this Ashita doesn't give addons ImGui's ScaleAllSizes; `/imguiscale` says
  so ("text only").
- **A problem to report:** type `/imguiscale report`, open a
  [new issue](https://github.com/xirefined/imguiscale/issues/new/choose) and paste it (it's on the clipboard, and in
  `addons\imguiscale\report.txt`). It holds the versions, the size you use and the addons loaded, and no paths or
  names.

## Uninstall

`/addon unload imguiscale`, delete `addons\imguiscale`, and remove the line from your Ashita script.

## Build it yourself

imguiscale is Lua only: nothing is compiled. In Linux or WSL (Ubuntu: `sudo apt install luajit python3`), from a clone
at a release tag (main carries a build number between releases, and the packer refuses it):

```bash
git checkout v<version>
bash tools/release.sh       # checks and tests, packs build/release/imguiscale-<version>.zip
```

`bash tests/run.sh` runs the tests alone; none needs the game. GitHub builds each release's zip the same way from its
tag (`.github/workflows/release.yml`). More: [TECHNICAL.md](TECHNICAL.md#build-and-install-from-source).

## Contributing

Reports, ideas and fixes are welcome: see CONTRIBUTING.md in the [repository](https://github.com/xirefined/imguiscale/blob/main/CONTRIBUTING.md).

## Credits and licence

MIT ([LICENSE](LICENSE)). The code is written with AI (Claude, by Anthropic) and tested in game.
How it works and how to build it: [TECHNICAL.md](TECHNICAL.md). Changes: [CHANGELOG.md](CHANGELOG.md).

Like every addon that changes the game, it's outside Square Enix's terms of service. Use at your own risk.
