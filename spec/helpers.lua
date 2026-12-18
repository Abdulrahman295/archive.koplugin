local helpers = {}

local spec_dir = debug.getinfo(1, "S").source:match("^@(.*/)") or "./"

function helpers.fixture(name)
    local handle = assert(io.open(spec_dir .. "fixtures/" .. name, "rb"))
    local body = handle:read("*a")
    handle:close()
    return body
end

--- A fake transport that records every request and answers with queued
-- replies. A reply is { status, body } or { nil, error_message }.
function helpers.fakeTransport(...)
    local replies = { ... }
    local fake = { requests = {} }
    setmetatable(fake, {
        __call = function(self, request)
            table.insert(self.requests, request)
            local reply = table.remove(replies, 1) or { 200, "{}" }
            return reply[1], reply[2]
        end,
    })
    return fake
end

--- Decodes the query string of a URL into a table of lists.
function helpers.queryParams(url)
    local params = {}
    local query = url:match("%?(.*)$") or ""
    for pair in query:gmatch("[^&]+") do
        local key, value = pair:match("^([^=]*)=?(.*)$")
        local function decode(s)
            return (s:gsub("+", " "):gsub("%%(%x%x)", function(hex)
                return string.char(tonumber(hex, 16))
            end))
        end
        key, value = decode(key), decode(value)
        params[key] = params[key] or {}
        table.insert(params[key], value)
    end
    return params
end

function helpers.tempDir()
    local path = os.tmpname()
    os.remove(path)
    assert(os.execute("mkdir -p '" .. path .. "'"))
    return path
end

function helpers.removeDir(path)
    os.execute("rm -rf '" .. path .. "'")
end

function helpers.touch(path)
    local handle = assert(io.open(path, "wb"))
    handle:write("x")
    handle:close()
end

return helpers
