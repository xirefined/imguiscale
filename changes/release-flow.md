- For contributors: releases are made on GitHub (Actions, "prepare release"), from main, when the maintainer decides:
  the `changes/` files are gathered into the changelog then, and the version set then. A change or a pull request no
  longer touches the version or CHANGELOG.md (a pull request that does is refused); a test build's fourth number
  (1.5.0.7) comes from git when it is installed (`tools/xiver.py build`), and `tools/install.ps1` writes it into the
  copy it installs.
- For contributors: `tools/ci.sh` runs every check that needs no game (GitHub runs it on each push and pull request);
  `tools/release.sh` only packs a release as made, and `tools/version.py` is gone (`tools/xiver.py`, the same in every
  xirefined repo).
