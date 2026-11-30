# Changelog

## 1.5.0 (2026-11-29)

- Links, the update check and `/imguiscale report` point at the xirefined organisation on GitHub
  (github.com/xirefined/imguiscale).
- `report` lists xiwide too.
- For contributors: releases are their own step (`tools/release.sh release`); between them the version has a fourth
  number, raised by each change on main.
- For contributors: a pushed release tag makes the GitHub release (`.github/workflows/release.yml`, the same in
  every xirefined repo): the zip packed on GitHub, its SHA-256 and the notes, marked pre-release.
- ImGui's sizes are changed only while the game draws a frame, never from a command or the load, which Ashita runs on
  another thread. Changed from there, a size another addon had pushed while drawing its window could be kept as the
  normal one, leaving that size wrong until the next reload.

## 1.4.3 (2026-11-25)

- `update` says why a check failed (no connection, timed out), not "none published", and switched on it checks the same session.
- `report` lists xikeys.

## 1.4.2 (2026-11-24)

- Only the scales you set are kept: one worked out for a new screen size was saved as if chosen, and then no longer followed.
- A character's scale is applied at login even where the screen's size cannot be read.

## Earlier versions

Earlier changes are in the git history.
