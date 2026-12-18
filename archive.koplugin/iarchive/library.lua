--[[--
Library: everything on the device after a File is chosen.

- `targetPath(item, file, folder)`: where a downloaded File is saved.
- Download history: `record`, `list`, `remove` and `clear`.

Storage is injected: a key/value store with `get(key)` and `set(key, value)`
(the plugin's settings file in production, a plain table in tests). A plain
table is accepted too and used as the store directly.

This module is plain Lua with no KOReader dependency, so it runs in tests.
]]

local Library = {}
Library.__index = Library

--- Longest file name in bytes. Below the 255-byte limit of ext4 and the
-- 255 UTF-16 units of FAT32, with room for KOReader's ".sdr" sidecar folder
-- and the ".part" suffix used while downloading.
Library.MAX_NAME_BYTES = 200

local function tableStore(data)
    return {
        get = function(_, key) return data[key] end,
        set = function(_, key, value) data[key] = value end,
    }
end

--- Creates a Library.
-- @param opts.store   key/value store, or a plain table
-- @param opts.now     clock for history dates (default os.time)
function Library.new(opts)
    opts = opts or {}
    local store = opts.store or {}
    if type(store.get) ~= "function" then
        store = tableStore(store)
    end
    return setmetatable({ store = store, now = opts.now or os.time }, Library)
end

-- Cuts a UTF-8 string to at most max_bytes without splitting a character.
local function truncateUtf8(text, max_bytes)
    if #text <= max_bytes then return text end
    local cut = max_bytes
    -- Step back over continuation bytes (10xxxxxx) to a character start.
    while cut > 0 and text:byte(cut + 1) and text:byte(cut + 1) >= 0x80 and text:byte(cut + 1) < 0xC0 do
        cut = cut - 1
    end
    return text:sub(1, cut)
end

-- Makes text safe as part of a file name on FAT32 and elsewhere, keeping
-- Arabic and other non-Latin letters.
local function sanitize(text)
    text = tostring(text or "")
    -- Control characters (including newlines and tabs) become spaces.
    text = text:gsub("[%c]", " ")
    -- Path separators split words ("A/B" -> "A B"); the other characters
    -- FAT32 does not allow are dropped.
    text = text:gsub("[\\/]", " ")
    text = text:gsub('[:%*%?"<>|]', "")
    text = text:gsub("%s+", " ")
    return text
end

local function trimName(text)
    -- No leading spaces, no trailing spaces, dots or dangling separators.
    text = text:gsub("^[%s%.]+", "")
    text = text:gsub("[%s%.%-]+$", "")
    return text
end

local function extensionOf(file)
    if file.ext and file.ext ~= "" then return file.ext:lower() end
    local ext = (file.name or ""):match("%.([%w]+)$")
    return ext and ext:lower() or "bin"
end

--- The path a File of an Item is saved to: "Title - Author.ext" in folder.
function Library:targetPath(item, file, folder)
    local title = trimName(sanitize(item.title or item.id or "book"))
    if title == "" then title = trimName(sanitize(item.id or "book")) end
    -- Only the first of several creators ("A; B").
    local creator = item.creator and trimName(sanitize(item.creator:match("^([^;]*)"))) or ""
    local base = title
    if creator ~= "" then
        base = title .. " - " .. creator
    end
    local ext = "." .. extensionOf(file)
    base = trimName(truncateUtf8(base, Library.MAX_NAME_BYTES - #ext))
    folder = (folder or "."):gsub("/+$", "")
    return folder .. "/" .. base .. ext
end

--- Most entries kept in Download history.
Library.HISTORY_LIMIT = 100

local HISTORY_KEY = "history"

local function copy(entry)
    local result = {}
    for key, value in pairs(entry) do result[key] = value end
    return result
end

local function fileExists(path)
    local handle = path and io.open(path, "rb")
    if handle then
        handle:close()
        return true
    end
    return false
end

function Library:history()
    local stored = self.store:get(HISTORY_KEY)
    return type(stored) == "table" and stored or {}
end

function Library:saveHistory(entries)
    self.store:set(HISTORY_KEY, entries)
end

--- Adds a downloaded File to Download history, newest first. An entry for
-- the same path is replaced, and only the latest 100 entries are kept.
-- @param entry { item_id, title, creator, format, path, url, ... }; `date`
--              defaults to now
function Library:record(entry)
    local recorded = copy(entry)
    recorded.exists = nil
    recorded.date = recorded.date or self.now()
    local entries = { recorded }
    for _, existing in ipairs(self:history()) do
        if existing.path ~= recorded.path and #entries < Library.HISTORY_LIMIT then
            table.insert(entries, existing)
        end
    end
    self:saveHistory(entries)
end

--- Download history, newest first. Each entry is a copy with an `exists`
-- flag telling whether its File is still on disk.
function Library:list()
    local entries = {}
    for i, entry in ipairs(self:history()) do
        entries[i] = copy(entry)
        entries[i].exists = fileExists(entry.path)
    end
    return entries
end

--- Removes the entry for a path. Entries are identified by their path.
function Library:remove(path)
    local entries = {}
    for _, entry in ipairs(self:history()) do
        if entry.path ~= path then table.insert(entries, entry) end
    end
    self:saveHistory(entries)
end

--- Empties Download history.
function Library:clear()
    self:saveHistory({})
end

return Library
