--[[--
The plugin's own settings file, as a small key/value store.

`store:get(key, default)` and `store:set(key, value)`; every set is written to
disk at once, so settings and Download history survive a crash or restart.
]]

local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")

local Settings = {}
Settings.__index = Settings

Settings.FILE = "archive.lua"

function Settings.open(path)
    path = path or (DataStorage:getSettingsDir() .. "/" .. Settings.FILE)
    return setmetatable({ data = LuaSettings:open(path) }, Settings)
end

function Settings:get(key, default)
    local value = self.data:readSetting(key)
    if value == nil then return default end
    return value
end

function Settings:set(key, value)
    if value == nil then
        self.data:delSetting(key)
    else
        self.data:saveSetting(key, value)
    end
    self.data:flush()
end

return Settings
