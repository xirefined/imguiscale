# imguiscale: guide for AI coding assistants

The guide for people is [CONTRIBUTING.md](CONTRIBUTING.md).

## What it is

An [Ashita v4](https://www.ashitaxi.com/) addon: Ashita's windows, and every addon's settings window, at a size you choose. Lua only: no DLL, nothing built. **No game file is changed.** Details:
[TECHNICAL.md](TECHNICAL.md). One of a suite of seven that work alone or together: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys.

| Folder | Contents |
|---|---|
| `addon/imguiscale/` | Lua (LuaJIT): `imguiscale.lua` |
| `tests/`, `tools/` | the tests (`tools/ci.sh` runs them all), installing (`install.ps1`), packing a release (`release.sh`) |
| `changes/` | one file per change, its changelog lines, until a release gathers them (`changes/README.md`) |
| `xireport.lua`, `xiupdate.lua`, `tests/test_xireport.lua`, `tools/xiver.py`, `tools/test_xiver.py`, `.github/workflows/` | shared by the seven, the same file in each: change them in xihdui, then run `python tools/suite.py sync` there |

## Making a change

1. Work on a branch. Check `git status` first, and leave uncommitted work that is not yours alone.
2. Follow the style of the code around it (comment density, names, idiom). Comments say why.
3. Check it (below), and in the game where it can be seen. State what was checked and what could not be.
   - **Facts about Ashita and ImGui come from measuring them, never a guess:** which thread runs a callback, which
     style fields this Ashita's ImGui has and what `ScaleAllSizes` does to them, what DPI Windows or Wine reports, what
     a value does across a reload or a screen change. Measure them (`/imguiscale report`, a log of the value each frame
     on the test server) before building on them, and say where each came from. Not measurable yet? Say so and measure
     first; don't ship a guess as a fact.
   - **A picture or measurement of a fix is of the build that has it:** `/imguiscale` starts with the build running and
     when it loaded. Reload after installing (`/addon reload imguiscale`), and check that line before asking anyone to
     look.
4. Describe it in `changes/<name>.md`: lines starting `- `, as they will read in the changelog (`- For contributors:`
   for lines only contributors care about). Never edit `CHANGELOG.md` or `addon.version`: a release writes them. A
   build's version (1.5.0.7) comes from git when it is installed, never a commit. A release is made only when the
   maintainer asks, on GitHub (CONTRIBUTING.md, "Releases").

## Checks

| Check | Command | Who |
|---|---|---|
| Lua tests | `bash tests/run.sh` (needs luajit; WSL on Windows) | anyone |
| Every check that needs no game (the Lua, the tests, nothing that must not be shared) | `bash tools/ci.sh` | anyone |
| The version, the change files waiting, this checkout's build | `python tools/xiver.py check` (`pending`, `build`) | anyone |
| A syntax check, then copies the addon to Ashita, marked with the build's version | `tools\install.ps1` | anyone with Ashita |

GitHub runs `tools/ci.sh` and `tools/xiver.py check` on every push and pull request (refusing game files and built
files), and refuses a pull request that sets a version or edits CHANGELOG.md. Installing: `tools\install.ps1`.

## Rules specific to imguiscale

- Sizes are always scaled from a copy of the originals, never from the last scaled ones (they drift).
- A scale is checked before it is used (a number, finite, in range). Unloading puts everything back.
- xihdui's settings can set it (`Ashita windows`): what it reads and writes there is a contract between the two.
- It has no short command.

## Docs: part of every change

A change isn't done until every doc that states what it changed says the new thing. The docs are public: short
sentences, "you", plain words, and no one's name, path or PC; "the maintainer" where a role is needed.

| When you change | Also update |
|---|---|
| A command, its arguments or its reply | the README's Commands table; the reply or help text in the code |
| A setting or its default | the README's Settings |
| Anything a player sees or does differently | a `changes/<name>.md` line, and the README section that describes it |
| A message the addon prints | the README's Troubleshooting, if it quotes the message |
| A file, folder, build or test command | TECHNICAL.md (its Map and build section), CONTRIBUTING.md's steps, this file's Checks |
| How it works (threads, hooks, the game's code) | TECHNICAL.md, and its Invariants if one changes |
| Something only on Ashita, or only on Windower | say which, wherever the fact is stated |

Before you finish, search the docs for the old name, value or message (`git grep -n "<old>" -- "*.md"`) and fix every
hit. Then say in your report which docs you changed, or why none needed it.

`python3 tools/docscheck.py` checks what a script can: every relative link and #anchor, every command the code
answers named in the docs and every documented command still in the code. `tools/ci.sh` runs it
on every pull request, and `.claude/settings.json` runs it when Claude Code stops, after a change: it hands back any
fault once. A command left out of the docs on purpose goes in its `undocumented` list, with why.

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
