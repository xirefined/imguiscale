# imguiscale: guide for AI coding assistants

The guide for people is [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) addon: Ashita's windows, and every addon's settings window, at a size you choose. Lua only: no DLL, nothing built. **No game file is changed.** Details:
[TECHNICAL.md](TECHNICAL.md). One of a suite of seven that work alone or together: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys.

| Folder | Contents |
|---|---|
| `addon/imguiscale/` | Lua (LuaJIT): `imguiscale.lua` |
| `tests/`, `tools/` | the tests, installing, the version and releases (`version.py`, `release.sh`) |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua` | shared by the seven, the same file in each: change them in xihdui, then run `python tools/suite.py sync` there |

## Making a change

1. Work on a branch. Check `git status` first, and leave uncommitted work that is not yours alone.
2. Follow the style of the code around it (comment density, names, idiom). Comments say why.
3. Check it (below), and in the game where it can be seen. State what was checked and what could not be.
4. Add the change's lines for players at the end of `## Unreleased` in `CHANGELOG.md` (`- For contributors:` for
   lines only contributors care about), and raise the build number: `python tools/version.py next` (1.5.0 -> 1.5.0.1).
   A release is the maintainer's own step; pushing its tag makes the GitHub release (CONTRIBUTING.md, "Releases").

## Checks

| Check | Command | Who |
|---|---|---|
| Lua tests | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| Every check a release runs (the Lua, the tests, `tools/test_version.py`) | `bash tools/release.sh check` | anyone |
| A syntax check, then copies the addon to Ashita | `tools\install.ps1` | anyone with Ashita |

GitHub runs the checks marked anyone, and refuses game files and built files. Installing: `tools\install.ps1`.

## Rules specific to imguiscale

- Sizes are always scaled from a copy of the originals, never from the last scaled ones (they drift).
- A scale is checked before it is used (a number, finite, in range). Unloading puts everything back.
- xihdui's settings can set it (`Ashita windows`): what it reads and writes there is a contract between the two.
- It has no short command.

## Never

- Commit or share anything of Square Enix's, a capture, or a built file.
- Write to the game's files, or automate play on the live servers. Game input is for a private test server only.
- Put anyone's name, e-mail, path or chat in the repo. `/imguiscale report` strips them.
- Rewrite history, push, publish, or make a release unless the maintainer asks.
- Say something works that was not run.

## Pitfalls

- Backslashes in shell heredocs get eaten. Write scripts to a file.
- Line endings are mixed: keep each file's own. Windows PowerShell 5.1's `Get-Content`/`Set-Content` corrupt UTF-8.
- Every command says what it did, or what it takes; a mistyped one is refused, not ignored.

## Committing

Use your own name, and say in the pull request if AI wrote the code and that it was run. A commit made by an assistant names the
assistant as author and committer.
