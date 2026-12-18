--[[--
Transport: a thin wrapper over KOReader's HTTP stack and timeout helper.

`Transport.request{ url, timeout = "large" }` returns `status, body`, or
`nil, message` with a readable message when the network fails. API calls use
KOReader's large-content timeouts.

`Transport.download(url, path)` streams a File to disk with only a block
(stall) timeout and no total timeout, so a long download on slow Wi-Fi keeps
going for as long as data arrives. It returns `true`, or `nil, message`.
]]

local http = require("socket.http")
local ltn12 = require("ltn12")
local socket = require("socket")
local socketutil = require("socketutil")
local _ = require("gettext")

local Transport = {}

-- Seconds without any data before a book download is given up.
Transport.DOWNLOAD_BLOCK_TIMEOUT = 30

local TIMEOUT_CODES = {
    [socketutil.TIMEOUT_CODE] = true,
    [socketutil.SSL_HANDSHAKE_CODE] = true,
    [socketutil.SINK_TIMEOUT_CODE] = true,
}

--- Turns a LuaSocket error code into a readable message.
function Transport.describeError(code)
    if code == nil then
        return _("The network request failed.")
    end
    if TIMEOUT_CODES[code] then
        return _("The connection timed out. The network may be slow or the Internet Archive busy; please try again.")
    end
    code = tostring(code)
    if code:find("host or service not provided") or code:find("not known")
            or code:find("[Tt]emporary failure in name resolution") then
        return _("Could not reach the Internet Archive. Please check your Wi-Fi connection.")
    end
    if code:find("closed") or code:find("refused") or code:find("unreachable") then
        return _("The connection to the Internet Archive failed. Please check your Wi-Fi connection and try again.")
    end
    return _("Network error: ") .. code
end

--- Describes an unexpected HTTP status.
function Transport.describeStatus(status)
    status = tonumber(status)
    if status == 404 then
        return _("The file was not found on the Internet Archive (HTTP 404).")
    elseif status == 401 or status == 403 then
        return string.format(_("The Internet Archive refused access to this file (HTTP %d). It may be restricted."), status)
    elseif status and status >= 500 then
        return string.format(_("The Internet Archive is having trouble (HTTP %d). Please try again later."), status)
    end
    return string.format(_("The Internet Archive returned an unexpected response (HTTP %s)."), tostring(status))
end

local HEADERS = {
    ["Accept-Encoding"] = "identity",
}

function Transport.request(request)
    local chunks = {}
    socketutil:set_timeout(socketutil.LARGE_BLOCK_TIMEOUT, socketutil.LARGE_TOTAL_TIMEOUT)
    local ok, code = pcall(function()
        return socket.skip(1, http.request{
            url = request.url,
            method = "GET",
            headers = HEADERS,
            sink = socketutil.table_sink(chunks),
        })
    end)
    socketutil:reset_timeout()
    if not ok then
        return nil, Transport.describeError(code)
    end
    if type(code) ~= "number" then
        return nil, Transport.describeError(code)
    end
    return code, table.concat(chunks)
end

function Transport.download(url, path)
    local handle, open_err = io.open(path, "wb")
    if not handle then
        return nil, _("Could not create the file: ") .. tostring(open_err)
    end
    -- A negative total timeout disables it: only stalls end the download.
    socketutil:set_timeout(Transport.DOWNLOAD_BLOCK_TIMEOUT, -1)
    local ok, code = pcall(function()
        return socket.skip(1, http.request{
            url = url,
            method = "GET",
            headers = HEADERS,
            sink = ltn12.sink.file(handle),
        })
    end)
    socketutil:reset_timeout()
    if not ok or type(code) ~= "number" then
        return nil, Transport.describeError(code)
    end
    if code ~= 200 then
        return nil, Transport.describeStatus(code)
    end
    return true
end

return Transport
