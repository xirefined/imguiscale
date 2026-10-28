--[[
* imguiscale - scales Ashita's ImGui windows (fonts and spacing) for high-DPI screens, where Ashita draws its
* windows at 1x (on a 4K screen at 300% Windows scaling, a fraction of the size the rest of Windows is).
* (It was uiscale, a local addon, until 1.1.)
*
*   /imguiscale          shows the current scale
*   /imguiscale <n>      sets it (0.5 to 6), saved per character; e.g. /imguiscale 2.5
*
* Fonts: ImGui's FontScaleDpi. Spacing and sizes: ImGui's ScaleAllSizes, when Ashita exposes it
* (otherwise only the text scales). Unloading the addon puts both back.
--]]

addon.name      = 'imguiscale';
addon.author    = 'petreman';
addon.version   = '1.1';
addon.desc      = 'Scales Ashita ImGui windows (fonts and spacing) for high-DPI screens.';
addon.link      = 'https://github.com/petreman/imguiscale';

require 'common';
local chat      = require 'chat';
local imgui     = require 'imgui';
local settings  = require 'settings';
local style     = imgui.GetStyle();

local defaults = T{ scale = 2.5, };
local state = T{ settings = nil, applied = 1.0, baseFont = nil, sizes = true, };

local function apply(f)
    if (state.baseFont == nil) then state.baseFont = style.FontScaleDpi; end
    style.FontScaleDpi = state.baseFont * f;
    local rel = f / state.applied;
    if (state.sizes and rel ~= 1.0) then
        local ok = pcall(function () style:ScaleAllSizes(rel); end);
        if (not ok) then state.sizes = false; end
    end
    state.applied = f;
end

settings.register('settings', 'settings_update', function (s)
    if (s ~= nil) then
        state.settings = s;
        apply(s.scale);
    end
    settings.save();
end);

ashita.events.register('load', 'load_cb', function ()
    state.settings = settings.load(defaults);
    apply(state.settings.scale);
end);

ashita.events.register('unload', 'unload_cb', function ()
    apply(1.0);
end);

ashita.events.register('command', 'command_cb', function (e)
    local args = e.command:args();
    if (#args == 0 or args[1]:lower() ~= '/imguiscale') then return; end
    e.blocked = true;
    local n = tonumber(args[2] or '');
    if (n == nil) then
        print(chat.header(addon.name):append(chat.message(('Scale %.2f%s. Usage: /imguiscale <0.5 to 6>'):fmt(state.applied,
            state.sizes and '' or ' (text only: this Ashita does not expose ScaleAllSizes)'))));
        return;
    end
    n = math.max(0.5, math.min(6.0, n));
    state.settings.scale = n;
    apply(n);
    settings.save();
    print(chat.header(addon.name):append(chat.message(('Scale set to %.2f.'):fmt(n))));
end);
