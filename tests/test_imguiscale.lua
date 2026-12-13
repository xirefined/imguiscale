--[[
* The addon's own logic, without the game: imguiscale.lua loaded with stand-ins for Ashita's modules (common, chat,
* imgui, settings) and the suite's two (xiupdate, xireport). Checks the scale copy and restore, the clamp, the per-screen
* scales and the fallback when ScaleAllSizes is missing.
*   luajit test_imguiscale.lua      (from tests/; run.sh runs it)
--]]

local fails, checks = 0, 0;
local function check(ok, what)
    checks = checks + 1;
    if (not ok) then fails = fails + 1; io.write('FAIL ' .. what .. '\n'); end   -- (not print: the addon's stand-in takes it)
end
local function near(a, b) return type(a) == 'number' and type(b) == 'number' and math.abs(a - b) < 1e-6; end

-- Ashita's common: T{} tables with :each(fn(v, k)), string:fmt, string:args
local tmeta = { __index = {} };
tmeta.__index.each = function (t, fn) for k, v in pairs(t) do fn(v, k); end end;
function T(t) return setmetatable(t or {}, tmeta); end
string.fmt = string.format;
string.args = function (s) local a = {}; for w in s:gmatch('%S+') do a[#a + 1] = w; end return a; end

-- an ImGui style with sizes: ScaleAllSizes truncates each, as ImGui does, and multiplies _MainScale (ImGui 1.92)
local function new_style(with_scale_all)
    local s = { FontScaleDpi = 1.0, WindowRounding = 7, ScrollbarSize = 14, IndentSpacing = 21,
                WindowPadding = { x = 8, y = 8 }, ItemSpacing = { x = 8, y = 4 }, _MainScale = 1.0, };
    if (with_scale_all) then
        s.ScaleAllSizes = function (self, f)
            for k, v in pairs(self) do
                if (k == '_MainScale') then self[k] = v * f;
                elseif (type(v) == 'number' and k ~= 'FontScaleDpi') then self[k] = math.floor(v * f);
                elseif (type(v) == 'table') then v.x, v.y = math.floor(v.x * f), math.floor(v.y * f); end
            end
        end;
    end
    return s;
end

-- loads the addon afresh with its stand-ins; returns its callbacks and the stand-ins' state
local function load_addon(opts)
    opts = opts or {};
    local env = { style = new_style(opts.scale_all ~= false), display = opts.display, saved = 0, printed = {}, cb = {},
                  stored = opts.stored, dpi = opts.dpi, wine = opts.wine, };
    local mods = {
        common = true,
        chat = { header = function (n) return { append = function (_, m) return n .. ': ' .. m; end }; end,
                 message = function (m) return m; end, },
        imgui = { GetStyle = function () return env.style; end,
                  GetIO = function () return { DisplaySize = env.display and { x = env.display[1], y = env.display[2] } or nil }; end, },
        settings = { register = function (_, _, fn) env.settings_cb = fn; end,
                     load = function (d) local s = T{}; for k, v in pairs(env.stored or d) do s[k] = v; end
                         if (type(s.scales) ~= 'table') then s.scales = T{}; end env.settings = s; return s; end,
                     save = function () env.saved = env.saved + 1; end, },
        xiupdate = { start = function () end, step = function () end, command = function () return false; end, },
        xireport = { run = function (o) env.report = o.lines; return 'report'; end, },
        -- the system's DPI for the game window: env.dpi (nil: none to read, as GetDpiForWindow's 0); env.wine: under Wine
        ffi = { cdef = function () end, cast = function (_, v) return v; end,
                C = { GetDpiForWindow = function (hwnd) return (hwnd == 0x1234 and env.dpi) or 0; end,
                      GetModuleHandleA = function (n) return n == 'ntdll.dll' and 0x77 or nil; end,
                      GetProcAddress = function (h, n) return (h == 0x77 and n == 'wine_get_version' and env.wine) and 0x88 or nil; end, }, },
    };
    _G.AshitaCore = { GetProperties = function () return { GetFinalFantasyHwnd = function () return 0x1234; end }; end, };
    _G.require = function (n) if (mods[n] == nil) then error('unexpected require ' .. n); end return mods[n]; end
    _G.addon = { path = './' };
    _G.ashita = { events = { register = function (ev, _, fn) env.cb[ev] = fn; end, }, };
    _G.print = function (m) env.printed[#env.printed + 1] = m; end
    _G.vana = opts.vana and {} or nil   -- (VanaCore's addons' table: imguiscale stays off there)
    local f = assert(loadfile('../addon/imguiscale/imguiscale.lua'));
    f();
    -- Ashita runs load and commands on another thread than the one drawing: the style may change only in d3d_present,
    -- so each helper runs the frame after it (cmd_only and opts.no_frame leave it out)
    env.cb.load();
    if (not opts.no_frame) then env.cb.d3d_present(); end
    env.cmd_only = function (c) local e = { command = c, blocked = false }; env.cb.command(e); return e.blocked; end
    env.cmd = function (c) local b = env.cmd_only(c); env.cb.d3d_present(); return b; end
    return env;
end

-- the style as text, to see whether anything in it changed
local function snap(s)
    local keys, out = {}, {};
    for k in pairs(s) do if (type(s[k]) ~= 'function') then keys[#keys + 1] = k; end end
    table.sort(keys);
    for _, k in ipairs(keys) do local v = s[k]; out[#out + 1] = k .. '=' .. (type(v) == 'table' and (v.x .. ',' .. v.y) or tostring(v)); end
    return table.concat(out, ' ');
end

-- 1. at load: the default 2.5, fonts and sizes from the copy taken at load
local e = load_addon();
check(near(e.style.FontScaleDpi, 2.5), 'load: font scale 2.5');
check(e.style.WindowRounding == math.floor(7 * 2.5) and e.style.WindowPadding.x == math.floor(8 * 2.5), 'load: sizes scaled from the copy');

-- 2. scale changes never compound ImGui's rounding: each from the copy taken at load
e.cmd('/imguiscale 1.7'); e.cmd('/imguiscale 3');
check(e.style.WindowRounding == math.floor(7 * 3) and e.style.ItemSpacing.y == math.floor(4 * 3), 'set 3 after 1.7: from the copy');
check(near(e.style.FontScaleDpi, 3), 'set 3: font');
check(near(e.settings.scale, 3) and e.saved > 0, 'set 3: saved');

-- 3. + and - step by 0.25; reset is 1; the clamp is 0.5 to 6
e.cmd('/imguiscale +'); check(near(e.settings.scale, 3.25), '+ steps 0.25');
e.cmd('/imguiscale -'); e.cmd('/imguiscale -'); check(near(e.settings.scale, 2.75), '- steps 0.25');
e.cmd('/imguiscale 99'); check(near(e.settings.scale, 6), '99 clamps to 6');
e.cmd('/imguiscale 0.1'); check(near(e.settings.scale, 0.5), '0.1 clamps to 0.5');
e.cmd('/imguiscale 125%'); check(near(e.settings.scale, 1.25) and e.printed[#e.printed] == 'imguiscale: Size: 1.25.', '125% is 1.25: ' .. tostring(e.printed[#e.printed]));
e.cmd('/imguiscale 2.5'); check(e.printed[#e.printed] == 'imguiscale: Size: 2.5.', 'a scale said as a player reads it (2.5, not 2.50): ' .. tostring(e.printed[#e.printed]));
e.cmd('/imguiscale 1000%'); check(near(e.settings.scale, 6), '1000% clamps to 6');
local before = e.settings.scale;
e.cmd('/imguiscale nan'); check(near(e.settings.scale, before), 'nan is not a scale');
e.cmd('/imguiscale abc%'); check(near(e.settings.scale, before), 'abc% is not a scale');
e.cmd('/imguiscale Sytem');
check(tostring(e.printed[#e.printed]):find('"Sytem" isn\'t a size or command. Type /imguiscale', 1, true) and near(e.settings.scale, before), 'a mistyped word is named: ' .. tostring(e.printed[#e.printed]));
e.cmd('/imguiscale');
check(not tostring(e.printed[#e.printed]):find('isn\'t a size', 1, true), '/imguiscale alone: no word named');
e.cmd('/imguiscale 1e309'); check(near(e.settings.scale, before), '1e309 is not a scale');
check(e.cmd('/imguiscale'), 'its command is blocked');
check(not e.cmd('/other 2'), 'another command is left alone');
e.cmd('/imguiscale reset'); check(near(e.settings.scale, 1) and e.style.WindowRounding == 7, 'reset: 1, the sizes as at load');

-- 4. unload puts everything back exactly
e.cmd('/imguiscale 2'); e.cmd('/imguiscale 3'); e.cmd('/imguiscale 2'); e.cmd('/imguiscale 1.25');
check(near(e.style._MainScale, 1.25), '_MainScale: the scale in use, not every one set multiplied (' .. tostring(e.style._MainScale) .. ')');
e.cmd('/imguiscale 2.6'); e.cb.unload();
check(near(e.style.FontScaleDpi, 1) and e.style.WindowRounding == 7 and e.style.WindowPadding.x == 8 and
    e.style.ItemSpacing.y == 4 and e.style.IndentSpacing == 21, 'unload: the sizes and font as they were');
check(near(e.style._MainScale, 1), 'unload: _MainScale as it was');

-- 4b. the style is changed only at a frame (the drawing thread), never from the load, a command or a character's settings
e = load_addon({ no_frame = true });
local untouched = snap(e.style);
check(snap(e.style) == untouched and near(e.style.FontScaleDpi, 1), 'load: nothing written before the first frame');
e.cmd_only('/imguiscale'); check(not tostring(e.printed[#e.printed]):find('sizes only', 1, true), 'before the first frame: not called sizes only');
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2.5) and e.style.WindowRounding == math.floor(7 * 2.5), 'load: written at the first frame');
local at = snap(e.style);
e.cmd_only('/imguiscale 3'); e.cmd_only('/imguiscale +');
check(snap(e.style) == at, 'commands: nothing written until the frame');
check(near(e.settings.scale, 3.25), 'commands: saved at once, + from the 3 just set');
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 3.25) and e.style.WindowRounding == math.floor(7 * 3.25), 'commands: written at the frame, from the copy');
at = snap(e.style);
e.settings_cb(T{ scale = 1.5, scales = T{} });
check(snap(e.style) == at, 'another character\'s settings: nothing written until the frame');
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.5), 'another character\'s settings: written at the frame');
-- unloaded before any frame: the style was never touched, and is left alone
e = load_addon({ no_frame = true });
e.style.WindowRounding = 99;   -- (as another addon's pushed value would be)
e.cb.unload();
check(e.style.WindowRounding == 99 and near(e.style.FontScaleDpi, 1), 'unload before any frame: nothing written');
-- a command and an unload before the frame: everything as it was at load
e = load_addon();
e.cmd_only('/imguiscale 4'); e.cb.unload();
check(near(e.style.FontScaleDpi, 1) and e.style.WindowRounding == 7 and e.style.WindowPadding.x == 8, 'command then unload: all back');

-- 5. per screen: a screen of its own keeps its own; a new one follows the nearest in height
e = load_addon({ display = { 2560, 1440 }, stored = { scale = 2.5, scales = T{ ['3840x2160'] = 3 } } });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2), '1440 from 2160\'s 3: 2');
check(e.settings.scales['2560x1440'] == nil, 'a worked-out scale is not kept for the screen');
e.cmd('/imguiscale 2.25');
check(near(e.settings.scales['2560x1440'], 2.25) and near(e.settings.scales['3840x2160'], 3), 'set on 1440: its own, 2160 kept');
-- the screen is looked at every frame: the same size changes nothing; a new size is followed, and back again
local saves = e.saved;
e.cb.d3d_present(); e.cb.d3d_present();
check(e.saved == saves and near(e.style.FontScaleDpi, 2.25), 'same screen: nothing done again');
e.display = { 3840, 2160 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 3), 'screen changed to 2160: its own 3');
e.display = { 2560, 1440 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2.25), 'screen back to 1440: its own 2.25');
e.display = { 200, 100 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2.25), 'a size too small to be the screen: left as it was');
-- settings from before 1.4 (no scales): the one scale goes to the first screen it is used on
e = load_addon({ display = { 1920, 1080 }, stored = { scale = 1.75 } });
e.cb.d3d_present();
check(near(e.settings.scales['1920x1080'], 1.75), 'old settings: the scale kept for the first screen');

-- 5b. none set yet: the system's own scale, followed and not kept until one is set
e = load_addon({ display = { 2560, 1440 }, dpi = 120 });
check(near(e.style.FontScaleDpi, 1.25), "none set: the system's 125% at load");
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.25), "none set: the system's 125% on the first frame");
check(next(e.settings.scales) == nil and e.settings.scale == nil, "none set: the system's scale is not kept");
e.dpi = 192; e.display = { 3840, 2160 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2), 'none set, another screen at 200%: 2');
e.cmd('/imguiscale report');
check(type(e.report) == 'table' and tostring(e.report[1]):find('none saved, system 2,', 1, true) ~= nil, "report: none saved, the system's scale");
e.cmd('/imguiscale 2.5');
check(near(e.settings.scales['3840x2160'], 2.5) and near(e.settings.scale, 2.5), 'one set: kept for its screen');
e.display = { 2560, 1440 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.65), 'once one is set, a new screen follows it by height (2.5 x 1440 / 2160)');
-- /imguiscale system: this screen follows the system's scale; other screens' choices left alone
e.dpi = 120; e.cmd('/imguiscale system');
check(near(e.style.FontScaleDpi, 1.25) and e.settings.scales['2560x1440'] == 'system' and near(e.settings.scales['3840x2160'], 2.5)
    and e.settings.scale == 'system', "system: 1440 follows the system (1.25 now), 2160's 2.5 kept");
check(e.printed[#e.printed] == "imguiscale: Size: 1.25, from Windows' display scale.", 'system: says it follows: ' .. tostring(e.printed[#e.printed]));
e.cmd('/imguiscale');
check(e.printed[#e.printed] == "imguiscale: Size: 1.25, from Windows' display scale.", 'status, following: where the size comes from: ' .. tostring(e.printed[#e.printed]));
-- followed: the system's scale looked at again every 60 frames (another monitor at the same size, or a new setting)
e.dpi = 144;
for _ = 1, 30 do e.cb.d3d_present(); end
check(near(e.style.FontScaleDpi, 1.25), 'following: not looked at every frame');
for _ = 1, 31 do e.cb.d3d_present(); end
check(near(e.style.FontScaleDpi, 1.5), 'following: 150% within 60 frames');
e.cmd('/imguiscale report');
check(tostring(e.report[1]):find('size: 1.5 now, system saved, system 1.5, following the system', 1, true) ~= nil, 'report: following, system saved');
-- a screen size not seen before, nearest to one that follows the system: follows it too
e.display = { 2560, 1600 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.5) and e.settings.scales['2560x1600'] == nil, 'a new size nearest the followed one: the system\'s, not kept');
-- the 4K screen keeps its own 2.5, and isn't followed
e.display = { 3840, 2160 }; e.cb.d3d_present();
e.dpi = 192; for _ = 1, 61 do e.cb.d3d_present(); end
check(near(e.style.FontScaleDpi, 2.5), 'a screen with a size of its own: not followed');
-- a size set ends following on that screen
e.display = { 2560, 1440 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2), '1440 follows again: 200% now');
e.cmd('/imguiscale 1.75');
e.dpi = 120; for _ = 1, 61 do e.cb.d3d_present(); end
check(near(e.style.FontScaleDpi, 1.75) and near(e.settings.scales['2560x1440'], 1.75), 'a size set: kept, the system no longer followed');
-- kept across a reload: the next start reads the system again
e = load_addon({ display = { 2560, 1440 }, dpi = 168, stored = { scale = 'system', scales = T{ ['2560x1440'] = 'system' } } });
check(near(e.style.FontScaleDpi, 1.75), 'next start: the system read again (175%)');
-- chosen before the first frame (no screen yet): kept for the first screen
e = load_addon({ dpi = 120, no_frame = true });
e.cmd_only('/imguiscale system');
e.display = { 1920, 1080 }; e.cb.d3d_present();
check(e.settings.scales['1920x1080'] == 'system' and near(e.style.FontScaleDpi, 1.25), 'system before the first frame: kept for the first screen');
-- a size typed before the first frame, with another kept for that screen (a script's line right after the load): the
-- one typed, kept for the screen
e = load_addon({ display = { 2560, 1440 }, stored = { scale = 2, scales = T{ ['2560x1440'] = 2 } }, no_frame = true });
e.cmd_only('/imguiscale 3');
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 3) and near(e.settings.scales['2560x1440'], 3), 'a size set before the first frame: used and kept for the screen, not the 2 kept before');
-- ... and in the frame after a character's settings load: the same
local char = T{ scale = 1.5, scales = T{ ['2560x1440'] = 1.5 } };
e.settings_cb(char);
e.cmd_only('/imguiscale 2.25');
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2.25) and near(char.scales['2560x1440'], 2.25), 'a size set right after a character\'s settings load: used and kept');
-- one typed before a character's settings load is that character's, not the next one's
e.cmd_only('/imguiscale'); e.settings_cb(T{ scale = 1.5, scales = T{ ['2560x1440'] = 1.5 } });
e.cmd_only('/imguiscale 4'); e.settings_cb(T{ scale = 1.75, scales = T{ ['2560x1440'] = 1.75 } });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.75), 'a size set before another character\'s settings load: not carried over');
-- none set at all follows the system too
e = load_addon({ display = { 1920, 1080 }, dpi = 96 });
e.dpi = 120; for _ = 1, 61 do e.cb.d3d_present(); end
check(near(e.style.FontScaleDpi, 1.25) and next(e.settings.scales) == nil, 'none set: a new system setting followed, nothing kept');
-- none to read (no window yet, or an older Windows): one from the screen's height (2.5 at 2160, to a quarter, never
-- under 1), and the command says so and changes nothing
e = load_addon({ display = { 2560, 1440 } });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.75) and next(e.settings.scales) == nil, 'none set, no system scale, 1440 high: 1.75, not kept');
for _, c in ipairs({ { 3840, 2160, 2.5 }, { 1920, 1080, 1.25 }, { 1280, 720, 1 }, { 5120, 2880, 3.25 } }) do
    e.display = { c[1], c[2] }; e.cb.d3d_present();
    check(near(e.style.FontScaleDpi, c[3]), ('none set, no system scale, %d high: %.2f (%s)'):format(c[2], c[3], tostring(e.style.FontScaleDpi)));
