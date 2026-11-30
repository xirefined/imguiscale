--[[
* imguiscale - scales Ashita's ImGui windows (fonts and spacing) for high-DPI screens, where Ashita draws its
* windows at 1x (on a 4K screen at 300% Windows scaling, a fraction of the size the rest of Windows is).
*
*   /imguiscale          shows the current scale
*   /imguiscale <n>      sets it (0.5 to 6), saved per character and screen size; e.g. /imguiscale 2.5
*   /imguiscale + | -    steps it by 0.25
*   /imguiscale reset    back to 1
*   /imguiscale report   what a bug report needs (no paths or names), on the clipboard and in report.txt
*   /imguiscale update [on|off|now]  the once-a-day check for a newer release on GitHub (it only tells you)
*
* Fonts: ImGui's FontScaleDpi (or FontGlobalScale on an older ImGui). Spacing and sizes: ImGui's ScaleAllSizes,
* when Ashita exposes it (otherwise only the text scales), always from a copy of the sizes taken at load, since
* ImGui rounds each scaled size down to whole pixels. Unloading the addon puts both back.
*
* Where no scale is set yet, it starts at Windows' own scale for the game window (its display setting: 125% is 1.25).
--]]

addon.name      = 'imguiscale';
addon.author    = 'petreman';
addon.version   = '1.5.0.3';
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

-- (scale: the last one set, on any screen, none until one is; scales: one for each screen size, by '<width>x<height>')
local defaults = T{ scales = T{}, };
local FALLBACK = 2.5;   -- (the starting scale where Windows cannot say its own)
pcall(ffi.cdef, 'uint32_t GetDpiForWindow(void* hwnd);');
local state = T{ settings = nil, screen = nil, applied = 1.0, font = nil, sizes = true, base = nil, };

