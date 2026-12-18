--[[--
Preferences: the reader's choices, always read back as valid values.

    local prefs = Preferences.new{ store = settings, home_folder = getHomeFolder }
    prefs:get("search_language")   --> "ara"
    prefs:set("per_page", 40)
    prefs:searchQuery("الإمام")    --> a Catalog query, page 1

Names and defaults:

- `search_language`   a Search language key (default "ara")
- `search_format`     one of Catalog.FORMAT_FILTERS (default "any")
- `search_sort`       one of Catalog.SORTS (default "relevance")
- `per_page`          results per page, 5 to 100 (default 20)
- `download_folder`   a path (default: "Archive" in the home folder)
- `preferred_formats` every Openable format family, most preferred first
                      (default EPUB > PDF > DjVu, then the rest)

A stored value that is no longer valid (an old version's, or a hand-edited
file) reads back as the default. `set` raises an error for an invalid
value; `set(name, nil)` goes back to the default.

Storage is injected, as for Library: a key/value store with `get(key)` and
`set(key, value)`, or a plain table. Plain Lua, so it runs in tests.
]]

local Catalog = require("iarchive/application/catalog")
local Languages = require("iarchive/domain/languages")

local Preferences = {}
Preferences.__index = Preferences

Preferences.PER_PAGE_MIN = 5
Preferences.PER_PAGE_MAX = 100

local function contains(list, value)
    for _i, entry in ipairs(list) do
        if entry == value then return true end
    end
    return false
end

-- The full format order: known formats from `stored` first, then the rest.
local function normalizeFormats(stored)
    local order, seen = {}, {}
    local function add(format)
        if not seen[format] and contains(Catalog.FORMATS, format) then
            seen[format] = true
            table.insert(order, format)
        end
    end
    for _i, format in ipairs(type(stored) == "table" and stored or Catalog.DEFAULT_PREFERRED) do
        add(format)
    end
    for _i, format in ipairs(Catalog.FORMATS) do add(format) end
    return order
end

local function isLanguage(key)
    for _i, language in ipairs(Languages.list) do
        if language.key == key then return true end
    end
    return false
end

-- Each preference: whether a value is valid, and its default.
local SPECS = {
    search_language = {
        valid = isLanguage,
        default = function() return Languages.DEFAULT end,
    },
    search_format = {
        valid = function(value) return contains(Catalog.FORMAT_FILTERS, value) end,
        default = function() return "any" end,
    },
    search_sort = {
        valid = function(value) return contains(Catalog.SORTS, value) end,
        default = function() return "relevance" end,
    },
    per_page = {
        valid = function(value)
            return type(value) == "number" and value == math.floor(value)
                and value >= Preferences.PER_PAGE_MIN and value <= Preferences.PER_PAGE_MAX
        end,
        default = function() return 20 end,
    },
    download_folder = {
        valid = function(value) return type(value) == "string" and value ~= "" end,
        default = function(self) return self.home_folder() .. "/Archive" end,
    },
    preferred_formats = {
        valid = function(value) return type(value) == "table" end,
        default = function() return normalizeFormats(nil) end,
        read = normalizeFormats,
    },
}

local function tableStore(data)
    return {
        get = function(_, key) return data[key] end,
        set = function(_, key, value) data[key] = value end,
    }
end

--- Creates the Preferences.
-- @param opts.store        key/value store, or a plain table
-- @param opts.home_folder  function() -> the device's home folder
function Preferences.new(opts)
    opts = opts or {}
    local store = opts.store or {}
    if type(store.get) ~= "function" then
        store = tableStore(store)
    end
    return setmetatable({
        store = store,
        home_folder = opts.home_folder or function() return "." end,
    }, Preferences)
end

local function specFor(name)
    return SPECS[name] or error("unknown preference: " .. tostring(name), 3)
end

--- The preference's value: the stored one when valid, else the default.
function Preferences:get(name)
    local spec = specFor(name)
    local value = self.store:get(name)
    if value ~= nil and spec.valid(value) then
        return spec.read and spec.read(value) or value
    end
    return spec.default(self)
end

--- Stores a value; nil goes back to the default.
function Preferences:set(name, value)
    local spec = specFor(name)
    if value ~= nil and not spec.valid(value) then
        error("invalid value for " .. name .. ": " .. tostring(value), 2)
    end
    if spec.read and value ~= nil then value = spec.read(value) end
    self.store:set(name, value)
end

--- The Catalog query for the first page of a search for `text`.
function Preferences:searchQuery(text)
    return {
        text = text,
        page = 1,
        per_page = self:get("per_page"),
        language = self:get("search_language"),
        format = self:get("search_format"),
        sort = self:get("search_sort"),
    }
end

return Preferences