end
e.display = { 2560, 1440 }; e.cb.d3d_present();
e.cmd('/imguiscale system');
check(near(e.style.FontScaleDpi, 1.75) and next(e.settings.scales) == nil and tostring(e.printed[#e.printed]):find('reports no display scale', 1, true) ~= nil,
    'system with none to read: said, nothing changed');
-- Wine (macOS, Linux): its default 96 says nothing (the screen's height's, 3.25 at 2880); a dpi set in winecfg is used
e = load_addon({ display = { 5120, 2880 }, dpi = 96, wine = true });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 3.25), 'Wine at its default 96: from the height, 3.25');
e.cmd('/imguiscale system');
check(tostring(e.printed[#e.printed]):find('winecfg', 1, true) ~= nil and next(e.settings.scales) == nil, 'Wine at 96: system points to winecfg, nothing kept');
e.cmd('/imguiscale report');
check(tostring(e.report[1]):find('system none, following the system, under Wine', 1, true) ~= nil, 'report under Wine: system none, under Wine: ' .. tostring(e.report[1]));
e = load_addon({ display = { 5120, 2880 }, dpi = 192, wine = true });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2), 'Wine with 192 dpi set: 2');
e = load_addon({ display = { 1920, 1080 }, dpi = 96 });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1), 'Windows at 100%: 1');
-- an odd DPI is rounded to a twentieth and clamped
e = load_addon({ display = { 1920, 1080 }, dpi = 101 });
check(near(e.style.FontScaleDpi, 1.05), 'DPI 101: 1.05');
e = load_addon({ display = { 1920, 1080 }, dpi = 9999 });
check(near(e.style.FontScaleDpi, 6), 'DPI 9999: clamped to 6');

