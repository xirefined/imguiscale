# What's changing

One small file per change, named after it (`system-scale.md`), holding the changelog's lines exactly as they should
read:

    - `/imguiscale system` makes this screen size follow your system's display scale.

Lines only contributors care about start `- For contributors: `. No heading and no version: the files wait here until a
release, which gathers them into CHANGELOG.md under its version, in the order they came onto main, and deletes them
([CONTRIBUTING.md, "Releases"](https://github.com/xirefined/imguiscale/blob/main/CONTRIBUTING.md#releases)).
`python tools/xiver.py pending` shows what is waiting. Nobody edits CHANGELOG.md or `addon.version` by hand, so two
changes never collide there.
