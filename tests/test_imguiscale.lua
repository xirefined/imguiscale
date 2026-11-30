--[[
* The addon's own logic, without the game: imguiscale.lua loaded with stand-ins for Ashita's modules (common, chat,
* imgui, settings) and the suite's two (xiupdate, xireport). Checks the scale copy and restore, the clamp, the per-screen
* scales and the fallback when ScaleAllSizes is missing.
*   luajit test_imguiscale.lua      (from tests/; run.sh runs it)
--]]

local fails, checks = 0, 0;
local function check(ok, what)
    checks = checks + 1;
    if (not ok) then fails = fails + 1; print('FAIL ' .. what); end
end
local function near(a, b) return type(a) == 'number' and type(b) == 'number' and math.abs(a - b) < 1e-6; end

-- Ashita's common: T{} tables with :each(fn(v, k)), string:fmt, string:args
local tmeta = { __index = {} };
tmeta.__index.each = function (t, fn) for k, v in pairs(t) do fn(v, k); end end;
function T(t) return setmetatable(t or {}, tmeta); end
string.fmt = string.format;
string.args = function (s) local a = {}; for w in s:gmatch('%S+') do a[#a + 1] = w; end return a; end

-- an ImGui style with sizes: ScaleAllSizes truncates each, as ImGui does
local function new_style(with_scale_all)
    local s = { FontScaleDpi = 1.0, WindowRounding = 7, ScrollbarSize = 14, IndentSpacing = 21,
                WindowPadding = { x = 8, y = 8 }, ItemSpacing = { x = 8, y = 4 }, };
    if (with_scale_all) then
        s.ScaleAllSizes = function (self, f)
            for k, v in pairs(self) do
                if (type(v) == 'number' and k ~= 'FontScaleDpi') then self[k] = math.floor(v * f);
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
                  stored = opts.stored, dpi = opts.dpi, };
    local mods = {
        common = true,
        chat = { header = function (n) return { append = function (_, m) return n .. ': ' .. m; end }; end,
                 message = function (m) return m; end, },
        imgui = { GetStyle = function () return env.style; end,
                  GetIO = function () return { DisplaySize = env.display and { x = env.display[1], y = env.display[2] } or nil }; end, },
        settings = { register = function () end,
                     load = function (d) local s = T{}; for k, v in pairs(env.stored or d) do s[k] = v; end
                         if (type(s.scales) ~= 'table') then s.scales = T{}; end env.settings = s; return s; end,
                     save = function () env.saved = env.saved + 1; end, },
        xiupdate = { start = function () end, step = function () end, command = function () return false; end, },
        xireport = { run = function (o) env.report = o.lines; return 'report'; end, },
        -- Windows' DPI for the game window: env.dpi (nil: Windows cannot say, as GetDpiForWindow's 0)
        ffi = { cdef = function () end, cast = function (_, v) return v; end,
                C = { GetDpiForWindow = function (hwnd) return (hwnd == 0x1234 and env.dpi) or 0; end, }, },
    };
    _G.AshitaCore = { GetProperties = function () return { GetFinalFantasyHwnd = function () return 0x1234; end }; end, };
    _G.require = function (n) if (mods[n] == nil) then error('unexpected require ' .. n); end return mods[n]; end
    _G.addon = { path = './' };
    _G.ashita = { events = { register = function (ev, _, fn) env.cb[ev] = fn; end, }, };
    _G.print = function (m) env.printed[#env.printed + 1] = m; end
    local f = assert(loadfile('../addon/imguiscale/imguiscale.lua'));
    f();
    env.cb.load();
    env.cmd = function (c) local e = { command = c, blocked = false }; env.cb.command(e); return e.blocked; end
    return env;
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
local before = e.settings.scale;
e.cmd('/imguiscale nan'); check(near(e.settings.scale, before), 'nan is not a scale');
e.cmd('/imguiscale 1e309'); check(near(e.settings.scale, before), '1e309 is not a scale');
check(e.cmd('/imguiscale'), 'its command is blocked');
check(not e.cmd('/other 2'), 'another command is left alone');
e.cmd('/imguiscale reset'); check(near(e.settings.scale, 1) and e.style.WindowRounding == 7, 'reset: 1, the sizes as at load');

-- 4. unload puts everything back exactly
e.cmd('/imguiscale 2.6'); e.cb.unload();
check(near(e.style.FontScaleDpi, 1) and e.style.WindowRounding == 7 and e.style.WindowPadding.x == 8 and
    e.style.ItemSpacing.y == 4 and e.style.IndentSpacing == 21, 'unload: the sizes and font as they were');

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

-- 5b. none set yet: Windows' own scale, followed and not kept until one is set
e = load_addon({ display = { 2560, 1440 }, dpi = 120 });
check(near(e.style.FontScaleDpi, 1.25), 'none set: Windows\' 125% at load');
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.25), 'none set: Windows\' 125% on the first frame');
check(next(e.settings.scales) == nil and e.settings.scale == nil, 'none set: Windows\' scale is not kept');
e.dpi = 192; e.display = { 3840, 2160 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2), 'none set, another screen at 200%: 2');
e.cmd('/imguiscale report');
check(type(e.report) == 'table' and tostring(e.report[1]):find('none saved, Windows 2.00', 1, true) ~= nil, 'report: none saved, Windows\' scale');
e.cmd('/imguiscale 2.5');
check(near(e.settings.scales['3840x2160'], 2.5) and near(e.settings.scale, 2.5), 'one set: kept for its screen');
e.display = { 2560, 1440 }; e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 1.65), 'once one is set, a new screen follows it by height (2.5 x 1440 / 2160)');
-- Windows cannot say (no window yet, or an older Windows): 2.5
e = load_addon({ display = { 2560, 1440 } });
e.cb.d3d_present();
check(near(e.style.FontScaleDpi, 2.5) and next(e.settings.scales) == nil, 'none set, no Windows scale: 2.5, not kept');
-- an odd DPI is rounded to a twentieth and clamped
e = load_addon({ display = { 1920, 1080 }, dpi = 101 });
check(near(e.style.FontScaleDpi, 1.05), 'DPI 101: 1.05');
e = load_addon({ display = { 1920, 1080 }, dpi = 9999 });
check(near(e.style.FontScaleDpi, 6), 'DPI 9999: clamped to 6');

-- 6. no ScaleAllSizes in this Ashita: text only, sizes left as they were
e = load_addon({ scale_all = false });
check(near(e.style.FontScaleDpi, 2.5) and e.style.WindowRounding == 7, 'no ScaleAllSizes: font scaled, sizes untouched');
e.cmd('/imguiscale');
check(tostring(e.printed[#e.printed]):find('text only', 1, true) ~= nil, 'no ScaleAllSizes: the usage line says text only');

io.write(('imguiscale: %d checks, %d failed\n'):format(checks, fails));
os.exit(fails == 0 and 0 or 1);