-- 6. no ScaleAllSizes in this Ashita: text only, sizes left as they were
e = load_addon({ scale_all = false });
check(near(e.style.FontScaleDpi, 2.5) and e.style.WindowRounding == 7, 'no ScaleAllSizes: font scaled, sizes untouched');
e.cmd('/imguiscale');
check(tostring(e.printed[#e.printed]):find('Text only', 1, true) ~= nil, 'no ScaleAllSizes: the status says text only');

-- 7. /imguiscale starts with the build running and when it loaded (a check of a fix is of the build that has it):
-- the version is addon.version (install.ps1 stamps the build's into the installed copy), the time the load's
local real_date = os.date;
os.date = function (f, ...) if (f == '%H:%M') then return '10:41'; end return real_date(f, ...); end
e = load_addon();
os.date = function (f, ...) if (f == '%H:%M') then return '11:59'; end return real_date(f, ...); end
addon.version = '1.5.1.6';   -- (as install.ps1's stamp leaves it)
e.cmd('/imguiscale');
os.date = real_date;
check(e.printed[#e.printed - 1] == 'imguiscale: 1.5.1.6, loaded at 10:41.', 'status: the build and its load time first: ' .. tostring(e.printed[#e.printed - 1]));
check(e.printed[#e.printed] == 'imguiscale: Size: 2.5.', 'status: then the size, no hint: ' .. tostring(e.printed[#e.printed]));
local n = #e.printed;
e.cmd('/imguiscale 2'); e.cmd('/imguiscale nonsense');
check(#e.printed == n + 2, 'a size set, or a mistyped word: no build line');

-- 8. the messages are short (the suite's style): by xirefined, one line at load, the status at most 6 lines (the
-- report's line only in status all), help one line
e = load_addon();
check(addon.author == 'xirefined', 'the author is xirefined');
check(#e.printed == 1 and e.printed[1] == 'imguiscale: ' .. addon.version .. ' on. /imguiscale for its status.', 'one line at load: ' .. table.concat(e.printed, ' / '));
for _, c in ipairs({ '/imguiscale', '/imguiscale status' }) do
    e.printed = {}; e.cmd(c);
    check(#e.printed >= 2 and #e.printed <= 6 and not table.concat(e.printed):find(' saved, system ', 1, true), c .. ': short, the report\'s line left out: ' .. table.concat(e.printed, ' / '));
end
e.printed = {}; e.cmd('/imguiscale status all');
check(e.printed[1]:find(', loaded at', 1, true) and table.concat(e.printed, '\n'):find('size: 2.5 now, none saved, system none', 1, true), 'status all: the report\'s line too: ' .. table.concat(e.printed, ' / '));
for _, c in ipairs({ '/imguiscale status al', '/imguiscale status 2' }) do
    e.printed = {}; e.cmd(c);
    check(#e.printed == 1 and e.printed[1] == 'imguiscale: /imguiscale status takes all, or nothing.', c .. ': refused: ' .. table.concat(e.printed, ' / '));
end
for _, c in ipairs({ '/imguiscale help', '/imguiscale nonsense' }) do
    e.printed = {}; e.cmd(c);
    check(#e.printed == 1 and #e.printed[1] < 160 and e.printed[1]:find('Every command is in the README\'s Commands.', 1, true), c .. ': one short line: ' .. table.concat(e.printed, ' / '));
end

-- 9. under VanaCore: the style is never touched (its /vana window sizes itself), one line at load says so, the status
-- says why, and a size, a step or system changes nothing and says why; the report says it's off
e = load_addon({ vana = true, display = { 3840, 2160 }, dpi = 240 });
local before = snap(e.style);
check(#e.printed == 1 and e.printed[1] == 'imguiscale: ' .. addon.version .. ' off under VanaCore. /imguiscale for why.', 'VanaCore: one line at load: ' .. table.concat(e.printed, ' / '));
for _, c in ipairs({ '/imguiscale 2', '/imguiscale +', '/imguiscale -', '/imguiscale reset', '/imguiscale system', '/imguiscale 125%' }) do
    e.printed = {}; e.cmd(c);
    check(#e.printed == 1 and e.printed[1]:find('Off: VanaCore sizes its own windows', 1, true), 'VanaCore: ' .. c .. ' says it is off: ' .. table.concat(e.printed, ' / '));
end
check(snap(e.style) == before, 'VanaCore: the style is never changed');
check(e.saved == 0 or e.settings.scales['3840x2160'] == nil, 'VanaCore: no size kept for the screen');
e.printed = {}; e.cmd('/imguiscale');
check(#e.printed == 2 and e.printed[2]:find('Addons > Layout', 1, true), 'VanaCore: the status says why: ' .. table.concat(e.printed, ' / '));
e.printed = {}; e.cmd('/imguiscale report');
check(e.report ~= nil and e.report[2] == 'off: under VanaCore', 'VanaCore: the report says it is off');
e.cb.unload();
check(snap(e.style) == before, 'VanaCore: the unload changes nothing');
_G.vana = nil;

io.write(('imguiscale: %d checks, %d failed\n'):format(checks, fails));
os.exit(fails == 0 and 0 or 1);
