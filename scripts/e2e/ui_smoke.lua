-- UI smoke run: loads the plugin in KOReader's runtime on the dummy video
-- driver, drives it through a scenario against the live Internet Archive,
-- and saves a screenshot after each step. It catches crashes in the UI glue
-- and lets a person (or agent) look at the screens without a device.
--
-- Run it with scripts/e2e/ui_smoke.sh; screenshots go to the folder it prints.

local plugin_dir, work_dir, shots_dir = arg[1], arg[2], arg[3]
package.path = plugin_dir .. "/?.lua;" .. package.path

require("setupkoenv")
G_defaults = require("luadefaults"):open(work_dir .. "/defaults.lua")
G_reader_settings = require("luasettings"):open(work_dir .. "/settings.reader.lua")
G_reader_settings:saveSetting("home_dir", work_dir .. "/home")
os.execute("mkdir -p '" .. work_dir .. "/home'")

local Device = require("device")
require("document/canvascontext"):init(Device)
require("ui/bidi").setup("en")
local UIManager = require("ui/uimanager")
local NetworkMgr = require("ui/network/manager")

-- The emulator is online; skip the Wi-Fi prompt.
NetworkMgr.runWhenOnline = function(_, callback) callback() end
NetworkMgr.runWhenConnected = NetworkMgr.runWhenOnline

local failures = 0
local shot_number = 0

local function shoot(name)
    UIManager:forceRePaint()
    shot_number = shot_number + 1
    local path = string.format("%s/%02d-%s.png", shots_dir, shot_number, name)
    Device.screen:shot(path)
    print("shot " .. path)
end

local function topWidget()
    local stack = UIManager._window_stack
    return stack[#stack] and stack[#stack].widget
end

-- The topmost widget for which check(widget) is true.
local function findWidget(check)
    local stack = UIManager._window_stack
    for i = #stack, 1, -1 do
        if check(stack[i].widget) then return stack[i].widget end
    end
end

local function closeTop()
    local widget = topWidget()
    if widget then UIManager:close(widget) end
    UIManager:forceRePaint()
end

local function step(name, fn)
    local ok, err = xpcall(fn, debug.traceback)
    print((ok and "PASS " or "FAIL ") .. name .. (ok and "" or ("\n" .. tostring(err))))
    if not ok then failures = failures + 1 end
end

-- Runs tasks the UI scheduled (e.g. with scheduleIn), up to `seconds`
-- of simulated waiting.
local function runScheduled(seconds)
    local deadline = os.time() + (seconds or 0)
    repeat
        UIManager:_checkTasks()
        UIManager:forceRePaint()
    until os.time() >= deadline
end

-- Runs scheduled tasks until check(top widget) returns a value, or timeout.
local ffiutil = require("ffi/util")
local function waitFor(check, timeout_seconds)
    local deadline = os.time() + (timeout_seconds or 30)
    while os.time() < deadline do
        UIManager:_checkTasks()
        UIManager:forceRePaint()
        local widget = topWidget()
        local found = widget and check(widget)
        if found then return found end
        ffiutil.usleep(200000)
    end
end

local fake_ui = { menu = { registerToMainMenu = function() end } }
local Archive = dofile(plugin_dir .. "/main.lua")
local plugin = Archive:new{ ui = fake_ui, path = plugin_dir }

local scenario = dofile(arg[4] or (plugin_dir .. "/../scripts/e2e/ui_scenario.lua"))
scenario{
    plugin = plugin,
    step = step,
    shoot = shoot,
    topWidget = topWidget,
    findWidget = findWidget,
    closeTop = closeTop,
    runScheduled = runScheduled,
    waitFor = waitFor,
    UIManager = UIManager,
    work_dir = work_dir,
    plugin_dir = plugin_dir,
}

os.exit(failures == 0 and 0 or 1)
