-- Live smoke test: runs the plugin's real Transport and Catalog against the
-- live Internet Archive, inside KOReader's runtime but without its UI.
--
-- Run it with scripts/e2e/smoke_live.sh. It needs network access.

local plugin_dir = arg[1]
local work_dir = arg[2]
package.path = plugin_dir .. "/?.lua;" .. package.path

require("setupkoenv")
-- What reader.lua sets up before anything else, as in KOReader's own tests.
G_defaults = require("luadefaults"):open(work_dir .. "/defaults.lua")
G_reader_settings = require("luasettings"):open(work_dir .. "/settings.reader.lua")
-- socketutil reads the device model for its User-Agent.
local Device = require("device")
assert(Device)

local Transport = require("iarchive/adapters/transport")
local Catalog = require("iarchive/application/catalog")

local catalog = Catalog.new{ transport = Transport.request }
local failures = 0

local function check(name, ok, detail)
    print((ok and "PASS " or "FAIL ") .. name .. (detail and (": " .. tostring(detail)) or ""))
    if not ok then failures = failures + 1 end
end

local function step(name, fn)
    local ok, err = pcall(fn)
    if not ok then check(name, false, err) end
end

step("search", function()
    local result, err = catalog:search{ text = "pride prejudice" }
    check("https search returns Items", result and #result.items > 0, err or (result and result.total))
    if result and result.items[1] then
        print("  first: " .. result.items[1].title .. " / " .. tostring(result.items[1].creator))
    end
end)

if catalog.getItem then
    step("getItem", function()
        local item, err = catalog:getItem("bensaoud_gmail_20180817_1654")
        check("metadata returns Openable Files", item and #item.files > 0, err)
        if item and work_dir then
            -- Smallest Openable File, to keep the download short.
            local smallest
            for _, file in ipairs(item.files) do
                if file.size and (not smallest or file.size < smallest.size) then smallest = file end
            end
            local path = work_dir .. "/smoke_download.part"
            local ok, download_err = Transport.download(smallest.url, path)
            local handle = io.open(path, "rb")
            local size = handle and handle:seek("end")
            if handle then handle:close() end
            os.remove(path)
            check("cross-host redirected download of an Arabic file name", ok and size == smallest.size,
                download_err or (tostring(size) .. " of " .. tostring(smallest.size) .. " bytes"))
        end
    end)
end

step("missing host", function()
    local status, err = Transport.request{ url = "https://no-such-host.invalid/", timeout = "large" }
    check("network failure becomes a readable message", status == nil and type(err) == "string", err)
end)

os.exit(failures == 0 and 0 or 1)
