--[[
* imguiscale - scales Ashita's ImGui windows (fonts and spacing) for high-DPI screens, where Ashita draws its
* windows at 1x (on a 4K screen at 300% Windows scaling, a fraction of the size the rest of Windows is).
*
*   /imguiscale [status] shows the build running and when it loaded, then the size in use
*   /imguiscale status all   the same, then what a bug report needs (the size saved, the system's)
*   /imguiscale help     its main commands, in one line
*   /imguiscale <n>      sets it (0.5 to 6), saved per character and screen size; e.g. /imguiscale 2.5, or as a
*                        percent, as Windows says it: /imguiscale 125%
*   /imguiscale + | -    steps it by 0.25
*   /imguiscale reset    back to 1
*   /imguiscale system   follow the system's own display scale (Windows' display setting, or Wine's dpi) on this
*                        screen size: read at each start and screen change, and about once a second; a size set ends it
*   /imguiscale report   what a bug report needs (no paths or names), on the clipboard and in report.txt
*   /imguiscale update [on|off|now]  the once-a-day check for a newer release on GitHub (it only tells you)
*
* Fonts: ImGui's FontScaleDpi (or FontGlobalScale on an older ImGui). Spacing and sizes: ImGui's ScaleAllSizes,
* when Ashita exposes it (otherwise only the text scales), always from a copy of the sizes taken at load, since
* ImGui rounds each scaled size down to whole pixels. Unloading the addon puts both back.
*
* Where no scale is set yet, it starts at the system's own display scale for the game window (Windows' display
* setting: 125% is 1.25; under Wine, on macOS or Linux, Wine's dpi when it is set), else one from the screen's
* height: 2.5 on a 4K screen (2160 high), as much smaller or bigger as the screen is, never under 1.
*
* Under VanaCore it stays off: VanaCore sizes its own windows (/vana) from the screen and scales any addon's window
* itself (/vana, Addons > Layout); a font scale on top doubled /vana's text inside its fixed layout.
--]]

addon.name      = 'imguiscale';
addon.author    = 'xirefined';
addon.version   = '1.5.0';
addon.desc      = 'Scales Ashita ImGui windows (fonts and spacing) for high-DPI screens.';
addon.link      = 'https://github.com/xirefined/imguiscale';

require 'common';
local chat      = require 'chat';
local imgui     = require 'imgui';
local settings  = require 'settings';
local update    = require 'xiupdate';
local report    = require 'xireport';   -- (the suite's /imguiscale report: what an issue needs, on the clipboard)
local ffi       = require 'ffi';
local style     = imgui.GetStyle();

local function say(m) print(chat.header(addon.name):append(chat.message(m))); end
-- a scale as a player reads it: 2.5, 1.25, 6 (not 2.50)
local function num(n) return (('%.2f'):format(n):gsub('0+$', ''):gsub('%.$', '')); end

-- (scale: the last one set, on any screen, none until one is; scales: one for each screen size, by '<width>x<height>')
local defaults = T{ scales = T{}, };
local FALLBACK, FALLBACK_H = 2.5, 2160;   -- (the starting scale where the system reports none: 2.5 at 2160 high)
local FOLLOW_FRAMES = 60;   -- (following the system: its scale looked at again every 60 frames, about a second)
for _, d in ipairs({ 'uint32_t GetDpiForWindow(void* hwnd);', 'void* GetModuleHandleA(const char* name);',
                     'void* GetProcAddress(void* mod, const char* name);', }) do pcall(ffi.cdef, d); end
local state = T{ settings = nil, screen = nil, applied = 1.0, font = nil, sizes = true, base = nil, };

-- VanaCore (its own Ashita layer: its addons' `vana` table is there). Its /vana window sizes its text and spacing
-- itself, from the screen's height (draw.lua's S() and PushFont at a size), and lays it out in those pixels: ImGui's
-- font scale multiplies its text again and it no longer fits. VanaCore scales an addon's window by drawing it bigger
-- (Addons > Layout), so imguiscale leaves ImGui's style alone there.
local vanacore = rawget(_G, 'vana') ~= nil;
local OFF = 'Off: VanaCore sizes its own windows, and scales any addon\'s window in /vana, Addons > Layout.';

-- The ImGuiStyle sizes ScaleAllSizes touches, across ImGui versions; ones this binding lacks are skipped. _MainScale
-- (ImGui 1.92) is not a size, but ScaleAllSizes multiplies it too: copied and put back with the sizes, it says the
-- scale in use, not every scale ever set multiplied together, and is back as it was after an unload.
local fields = T{
    'WindowPadding', 'WindowRounding', 'WindowMinSize', 'WindowBorderHoverPadding', 'ChildRounding',
    'PopupRounding', 'FramePadding', 'FrameRounding', 'ItemSpacing', 'ItemInnerSpacing', 'CellPadding',
    'TouchExtraPadding', 'IndentSpacing', 'ColumnsMinSpacing', 'ScrollbarSize', 'ScrollbarRounding',
    'ScrollbarPadding', 'GrabMinSize', 'GrabRounding', 'LogSliderDeadzone', 'ImageRounding', 'TabRounding',
    'TabMinWidthBase', 'TabMinWidthShrink', 'TabMinWidthForCloseButton', 'TabCloseButtonMinWidthSelected',
    'TabCloseButtonMinWidthUnselected', 'TabBarOverlineSize', 'TreeLinesRounding', 'DragDropTargetRounding',
    'DragDropTargetPadding', 'ColorMarkerSize', 'SeparatorTextPadding', 'DockingSeparatorSize',
    'DisplayWindowPadding', 'DisplaySafeAreaPadding', 'MouseCursorScale', '_MainScale',
};

-- The font scale: FontScaleDpi (ImGui 1.92+), else the IO's FontGlobalScale, else none (font = false).
local function font_target()
    local ok, v = pcall(function () return style.FontScaleDpi; end);
    if (ok and type(v) == 'number') then
        return T{ base = v, set = function (x) style.FontScaleDpi = x; end, };
    end
    local io;
    ok, io = pcall(imgui.GetIO);
    if (ok and io ~= nil) then
        ok, v = pcall(function () return io.FontGlobalScale; end);
        if (ok and type(v) == 'number') then
            return T{ base = v, set = function (x) io.FontGlobalScale = x; end, };
        end
    end
    return false;
end

-- Copies the style's sizes (numbers, and ImVec2s as { x, y }).
local function copy_sizes()
    local t = T{};
    fields:each(function (k)
        local ok, v = pcall(function () return style[k]; end);
        if (not ok or v == nil) then return; end
        if (type(v) == 'number') then
            t[k] = v;
        else
            local ok2, x, y = pcall(function () return v.x, v.y; end);
            if (ok2 and type(x) == 'number' and type(y) == 'number') then t[k] = T{ x, y, }; end
        end
    end);
    return t;
end

local function restore_sizes()
    state.base:each(function (v, k)
        pcall(function ()
            if (type(v) == 'number') then
                style[k] = v;
            else
                style[k].x = v[1];
                style[k].y = v[2];
            end
        end);
    end);
end

-- Writes scale f to ImGui's style. Only on the thread that draws (d3d_present), and the unload: Ashita runs load,
-- unload, commands and the settings library's callbacks on another thread, ImGui is not made for two threads, and
-- other addons push style values while they draw their windows (a copy taken then would keep a pushed value as the
-- original; a restore then would be undone by their pop). In d3d_present no other addon is in the middle of a window.
local function write(f)
    if (vanacore) then return; end
    if (state.font == nil) then state.font = font_target(); end
    if (state.font) then pcall(state.font.set, state.font.base * f); end
    if (state.base == nil) then state.base = copy_sizes(); end
    if (state.sizes) then
        restore_sizes();
        if (f ~= 1.0) then
            local ok = pcall(function () style:ScaleAllSizes(f); end);
            if (not ok) then state.sizes = false; restore_sizes(); end
        end
    end
    state.written = f;
end

-- Sets the scale; written to the style at the next frame (write). state.applied is the scale from now on, for the
-- commands and the report.
local function apply(f)
    state.applied = f;
    state.want = f;
end

-- A scale from anywhere (settings file, command): a number, not NaN, clamped to 0.5-6; nil when it is not one.
local function valid(v)
    local n = tonumber(v);
    if (n == nil or n ~= n or n == math.huge or n == -math.huge) then return nil; end   -- (nan, 1e309: not a scale)
    return math.max(0.5, math.min(6.0, n));
end

-- The screen (the game's picture) ImGui draws on, '<width>x<height>'; nil before its first frame. Read every frame,
-- so its name is made only when the size changes, and no closure is made for the pcall.
local seen = { w = nil, h = nil, key = nil, };
local function display_size() local d = imgui.GetIO().DisplaySize; return d.x, d.y; end
local function screen()
    local ok, w, h = pcall(display_size);
    if (not ok or type(w) ~= 'number' or type(h) ~= 'number' or w < 320 or h < 240) then return nil; end
    if (w ~= seen.w or h ~= seen.h) then seen.w, seen.h, seen.key = w, h, ('%dx%d'):format(w, h); end
    return seen.key, h;
end

-- Whether the game runs under Wine (macOS, Linux; CrossOver, Proton and the like): Wine's ntdll has wine_get_version.
local wine = nil;
local function on_wine()
    if (wine == nil) then
        local ok, yes = pcall(function ()
            local h = ffi.C.GetModuleHandleA('ntdll.dll');
            return h ~= nil and ffi.C.GetProcAddress(h, 'wine_get_version') ~= nil;
        end);
        wine = (ok and yes == true);
    end
    return wine;
end

-- The system's own display scale for the game window: its DPI over 96 (1.25 at 125%). On Windows, the display
-- setting for that monitor (Ashita runs per-monitor DPI aware). Under Wine it is Wine's own dpi setting (winecfg,
-- Graphics), not the desktop's scaling, and 96 unless set there, so 96 under Wine says nothing. nil where there is
-- none to read (no window yet, Windows older than 10 1607, Wine's unset 96). Asked only when needed, never every frame.
local function system_scale()
    local ok, dpi = pcall(function ()
        local hwnd = AshitaCore:GetProperties():GetFinalFantasyHwnd();
        return tonumber(ffi.C.GetDpiForWindow(ffi.cast('void*', hwnd)));
    end);
    if (not ok or type(dpi) ~= 'number' or dpi <= 0) then return nil; end
    if (dpi == 96 and on_wine()) then return nil; end
    return valid(math.floor(dpi / 96 * 20 + 0.5) / 20);
end

-- Where the system reports none: 2.5 on a 4K screen, in proportion to the screen's height (h, else the last one seen)
-- to a quarter, never under 1 (1.25 at 1080, 1.75 at 1440: 2.5 everywhere was far too big on a 1080p screen); 2.5
-- while no screen has been seen.
local function fallback(h)
    h = h or seen.h;
    if (type(h) ~= 'number' or h <= 0) then return FALLBACK; end
    return math.max(1, math.floor(FALLBACK * h / FALLBACK_H * 4 + 0.5) / 4);
end
-- Following the system: its scale, else the fallback for a screen h high.
local function system_or_fallback(h) return system_scale() or fallback(h); end

-- A choice kept in the settings: a scale, or SYSTEM (follow the system's own: read at each start and change of screen,
-- and again about once a second while it is the one in use, so another monitor or a new system setting is followed).
local SYSTEM = 'system';
local function chosen(v) if (v == SYSTEM) then return SYSTEM; end return valid(v); end

-- The scale for a screen, and whether it follows the system: the choice kept for it; else the one kept for the screen
-- nearest in height (a scale: as much smaller or bigger as this one is; the system's: the system's); else (settings
-- from before 1.4) the last one set; else (none set yet) the system's. Only a choice made on a screen is kept for it.
local function scale_for(key, h)
    local s = state.settings;
    if (type(s.scales) ~= 'table') then s.scales = T{}; end
    local c = chosen(s.scales[key]);
    if (c == SYSTEM) then return system_or_fallback(h), true; end
    if (c ~= nil) then return c, false; end
    local best, gap;
    for k, v in pairs(s.scales) do
        local kh = tonumber(tostring(k):match('^%d+x(%d+)$')); local kv = chosen(v);
        if (kh ~= nil and kh > 0 and kv ~= nil) then
            local g = math.abs(math.log(kh / h));
            if (gap == nil or g < gap) then
                best, gap = (kv == SYSTEM) and SYSTEM or math.floor(kv * h / kh * 20 + 0.5) / 20, g;
            end
        end
    end
    if (best == SYSTEM) then return system_or_fallback(h), true; end
    if (valid(best) ~= nil) then return valid(best), false; end
    local last = chosen(s.scale);
    if (last == nil or last == SYSTEM) then return system_or_fallback(h), true; end
    return last, false;
end

-- The last choice's scale, until the first frame tells the screen's size (or where it cannot be read).
local function last_scale(s)
    local c = chosen(s.scale);
    if (c == nil or c == SYSTEM) then return system_or_fallback(); end
    return c;
end

-- Sets, applies and saves a choice (a scale, or SYSTEM), for this screen. Made with no screen known yet (before the
-- first frame, or in the frame after a character's settings load), it is kept as pending, and the next frame keeps
-- it for the screen it finds: the size kept for that screen would otherwise replace the one just typed.
local function set_choice(c)
    state.settings.scale = c;
    if (state.screen ~= nil) then
        if (type(state.settings.scales) ~= 'table') then state.settings.scales = T{}; end
        state.settings.scales[state.screen] = c;
        state.pending = nil;
    else
        state.pending = c;
    end
    state.follow, state.tick = (c == SYSTEM), 0;
    apply(c == SYSTEM and system_or_fallback() or c);
    settings.save();
end

settings.register('settings', 'settings_update', function (s)
    if (s ~= nil) then
        state.settings = s;
        state.screen = nil;                    -- (another character's: this screen's looked up at the next frame)
        state.pending = nil;                   -- (a choice made before it was the last character's)
        apply(last_scale(s));
    end
    settings.save();
end);

ashita.events.register('load', 'load_cb', function ()
    update.start('xirefined/imguiscale');
    state.settings = settings.load(defaults);
    apply(last_scale(state.settings));
    state.loaded_at = os.date('%H:%M');
    -- (the one line at load)
    say(vanacore and ('%s off under VanaCore. /imguiscale for why.'):fmt(addon.version)
        or ('%s on. /imguiscale for its status.'):fmt(addon.version));
end);

-- The one write off the drawing thread: no frame comes after an unload. Only if the style was ever changed.
ashita.events.register('unload', 'unload_cb', function ()
    state.want = nil;
    if (state.written ~= nil) then write(1.0); end
end);

-- The report's lines: the size now and saved, the system's, and what this Ashita lets it scale. In /imguiscale report
-- and /imguiscale status all.
local function report_lines()
    local saved, sys = chosen(state.settings and state.settings.scale), system_scale();
    local l = { ('size: %s now, %s saved, system %s%s%s'):fmt(num(state.applied),
        saved == SYSTEM and 'system' or (saved and num(saved)) or 'none', sys and num(sys) or 'none',
        state.follow and ', following the system' or '', on_wine() and ', under Wine' or '') };
    if (vanacore) then l[2] = 'off: under VanaCore';
    elseif (not state.sizes) then l[2] = 'scaled: text only, this Ashita has no ScaleAllSizes';
    elseif (state.font == false) then l[2] = 'scaled: sizes only, no font scale found in this ImGui'; end
    return l;
end

-- Where a size followed from the system comes from, as the player sets it: Windows' display scale, Wine's dpi, or
-- (the system reports none) the screen's height.
local function from()
    if (system_scale() == nil) then return 'the screen\'s height'; end
    return on_wine() and 'Wine\'s dpi' or 'Windows\' display scale';
end

-- /imguiscale (status): the build line, then what a player needs (the size, and what this Ashita can't scale): a line
-- each. status all adds the report's lines.
local function status(all)
    -- (the build running, and since when: a picture or measurement checked against a change is of the build that has it)
    say(('%s, loaded at %s.'):fmt(addon.version, state.loaded_at or '?'));
    if (vanacore) then
        say(OFF);
        if (all) then for _, l in ipairs(report_lines()) do say(l); end end
        return;
    end
    say(('Size: %s%s.'):fmt(num(state.applied), state.follow and (', from ' .. from()) or ''));
    if (not state.sizes) then say('Text only. This Ashita can\'t scale the spacing.');
    elseif (state.font == false) then say('Spacing only. This ImGui has no font scale.'); end
    if (all) then for _, l in ipairs(report_lines()) do say(l); end end
end

-- help: one line of the main commands, and where every one is; a word it does not know is named
local function help(word)
    say(('%sType /imguiscale <0.5 to 6>, +, -, reset or system. Every command is in the README\'s Commands.'):fmt(
        word and ('"%s" isn\'t a size or command. '):fmt(word) or ''));
end

ashita.events.register('command', 'command_cb', function (e)
    local args = e.command:args();
    if (#args == 0 or args[1]:lower() ~= '/imguiscale') then return; end
    e.blocked = true;
    local a = (args[2] or ''):lower();
    if (update.command({ a, args[3] and args[3]:lower() }, say)) then return; end
    if (a == 'report') then
        say(report.run({ name = 'imguiscale', version = addon.version, dir = addon.path, lines = report_lines() }));
        return;
    end
    if (a == '' or a == 'status') then
        local w = a == 'status' and (args[3] or ''):lower() or '';
        if (w ~= '' and w ~= 'all') then say('/imguiscale status takes all, or nothing.'); return; end
        status(w == 'all');
        return;
    end
    if (a == 'help') then help(); return; end
    if (vanacore) then   -- (a size, a step, reset, system, or a mistyped word: none changes anything here)
        say(OFF);
        return;
    end
    local n;
    if (a == 'reset') then n = 1.0;
    elseif (a == '+') then n = valid(state.applied + 0.25);
    elseif (a == '-') then n = valid(state.applied - 0.25);
    elseif (a == 'system') then
        if (system_scale() == nil) then
            say(on_wine()
                and 'Couldn\'t follow the system: Wine\'s dpi is the default 96. Set it in winecfg, Graphics, or type /imguiscale <0.5 to 6>.'
                or 'Couldn\'t follow the system: it reports no display scale here. Type /imguiscale <0.5 to 6> instead.');
            return;
        end
        set_choice(SYSTEM);
        say(('Size: %s, from %s.'):fmt(num(state.applied), from()));
        return;
    else
        local pct = tonumber(a:match('^(.+)%%$') or '');   -- ('125%', as Windows says it: 1.25)
        if (pct ~= nil) then n = valid(pct / 100); else n = valid(a); end
    end
    if (n == nil) then help(args[2]); return; end
    set_choice(n);
    say(('Size: %s.'):fmt(num(n)));
end);

ashita.events.register('d3d_present', 'present_cb', function ()
    update.step();
    local key, h = screen();
    if (key ~= nil and key ~= state.screen and state.settings ~= nil) then
        state.screen = key;
        local n, follows = scale_for(key, h);  -- (one worked out from another screen's is not kept: it follows that one)
        state.follow, state.tick = follows, 0;
        -- (one chosen since the screen was last known: kept for this one; none kept yet but one set: settings from
        -- before 1.4, which goes to the screen it is first used on; none set at all: the system's scale, applied and
        -- not kept)
        local last = chosen(state.settings.scale);
        if (state.pending ~= nil) then set_choice(state.pending);
        elseif (next(state.settings.scales) == nil and last ~= nil) then set_choice(last);
        elseif (n ~= state.applied) then apply(n); end
    elseif (state.follow) then   -- (following the system: its scale looked at again about once a second)
        state.tick = state.tick + 1;
        if (state.tick >= FOLLOW_FRAMES) then
            state.tick = 0;
            local n = system_or_fallback();
            if (n ~= state.applied) then apply(n); end
        end
    end
    if (state.want ~= nil) then   -- (asked for since the last frame: by a command, the load, a character's settings)
        local f = state.want;
        state.want = nil;
        if (f ~= state.written) then write(f); end
    end
end);
