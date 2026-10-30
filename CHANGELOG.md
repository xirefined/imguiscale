# Changelog

## 1.3.1 (2026-10-30)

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
