# imguiscale

Makes Ashita v4's windows readable on high-resolution screens. Ashita draws its own windows and every addon's
settings window at a fixed small size, so on a 4K screen, or any screen with Windows' display scaling turned up, they
come out tiny next to everything else. imguiscale scales all of them, text and layout together, by one factor you
choose. It is remembered per character.

## Install

Needs [Ashita v4](https://www.ashitaxi.com/).

**Linux, Steam Deck and macOS:** it's plain Lua with nothing Windows-only, so it should work wherever Ashita v4
runs, including under Wine, Proton or CrossOver. It hasn't been tested there yet; if you try it, please say how it
went in an [issue](https://github.com/petreman/imguiscale/issues).

1. Download `imguiscale-<version>.zip` from the [releases](https://github.com/petreman/imguiscale/releases).
2. Extract it into your Ashita folder (the one with `addons` and `scripts` in it): it lands in `addons\imguiscale`.
3. In game, `/addon load imguiscale`, or put that line in your Ashita script to load it at start-up.

## Commands

| Command | What it does |
|---|---|
| `/imguiscale` | Shows the current scale |
| `/imguiscale <n>` | Sets the scale, from 0.5 to 6 (2.5 to start with; 2 to 3 suits a 4K screen) |
| `/imguiscale +` / `-` | Steps the scale up or down by 0.25 |
| `/imguiscale reset` | Puts the scale back to 1 (normal size) |

Unloading the addon puts every window back to its normal size.

How it works and how to build it yourself: [TECHNICAL.md](TECHNICAL.md).

## Licence

MIT (see [LICENSE](LICENSE)).
