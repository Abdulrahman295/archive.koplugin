-- The dependency rule: each layer of iarchive/ may only require the layers
-- it is allowed to know. main.lua, the composition root, may require any.

local spec_dir = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"
local plugin_dir = spec_dir .. "../archive.koplugin/"

local ALLOWED = {
    domain = { domain = true },
    application = { domain = true, application = true },
    adapters = { domain = true, application = true, adapters = true },
    ui = { domain = true, application = true, ui = true },
}

local function listModules()
    local handle = assert(io.popen('find "' .. plugin_dir .. 'iarchive" -name "*.lua" | sort'))
    local files = {}
    for path in handle:lines() do table.insert(files, path) end
    handle:close()
    return files
end

local function read(path)
    local handle = assert(io.open(path, "rb"))
    local text = handle:read("*a")
    handle:close()
    return text
end

describe("iarchive layers", function()
    local files = listModules()

    it("finds the modules", function()
        assert.is_true(#files >= 15)
    end)

    it("puts every module in a known layer", function()
        for _i, path in ipairs(files) do
            local layer = path:match("/iarchive/([^/]+)/[^/]+%.lua$")
            if not (layer and ALLOWED[layer]) then error("module outside a layer: " .. path) end
        end
    end)

    it("only requires allowed layers", function()
        for _i, path in ipairs(files) do
            local layer = path:match("/iarchive/([^/]+)/")
            for target in read(path):gmatch('require%("iarchive/([^/"]+)/') do
                if not ALLOWED[layer][target] then
                    error(path:match("iarchive/.*") .. " (" .. layer .. ") must not require " .. target)
                end
            end
        end
    end)
end)
