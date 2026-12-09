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

**Using an AI assistant?** It reads [AGENTS.md](AGENTS.md) (Claude Code through CLAUDE.md; most others by themselves;
else point it there).

Open an issue before anything bigger than a fix, so no one's work is wasted. The maintainer reads every issue and pull
request; a reply within a week is normal. How the code works, and where each part lives: [TECHNICAL.md](TECHNICAL.md).

### Your first pull request

1. Fork the repository on GitHub, clone your fork, and make a branch for your change. Only the maintainer can push
   to the repository itself, so changes come from a fork. For a small fix you can skip the clone: edit the file on
   GitHub's website, and GitHub makes the fork for you and offers to open the pull request.
2. Install the tools, in Linux or WSL (Ubuntu): `sudo apt install luajit python3`.
3. Run the tests: `bash tools/ci.sh`. It runs every check, and none needs the game.
4. Make your change, and run them again.
5. Try it in game: `.\tools\install.ps1 -Ashita <your Ashita folder>` checks the Lua and copies imguiscale into
   `addons\imguiscale` (it needs Python 3 on Windows, for the build's version). Then `/addon reload imguiscale`.
   `IMGUISCALE_ASHITA=<folder>` in `local.env` beside the README (not committed) saves typing the folder.
6. Say what changes for players in a small file of its own, `changes/<name>.md`: the changelog's lines as they should
   read ([how](changes/README.md)). Lines only contributors care about start `- For contributors:`. Leave CHANGELOG.md
   and the version alone: a release writes them, and a pull request that touches either is refused.
7. Open a pull request saying what it fixes or does better, and how you checked it. GitHub runs the tests on it.

For a change to the Lua alone, there's a quicker loop: edit the files in your game's `addons\imguiscale` folder, type
`/addon reload imguiscale`, then copy the files back to your clone.

AI-written code is accepted if it is stated and has been run.

## Releases

Changes land on main one at a time, each tested; players get them in releases, made now and then by the maintainer.

- **The version in the repo is always a release's** (three numbers, 1.5.0): the last one, until the next is made. Only
  a release sets it.
- **A build between releases** is the last release and a fourth number: how many commits it has since
  that release, merged branches' too (1.5.0.7). It comes from git when it is installed (`python tools/xiver.py build`), never a commit:
  `tools\install.ps1` writes it into the copy it installs. They sort as numbers (1.5.0 < 1.5.0.7 < 1.5.1), and the
  update check compares them the same way.
- **Between releases** the `changes/` files wait on main; `python tools/xiver.py pending` lists them.
- **A release is made on GitHub**: Actions, **prepare release**, Run workflow on main: patch (1.5.0 to 1.5.1), minor
  (1.6.0), major (2.0.0) or an exact version; "dry run" makes and tests it without pushing anything. It gathers the
  change files into CHANGELOG.md as `## X (date)`, in the order they came onto main, and deletes them, sets X in the
  addon (`tools/xiver.py release`), runs `tools/ci.sh` and `tools/release.sh` on that, commits `X: release`, tags `vX`
  and pushes both at once (nothing if main moved on meanwhile: run it again). Then `.github/workflows/release.yml`
  packs the zip from the tag on GitHub's Ubuntu runner (`bash tools/release.sh`, which packs only a release as made:
  `tools/xiver.py packable`) and creates the release `imguiscale X`, its notes the `## X (date)` section of
  CHANGELOG.md and the SHA-256s, with the zip and `SHA256SUMS.txt` attached, marked a pre-release while the workflow's
  `PRERELEASE` is `'true'`. Nothing is attached by hand. Pull main afterwards.
- If main is protected so GitHub Actions may not push to it: a repository secret `RELEASE_TOKEN` (a token that may), or
  let GitHub Actions bypass the rule. A release run that failed after the tag was pushed: Actions, **release**, Run
  workflow, with the tag.
- **A fix for a released version** that can't wait: a branch from its tag, the fix and its `changes/` file, then
  `python tools/xiver.py release X`, a commit `X: release` and its tag `vX`, the tag pushed on its own (it runs
  `release.yml`); then the branch is merged back into main.
- The three workflows, `tools/xiver.py` and its tests are the same files in every xirefined repo (kept so by xihdui's
  `tools/suite.py`); this repo's own are `tools/ci.sh` and `tools/release.sh`.

## Licence

Code you contribute is MIT, as the project.
