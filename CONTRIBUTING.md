# Contributing to imguiscale

Bug reports, screenshots of something wrong, fixes and ideas are accepted.

## How things work here

- **The code is written with AI (Claude) and tested in game.** How it works and where its numbers come from: [TECHNICAL.md](TECHNICAL.md).
- **Nothing of Square Enix's is added**, and no file of the game's is changed.
- One of seven: xihdui, ximap, xirange, xiperf, xiwide, imguiscale, xikeys. A change that another one sees (a shared file, what they say to each other)
  is made in both.

## Bugs and ideas

`/imguiscale report` copies what a bug report needs; paste it into a [new issue](https://github.com/xirefined/imguiscale/issues/new/choose). Ideas have a
form there too.

## Code

**Using an AI assistant?** It reads [AGENTS.md](AGENTS.md) (Claude Code through CLAUDE.md; most others by themselves; else point it there).

- **The addon** is Lua: edit it in Ashita's folder or copy it there, then `/addon reload imguiscale`.
- **Tests:** `bash tests/run.sh` (LuaJIT). GitHub runs them on every pull request.
- A pull request says what it fixes or does better, how it was checked, and the lines for the changelog. AI-written code is accepted if it is stated
  and has been run.

## Releases

Changes land on main one at a time, each tested; players get them in releases, made now and then by the maintainer.

- **A release** is three numbers (1.5.0). **A build between releases** is the last release and a fourth number, raised by
  each change that lands (1.5.0.1, 1.5.0.2). They sort as numbers, and the update check compares them the same way.
- **Between releases**, each change adds its lines at the end of `## Unreleased`, at the top of CHANGELOG.md, and raises
  the build number (`python tools/version.py next`). Lines only contributors care about start `- For contributors:`.
- **A release:** `bash tools/release.sh release` (the next patch; `--minor`, `--major`, `--version X`) renames
  `## Unreleased` to `## X (date)`, sets X, runs the checks, commits `X: release` and tags `vX`, all locally. Pushing
  the tag makes the GitHub release: `.github/workflows/release.yml` runs `bash tools/release.sh` (the zip and
  `build/release/notes.md`) and publishes them as a pre-release.

## Licence

Code you contribute is MIT, as the project.
