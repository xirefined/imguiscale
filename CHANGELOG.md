# Changelog

## 1.4.2 (2026-11-24)

- Only the scales you set are kept: one worked out for a new screen size was saved as if chosen, and then no longer followed.
- A character's scale is applied at login even where the screen's size cannot be read.

## 1.4.1 (2026-11-24)

- `/imguiscale report` lists the addons loaded, and takes out names and folders with spaces whole.

## 1.4.0 (2026-11-24)

- A scale for each screen size: the one set at 3840x2160 and the one set at 2560x1440 are kept apart, and the right one
  is used when the screen (or the game's resolution) changes. On a new screen size the scale starts from the nearest
  one's, in proportion. A scale saved before 1.4 goes to the screen it is first used on.

## 1.3.1 (2026-10-30)

- `/imguiscale report`: what a bug report needs, copied to the clipboard and saved to report.txt: the versions
  (imguiscale, Ashita, the game's build, Windows or Wine), the CPU, which Direct3D 8 the game runs on, the suite's
  DLLs and the addons loaded, the scale, and Ashita's last logged errors. No paths and no names (xireport.lua, the
  same in every addon of the suite; tests/test_xireport.lua). GitHub issues open on a form asking for it.

- A scale that is not a finite number (`1e309`) is refused, as `nan` was, instead of becoming 6.
- The usage line lists `update`.

## 1.3 (2026-10-30)

- Says in the chat when a newer imguiscale is out on GitHub (`/imguiscale update [on | off | now]`): checked at
  most once a day, before you are in game or behind a zone's loading screen, with GitHub's certificate checked
  against Windows' trusted roots. It only reads the version number (xiupdate.lua, the same in every suite addon).

## 1.2 (2026-10-29)

- Changing the scale, or unloading, no longer wears the spacing and sizes down: ImGui rounds each scaled size down
  to whole pixels, so they are now scaled from a copy taken at load instead of from the last scale, and unloading
  puts the copy back exactly.
- `/imguiscale +` and `-` step the scale by 0.25; `/imguiscale reset` puts it back to 1.
- A scale in the settings file that is not a number falls back to 2.5, and any scale is kept to 0.5-6.
- Loads on an Ashita whose ImGui has no `FontScaleDpi` (text scales through `FontGlobalScale` there).
- `tools/release.sh` checks the Lua with LuaJIT in WSL when there is none on the PATH, as `install.ps1` does.

## 1.1 (2026-10-28)

- Its own project, renamed from uiscale: the addon is `imguiscale`, its command `/imguiscale`. Settings saved by
  uiscale carry over by copying `config\addons\uiscale` to `config\addons\imguiscale`.
- MIT licence, install and release scripts.

## 1.0 (2026-10-21)

- `/uiscale <n>` scales Ashita's ImGui fonts (FontScaleDpi) and sizes (ScaleAllSizes), saved per character.
