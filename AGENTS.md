# imguiscale, for an AI working on it

For any coding assistant (Claude, Codex, Copilot, ...) and the person using it. People's version: [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) addon: Ashita's windows, and every addon's settings window, at a size you choose. Lua only: no DLL, nothing built. **No game file is ever changed.** How it works in detail:
[TECHNICAL.md](TECHNICAL.md). One of a suite of six that work alone or together: xihdui, ximap, xirange, xiperf, imguiscale, xikeys.

| Folder | What |
|---|---|
| `addon/imguiscale/` | Lua (LuaJIT): `imguiscale.lua` |
| `tests/`, `tools/` | the report's test, installing, the release zip |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua` | shared by the six, the same file in each: changed in xihdui first, then copied to all (`python tools/suite.py sync` there). Don't change them only here |

## Making a change

1. A branch in your fork (the author: a clean folder; other sessions may be working in it, so look at `git status` first and leave
   anyone's uncommitted work alone).
2. Read like the code around it: comment density, names, idiom. Comments say why.
3. Check it (below), and in the game where it can be seen. Say what you checked and what you couldn't.
4. `CHANGELOG.md` and the version are the author's to set as it lands: put the lines in the pull request.

## Checks

| Check | Command | Who |
|---|---|---|
| Lua tests | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| A syntax check, then copies the addon to Ashita | `tools\install.ps1` | anyone with Ashita |

GitHub runs what anyone can, and refuses game files and built files. Installing: `tools\install.ps1`.

## What to know here

- Sizes are always scaled from a copy of the originals, never from the last scaled ones (they drift).
- A scale is checked before it is used (a number, finite, in range). Unloading puts everything back.
- xihdui's settings can set it (`Ashita windows`): what it reads and writes there is a contract between the two.
- It has no short command, on purpose.

## Never

- Commit or share anything of Square Enix's, a capture, or a built file.
- Write to the game's files, or automate play on the live servers. Game input is for a private test server only.
- Put anyone's name, e-mail, path or chat in the repo. `/imguiscale report` strips them: keep it so.
- Rewrite history, push, publish or release: the author does that.
- Say something works that you didn't run.

## Things that cost us a day

- Backslashes in shell heredocs get eaten. Write scripts to a file.
- Line endings are mixed: keep each file's own. Windows PowerShell 5.1's `Get-Content`/`Set-Content` corrupt UTF-8.
- Every command says what it did, or what it takes; a mistyped one is refused, not ignored.

## Committing

The author's sessions: author and committer both `Claude <noreply@anthropic.com>` (`GIT_AUTHOR_*`, `GIT_COMMITTER_*`). Contributors: your
own name; say in the pull request if AI wrote the code and that you ran it. AI-written code is welcome, and this project says openly that
its own is.
