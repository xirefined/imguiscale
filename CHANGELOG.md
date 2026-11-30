# Changelog

## Unreleased

- Links, the update check and `/imguiscale report` point at the xirefined organisation on GitHub
  (github.com/xirefined/imguiscale).
- `report` lists xiwide too.
- For contributors: releases are their own step (`tools/release.sh release`); between them the version has a fourth
  number, raised by each change on main.

## 1.4.3 (2026-11-25)

- `update` says why a check failed (no connection, timed out), not "none published", and switched on it checks the same session.
- `report` lists xikeys.

## 1.4.2 (2026-11-24)

- Only the scales you set are kept: one worked out for a new screen size was saved as if chosen, and then no longer followed.
- A character's scale is applied at login even where the screen's size cannot be read.

## Earlier versions

Earlier changes are in the git history.
