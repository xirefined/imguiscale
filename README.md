<div align="center">

# <img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/name-imguiscale.png" alt="imguiscale" height="84">

**Makes the windows of Ashita and its addons bigger on high-resolution screens.**

<a href="https://www.playonline.com/ff11us/"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-ffxi.svg" alt="FINAL FANTASY XI"></a>
<a href="https://www.ashitaxi.com/"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-ashita.svg" alt="Ashita v4"></a>
<a href="LICENSE"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/badge-mit.svg" alt="License: MIT"></a>

<a href="https://github.com/xirefined/imguiscale/releases/latest"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-download.svg" alt="Download"></a>
<a href="https://xirefined.com/#mod-imguiscale"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-website.svg" alt="Website"></a>
<a href="CHANGELOG.md"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-changelog.svg" alt="Changelog"></a>
<a href="https://github.com/xirefined/imguiscale/issues/new/choose"><img src="https://raw.githubusercontent.com/xirefined/xirefined-site/main/site/art/readme/button-bug.svg" alt="Report a bug"></a>

</div>

---

| Without imguiscale | With imguiscale at 1.25 |
|---|---|
| ![Screenshot of xihdui's settings window without imguiscale: small text, tightly spaced](https://raw.githubusercontent.com/xirefined/imguiscale/main/docs/images/settings-before.jpg) | ![Screenshot of the same window with imguiscale at 1.25: text and spacing a quarter bigger](https://raw.githubusercontent.com/xirefined/imguiscale/main/docs/images/settings-after.jpg) |

On a 2560x1440 screen with Windows' display scale at 125%, which is the size imguiscale starts at.

![The same window as the size slider moves: from 1.25 down to 0.72, up to 2.5, and back to 1.20, the text and spacing growing and shrinking together](https://raw.githubusercontent.com/xirefined/imguiscale/main/docs/images/live-size.webp)

Ashita and its addons draw their windows with ImGui, at the same pixel size on every screen. On a 4K screen they come out small.

imguiscale makes them bigger. Text and spacing grow together, so each window keeps its layout. It starts at your system's display scale, and you can choose any size ([Settings](#settings)). The game's interface, and text an addon draws without ImGui, aren't touched. Unloading imguiscale puts the windows back as they were.

It has been tested on Windows with Ashita, at 16:9 (2560x1440 and 3840x2160), and in a window at 4:3 and 21:9. Not tested yet: Linux or Wine, and moving the game between monitors with different display scales.

The code is written by AI (Claude, by Anthropic). The maintainer decides what gets made and what ships. Changes are tested before they ship, and what hasn't been tested yet is listed above. [How AI is used and tested](docs/ai.md)

## Requirements

- [Ashita v4](https://www.ashitaxi.com/). imguiscale is Ashita only.
- Not needed with [VanaCore](https://github.com/CatsAndBoats/VanaCore), which sizes its own windows to your screen and scales any addon's window in /vana, under Addons > Layout. Under VanaCore, imguiscale stays off by itself.
- Like every addon that changes the game, it's outside Square Enix's terms of service: use it at your own risk. Private servers have their own rules for addons, so check yours first.

## Install

1. Download `imguiscale-<version>.zip` from [Releases](https://github.com/xirefined/imguiscale/releases). Take the zip under Assets, not the green Code button.
2. Extract it into your Ashita folder, the one with `ashita-cli.exe` in it (on HorizonXI: `HorizonXI\Game`). The files land in `addons\imguiscale`. The zip holds three Lua files and the docs, and nothing to run.
3. Add `/addon load imguiscale` to your Ashita script, so it loads every time. That's the `.txt` file in Ashita's `scripts` folder that your launcher profile runs (often `default.txt`). If the game is already running, also type `/addon load imguiscale`.
4. Check it works: `/imguiscale` says **"<version>, loaded at"** the time it loaded, and the size in use. If it says nothing, see [Troubleshooting](#troubleshooting).

## Update

1. Download the new zip.
2. Extract it where you extracted the first one, over the old files.
3. If the game is running, type `/addon reload imguiscale`. Otherwise the new version loads the next time you start the game.

Your sizes are kept. imguiscale tells you in the chat log when a newer release is out. It checks GitHub at most once a day and reads only the version number. `/imguiscale update off` turns the check off.

## Commands

Type `/imguiscale`. It has no short name.

| Command | What it does |
|---|---|
| `/imguiscale` or `/imguiscale status` | The version running and when it loaded, the size in use, and what this Ashita can't scale |
| `/imguiscale status all` | The same, plus what a bug report needs: the size saved and your system's display scale |
| `/imguiscale help` | The main commands, in one line |
| `/imguiscale <n>` | Sets the size, from 0.5 to 6. A percent works too, as Windows writes it: `125%` is 1.25 |
| `/imguiscale +` / `/imguiscale -` | Makes it one step (0.25) bigger or smaller |
| `/imguiscale reset` | Goes back to normal size (1) |
| `/imguiscale system` | Follows your system's display scale on this screen size. Setting a size stops it |
| `/imguiscale report` | Makes a bug report (see [Troubleshooting](#troubleshooting)) |
| `/imguiscale update on` / `off` / `now` | Turns the daily update check on or off, or checks now |

## Settings

imguiscale keeps one size for each screen size you play on. On a screen size it hasn't seen, it starts from the size kept for the nearest one, made bigger or smaller with the screen.

Until you choose a size, it follows your system's display scale. On Windows that's Settings > Display > Scale, where 125% is 1.25. If you move the game to another monitor or change that setting, imguiscale follows. Where the system reports no scale, the size comes from the screen's height: 2.5 on a 4K screen, 1.75 at 1440 high, 1.25 at 1080, and never under 1.

Under Wine (macOS, Linux), the system's scale is Wine's dpi setting in winecfg > Graphics, not your desktop's. Wine's default of 96 counts as no scale, so the size comes from the screen's height until you set Wine's dpi or a size.

The sizes are kept for each character, in `config\addons\imguiscale\<character>\` in your Ashita folder. Before you log in, at the title screen and the character list, there's a set of its own. A character with no sizes yet starts as if none was set, whatever you set before logging in.

## Works with

imguiscale is part of [xirefined](https://github.com/xirefined), a set of FFXI addons.

<!-- xirefined:load (the same in every xirefined README; xihdui's tools/suite.py checks it) -->
The xirefined addons all work together. If you use several, load them in this order.

On Ashita, in your Ashita script, right after `/load addons` (xihdui first, so the title screen doesn't flicker):

```
/addon load xihdui
/addon load imguiscale
/addon load xiperf
/addon load xiwide
/addon load xirange
/addon load ximap
/addon load xikeys
```

On Windower, in `Windower\scripts\init.txt` (imguiscale is Ashita only):

```
lua load xihdui
lua load xiperf
lua load xiwide
lua load xirange
lua load ximap
lua load xikeys
```
<!-- /xirefined:load -->

With [xihdui](https://github.com/xirefined/xihdui), its Settings window sets imguiscale's size too, with a slider and a System button under Ashita windows.

imguistyle, the addon that comes with Ashita for changing ImGui's look by hand, works beside it. Its colours are kept, but sizes you set in it (padding, spacing, rounding) are replaced the next time imguiscale's size changes. The same goes for any addon that changes ImGui's sizes.

## Troubleshooting

| What you see | What to do |
|---|---|
| Nothing happens after loading it | The folder must be `addons\imguiscale`, not `addons\imguiscale\imguiscale` or `addons\imguiscale-main`. Move the files so `imguiscale.lua` is directly in `addons\imguiscale`. |
| **"Text only. This Ashita can't scale the spacing."** | Your Ashita lets addons scale ImGui's text but not its spacing (`ScaleAllSizes`), so only the text grows. imguiscale can't change that. |
| **"Couldn't follow the system: Wine's dpi is the default 96."** | Set Wine's dpi in winecfg > Graphics, or choose a size with `/imguiscale <n>`. |
| **"Couldn't follow the system: it reports no display scale here."** | Choose a size with `/imguiscale <n>`. Windows older than 10 version 1607 reports no scale. |
| **"Off: VanaCore sizes its own windows, and scales any addon's window in /vana, Addons > Layout."** | You're playing through VanaCore, so imguiscale leaves the windows alone. Set each addon window's size in /vana, under Addons > Layout. |
| The windows change size when you move the game to another monitor | imguiscale is following your system's display scale. Type a size, such as `/imguiscale 2`, to keep one. |

To report a problem, type `/imguiscale report` and open a [new issue](https://github.com/xirefined/imguiscale/issues/new/choose). The report is on your clipboard, so paste it in. It's also saved in `addons\imguiscale\report.txt`. It holds the versions, the size you use and the addons loaded, and no paths or names.

## Uninstall

1. With the game closed, delete `addons\imguiscale`.
2. Remove its line from your Ashita script.
3. Optional: delete `config\addons\imguiscale` too. It holds your sizes and the update check setting.

## Build it yourself

imguiscale is Lua only, so nothing is compiled. In Linux or WSL (Ubuntu: `sudo apt install luajit python3`), from a clone at a release tag:

```bash
git checkout v<version>
bash tools/release.sh       # checks and tests, packs build/release/imguiscale-<version>.zip
```

The packer refuses a checkout between releases. `bash tools/ci.sh` runs every check that needs no game. GitHub builds each release's zip the same way from its tag. More in [TECHNICAL.md](TECHNICAL.md#build-and-install-from-source).

## Contributing

Bug reports and pull requests go to the [repository](https://github.com/xirefined/imguiscale). How to set up and send a change is in [CONTRIBUTING.md](https://github.com/xirefined/imguiscale/blob/main/CONTRIBUTING.md).

## Credits and licence

MIT ([LICENSE](LICENSE)). The code is written by AI (Claude, by Anthropic). How it works and how to build it: [TECHNICAL.md](TECHNICAL.md). Changes: [CHANGELOG.md](CHANGELOG.md).
