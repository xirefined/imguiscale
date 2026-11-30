# Changelog

## Unreleased

- A little less work each frame: the screen's size is still checked every frame, but its name is made only when it
  changes.
- The update check costs a frame almost nothing once it is done: whether the release it found is newer than yours
  is worked out once, when it is read or found, not every frame, and whether you are in game is asked only while
  there is something to say (about 2 microseconds less a frame, in each of the suite's addons).
- Until you set a size, it starts at your system's own display scale for the monitor (on Windows, 125% is 1.25), not
  2.5, which was far too big on a 1080p screen. It isn't saved, so it follows the system until you set one; sizes
  you've set are kept as they are. Under Wine (macOS, Linux) that's Wine's own dpi setting, used only when it has been
  set (its default 96 starts at 2.5, as before). `report` shows the system's scale too.
- `/imguiscale system` makes this screen size follow your system's display scale: read again at each start, each
  change of screen and about once a second, so another monitor or a new setting is followed. A screen size not seen
  before, nearest to one that follows the system, follows it too. Setting a size stops it on that screen.
- While no size is set, the system's scale is followed the same way.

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
