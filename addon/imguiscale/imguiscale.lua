--[[
* imguiscale - scales Ashita's ImGui windows (fonts and spacing) for high-DPI screens, where Ashita draws its
* windows at 1x (on a 4K screen at 300% Windows scaling, a fraction of the size the rest of Windows is).
* (It was uiscale, a local addon, until 1.1.)
*
*   /imguiscale          shows the current scale
*   /imguiscale <n>      sets it (0.5 to 6), saved per character; e.g. /imguiscale 2.5
*   /imguiscale + | -    steps it by 0.25
*   /imguiscale reset    back to 1
*   /imguiscale report   what a bug report needs (no paths or names), on the clipboard and in report.txt
*   /imguiscale update [on|off|now]  the once-a-day check for a newer release on GitHub (it only tells you)
*
* Fonts: ImGui's FontScaleDpi (or FontGlobalScale on an older ImGui). Spacing and sizes: ImGui's ScaleAllSizes,
* when Ashita exposes it (otherwise only the text scales), always from a copy of the sizes taken at load, since
* ImGui rounds each scaled size down to whole pixels. Unloading the addon puts both back.
--]]

addon.name      = 'imguiscale';
addon.author    = 'petreman';
addon.version   = '1.3.1';
addon.desc      = 'Scales Ashita ImGui windows (fonts and spacing) for high-DPI screens.';
addon.link      = 'https://github.com/petreman/imguiscale';

require 'common';
local chat      = require 'chat';
local imgui     = require 'imgui';
local settings  = require 'settings';
local update    = require 'xiupdate';
local report    = require 'xireport';   -- (the suite's /imguiscale report: what an issue needs, on the clipboard)
local style     = imgui.GetStyle();

local defaults = T{ scale = 2.5, };
local state = T{ settings = nil, applied = 1.0, font = nil, sizes = true, base = nil, };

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

-- Sets, applies and (unless told not to) saves the scale.
local function set_scale(n, nosave)
    state.settings.scale = n;
    apply(n);
    if (not nosave) then settings.save(); end
end

settings.register('settings', 'settings_update', function (s)
    if (s ~= nil) then
        state.settings = s;
        set_scale(valid(s.scale) or defaults.scale, true);
    end
    settings.save();
end);

ashita.events.register('load', 'load_cb', function ()
    update.start('petreman/imguiscale');
    state.settings = settings.load(defaults);
    local n = valid(state.settings.scale);
    set_scale(n or defaults.scale, n ~= nil);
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
        local lines = { ('scale %.2f now, %.2f saved%s'):fmt(state.applied, state.settings and state.settings.scale or 0,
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
end);