-- The ImGuiStyle sizes ScaleAllSizes touches, across ImGui versions; ones this binding lacks are skipped.
local fields = T{
    'WindowPadding', 'WindowRounding', 'WindowMinSize', 'WindowBorderHoverPadding', 'ChildRounding',
    'PopupRounding', 'FramePadding', 'FrameRounding', 'ItemSpacing', 'ItemInnerSpacing', 'CellPadding',
    'TouchExtraPadding', 'IndentSpacing', 'ColumnsMinSpacing', 'ScrollbarSize', 'ScrollbarRounding',
    'ScrollbarPadding', 'GrabMinSize', 'GrabRounding', 'LogSliderDeadzone', 'ImageRounding', 'TabRounding',
    'TabMinWidthBase', 'TabMinWidthShrink', 'TabMinWidthForCloseButton', 'TabCloseButtonMinWidthSelected',
    'TabCloseButtonMinWidthUnselected', 'TabBarOverlineSize', 'TreeLinesRounding', 'DragDropTargetRounding',
    'DragDropTargetPadding', 'ColorMarkerSize', 'SeparatorTextPadding', 'DockingSeparatorSize',
    'DisplayWindowPadding', 'DisplaySafeAreaPadding', 'MouseCursorScale',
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

local function apply(f)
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
    state.applied = f;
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

-- Windows' own scale for the game window: its DPI over 96 (1.25 at 125%), as set in Windows' display settings for
-- that monitor; nil where Windows cannot say (no window yet, or Windows older than 10 1607). Asked only when a
-- starting scale is needed, never every frame.
local function windows_scale()
    local ok, dpi = pcall(function ()
        local hwnd = AshitaCore:GetProperties():GetFinalFantasyHwnd();
        return tonumber(ffi.C.GetDpiForWindow(ffi.cast('void*', hwnd)));
    end);
    if (not ok or type(dpi) ~= 'number' or dpi <= 0) then return nil; end
    return valid(math.floor(dpi / 96 * 20 + 0.5) / 20);
end

-- The scale where none is set: Windows' own, else 2.5.
local function start_scale() return windows_scale() or FALLBACK; end

-- The scale for a screen: the one set on it; else the one set on the screen nearest in height, as much smaller or
-- bigger as this one is; else (settings from before 1.4) the last one set, kept for this screen; else (none set yet)
-- Windows' own scale, not kept: it follows Windows until a scale is set.
local function scale_for(key, h)
    local s = state.settings;
    if (type(s.scales) ~= 'table') then s.scales = T{}; end
    local n = valid(s.scales[key]);
    if (n ~= nil) then return n, true; end
    local best, gap;
    for k, v in pairs(s.scales) do
        local kh = tonumber(tostring(k):match('^%d+x(%d+)$')); local kv = valid(v);
        if (kh ~= nil and kh > 0 and kv ~= nil) then
            local g = math.abs(math.log(kh / h));
            if (gap == nil or g < gap) then best, gap = math.floor(kv * h / kh * 20 + 0.5) / 20, g; end
        end
    end
    return valid(best) or valid(s.scale) or start_scale(), false;
end

-- Sets, applies and saves the scale.
local function set_scale(n)
    state.settings.scale = n;
    if (state.screen ~= nil) then
        if (type(state.settings.scales) ~= 'table') then state.settings.scales = T{}; end
        state.settings.scales[state.screen] = n;
    end
    apply(n);
    settings.save();
end

settings.register('settings', 'settings_update', function (s)
    if (s ~= nil) then
        state.settings = s;
        state.screen = nil;                    -- (another character's: this screen's looked up at the next frame)
        apply(valid(s.scale) or start_scale());   -- (until then, or where the screen's size cannot be read)
    end
    settings.save();
end);

ashita.events.register('load', 'load_cb', function ()
    update.start('xirefined/imguiscale');
    state.settings = settings.load(defaults);
    apply(valid(state.settings.scale) or start_scale());   -- (until the first frame tells the screen's size)
end);

ashita.events.register('unload', 'unload_cb', function ()
    apply(1.0);
end);

ashita.events.register('command', 'command_cb', function (e)
    local args = e.command:args();
    if (#args == 0 or args[1]:lower() ~= '/imguiscale') then return; end
    e.blocked = true;
    local a = (args[2] or ''):lower();
    if (update.command({ a, args[3] and args[3]:lower() }, function (m) print(chat.header(addon.name):append(chat.message(m))); end)) then return; end
    if (a == 'report') then
        local saved, win = valid(state.settings and state.settings.scale), windows_scale();
        local lines = { ('scale %.2f now, %s saved, Windows %s%s'):fmt(state.applied, saved and ('%.2f'):fmt(saved) or 'none',
            win and ('%.2f'):fmt(win) or 'unknown',
            (not state.sizes and '; text only (this Ashita does not expose ScaleAllSizes)')
            or (not state.font and '; sizes only (no font scale found in this ImGui)') or '') };
        print(chat.header(addon.name):append(chat.message(report.run({ name = 'imguiscale', version = addon.version, dir = addon.path, lines = lines }))));
        return;
    end
    local n;
    if (a == 'reset') then n = 1.0;
    elseif (a == '+') then n = valid(state.applied + 0.25);
    elseif (a == '-') then n = valid(state.applied - 0.25);
    else n = valid(a); end
    if (n == nil) then
        print(chat.header(addon.name):append(chat.message(('Scale %.2f%s. Usage: /imguiscale <0.5 to 6> | + | - | reset | report | update [on|off|now]'):fmt(state.applied,
            (not state.sizes and ' (text only: this Ashita does not expose ScaleAllSizes)')
            or (not state.font and ' (sizes only: no font scale found in this ImGui)') or ''))));
        return;
    end
    set_scale(n);
    print(chat.header(addon.name):append(chat.message(('Scale set to %.2f.'):fmt(n))));
end);

ashita.events.register('d3d_present', 'present_cb', function ()
    update.step();
    local key, h = screen();
    if (key ~= nil and key ~= state.screen and state.settings ~= nil) then
        state.screen = key;
        local n = scale_for(key, h);           -- (one worked out from another screen's is not kept: it follows that one)
        -- (none kept yet but one set: settings from before 1.4, whose one scale goes to the screen it is first used on;
        -- none set at all: Windows' scale, applied and not kept)
        if (next(state.settings.scales) == nil and valid(state.settings.scale) ~= nil) then set_scale(n);
        elseif (n ~= state.applied) then apply(n); end
    end
end);
