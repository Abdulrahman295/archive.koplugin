--[[--
Catalog: everything about talking to the Internet Archive.

It builds search queries, calls the search and metadata endpoints through an
injected transport, and parses the responses into Items and Files.

The transport is a function `transport(request) -> status, body`, or
`nil, message` on a network failure. A request is `{ url = ..., timeout =
"large" }`. Production code passes the KOReader HTTP transport; tests pass a
fake.

All functions return a result, or `nil, message` with a readable message.
]]

local json = require("dkjson")
local Arabic = require("iarchive/domain/arabic")
local Languages = require("iarchive/domain/languages")

local Catalog = {}
Catalog.__index = Catalog

local SEARCH_URL = "https://archive.org/advancedsearch.php"

local SEARCH_FIELDS = { "identifier", "title", "creator", "year", "date", "downloads" }

-- Format values in the search index for Items with an Openable File. The
-- format field is tokenized, so multi-word values are quoted, and bare words
-- such as "Text" or "PDF" are avoided: they would match every "Text PDF" or
-- "Additional Text PDF" derivative too.
local OPENABLE_SEARCH_FORMATS = {
    "EPUB", '"Text PDF"', '"Image Container PDF"', "DjVu", "MOBI", "FictionBook", '"Comic Book ZIP"',
}

-- Format filters offered in the search dialog, as search format values.
local FORMAT_FILTERS = {
    EPUB = { "EPUB" },
    PDF = { '"Text PDF"', '"Image Container PDF"' },
    DjVu = { "DjVu" },
}

--- Format filter keys, in the order offered.
Catalog.FORMAT_FILTERS = { "any", "EPUB", "PDF", "DjVu" }

-- Sort options as Internet Archive sort parameters; relevance sends none.
local SORTS = {
    downloads = "downloads desc",
    newest = "publicdate desc",
}

--- Sort keys, in the order offered.
Catalog.SORTS = { "relevance", "downloads", "newest" }

local DEFAULT_PER_PAGE = 20

--- Creates a Catalog.
-- @param opts.transport function(request) -> status, body | nil, message
function Catalog.new(opts)
    assert(opts and opts.transport, "Catalog.new needs a transport")
    return setmetatable({ transport = opts.transport }, Catalog)
end

-- Percent-encodes every byte except RFC 3986 unreserved characters.
local function encode(value)
    return (tostring(value):gsub("[^%w%-%._~]", function(char)
        return string.format("%%%02X", char:byte())
    end))
end

local function buildUrl(base, params)
    local parts = {}
    for _, param in ipairs(params) do
        table.insert(parts, encode(param[1]) .. "=" .. encode(param[2]))
    end
    return base .. "?" .. table.concat(parts, "&")
end

-- Escapes Lucene query syntax so typed text is searched literally.
local function escapeTerm(term)
    return (term:gsub('[%+%-&|!%(%){}%[%]%^"~%*%?:\\/]', "\\%0"))
end

local function splitTerms(text)
    local terms = {}
    for term in text:gmatch("%S+") do
        table.insert(terms, term)
    end
    return terms
end

-- A term as a query fragment: one spelling, or "(a OR b ...)".
local function termClause(term, language)
    local variants = language == "ara" and Arabic.variants(term) or { term }
    for i, variant in ipairs(variants) do
        variants[i] = escapeTerm(variant)
    end
    if #variants == 1 then return variants[1] end
    return "(" .. table.concat(variants, " OR ") .. ")"
end

local function textClause(terms, language)
    local parts = {}
    for i, term in ipairs(terms) do
        parts[i] = termClause(term, language)
    end
    local joined = table.concat(parts, " AND ")
    return "(title:(" .. joined .. ") OR creator:(" .. joined .. "))"
end

-- Quotes a value for a field clause when it is more than one word.
local function quoteValue(value)
    if value:find("%s") then return '"' .. value .. '"' end
    return value
end

local function languageClause(language)
    if not language or language == Languages.ANY then return nil end
    local tags = {}
    for i, tag in ipairs(Languages.get(language).tags) do
        tags[i] = quoteValue(tag)
    end
    if #tags == 0 then return nil end
    return "language:(" .. table.concat(tags, " OR ") .. ")"
end

local function buildQuery(terms, query)
    local clauses = {
        "mediatype:texts",
        "-collection:inlibrary",
        "-access-restricted-item:true",
        "format:(" .. table.concat(FORMAT_FILTERS[query.format] or OPENABLE_SEARCH_FORMATS, " OR ") .. ")",
    }
    table.insert(clauses, languageClause(query.language))
    table.insert(clauses, textClause(terms, query.language))
    return table.concat(clauses, " AND ")
end

-- Metadata values may be a string, a number or a list of them.
local function joinValue(value, separator)
    if type(value) == "table" then
        local parts = {}
        for _, part in ipairs(value) do
            table.insert(parts, tostring(part))
        end
        if #parts == 0 then return nil end
        return table.concat(parts, separator or "; ")
    end
    if value == nil or value == "" then return nil end
    return tostring(value)
end

local function firstValue(value)
    if type(value) == "table" then return value[1] and tostring(value[1]) end
    if value == nil or value == "" then return nil end
    return tostring(value)
end

local function yearOf(year, date)
    year = firstValue(year)
    if year then return year:match("%d%d%d%d") or year end
    date = firstValue(date)
    return date and date:match("^(%d%d%d%d)")
end

-- Calls the transport and decodes a JSON body.
function Catalog:fetchJson(url)
    local ok, status, body = pcall(self.transport, { url = url, timeout = "large" })
    if not ok then
        return nil, "Request failed: " .. tostring(status)
    end
    if status == nil then
        return nil, body or "The network request failed."
    end
    if status ~= 200 then
        return nil, string.format("The Internet Archive returned an error (HTTP %s). Please try again later.",
            tostring(status))
    end
    local data = json.decode(body or "", 1, nil)
    if type(data) ~= "table" then
        return nil, "The Internet Archive sent a response that could not be read."
    end
    return data
end

local function parseSearchItem(doc)
    return {
        id = doc.identifier,
        title = firstValue(doc.title) or doc.identifier,
        creator = joinValue(doc.creator),
        year = yearOf(doc.year, doc.date),
        downloads = tonumber(doc.downloads),
    }
end

--- Searches for Open Items.
-- @param query.text      the reader's query
-- @param query.language  Search language key (see iarchive/domain/languages);
--                        nil or "any" for no restriction
-- @param query.format    "any" (default), "EPUB", "PDF" or "DjVu"
-- @param query.sort      "relevance" (default), "downloads" or "newest"
-- @param query.page      page number, from 1 (default 1)
-- @param query.per_page  results per page (default 20)
-- @return { items = { {id, title, creator, year, downloads} ... }, total, has_more }
function Catalog:search(query)
    local text = query.text or ""
    local terms = splitTerms(text)
    if #terms == 0 then
        return nil, "Please enter a title or author to search for."
    end
    local page = query.page or 1
    local per_page = query.per_page or DEFAULT_PER_PAGE

    local params = { { "q", buildQuery(terms, query) } }
    for _, field in ipairs(SEARCH_FIELDS) do
        table.insert(params, { "fl[]", field })
    end
    if SORTS[query.sort] then
        table.insert(params, { "sort[]", SORTS[query.sort] })
    end
    table.insert(params, { "rows", per_page })
    table.insert(params, { "page", page })
    table.insert(params, { "output", "json" })

    local data, err = self:fetchJson(buildUrl(SEARCH_URL, params))
    if not data then return nil, err end
    local response = data.response
    if type(response) ~= "table" or type(response.docs) ~= "table" then
        return nil, "The Internet Archive could not run this search."
    end

    local items = {}
    for _, doc in ipairs(response.docs) do
        if type(doc) == "table" and doc.identifier then
            table.insert(items, parseSearchItem(doc))
        end
    end
    local total = tonumber(response.numFound) or #items
    return {
        items = items,
        total = total,
        has_more = #items > 0 and page * per_page < total,
    }
end

local METADATA_URL = "https://archive.org/metadata/"
local DOWNLOAD_URL = "https://archive.org/download/"

--- The default Preferred format order.
Catalog.DEFAULT_PREFERRED = { "EPUB", "PDF", "DjVu" }

--- Every Openable format family, in the order offered in settings.
Catalog.FORMATS = { "EPUB", "PDF", "DjVu", "MOBI", "FB2", "CBZ", "TXT" }

-- Metadata `format` values of Openable Files. Anything else (DjVuTXT, hOCR,
-- chOCR, OCR page indexes, torrents, thumbnails, metadata...) is left out.
-- `rank` orders Files of the same family: originals before derivatives.
local OPENABLE_FILES = {
    ["EPUB"]                = { format = "EPUB", ext = "epub", label = "EPUB",                     rank = 1 },
    ["Text PDF"]            = { format = "PDF",  ext = "pdf",  label = "PDF",                      rank = 1 },
    ["Image Container PDF"] = { format = "PDF",  ext = "pdf",  label = "PDF (scanned)",            rank = 2 },
    ["Additional Text PDF"] = { format = "PDF",  ext = "pdf",  label = "PDF (scanned, with text)", rank = 3 },
    ["Grayscale PDF"]       = { format = "PDF",  ext = "pdf",  label = "PDF (grayscale)",          rank = 4 },
    ["DjVu"]                = { format = "DjVu", ext = "djvu", label = "DjVu",                     rank = 1 },
    ["MOBI"]                = { format = "MOBI", ext = "mobi", label = "MOBI",                     rank = 1 },
    ["FictionBook"]         = { format = "FB2",  ext = "fb2",  label = "FB2",                      rank = 1 },
    ["Comic Book ZIP"]      = { format = "CBZ",  ext = "cbz",  label = "CBZ",                      rank = 1 },
    ["Text"]                = { format = "TXT",  ext = "txt",  label = "Plain text",               rank = 1 },
}

-- Encodes a file name for a download URL, keeping folder separators.
local function encodePath(name)
    local segments = {}
    for segment in (name .. "/"):gmatch("([^/]*)/") do
        table.insert(segments, encode(segment))
    end
    return table.concat(segments, "/")
end

local HTML_ENTITIES = { amp = "&", lt = "<", gt = ">", quot = '"', apos = "'", nbsp = " " }

local function utf8Char(code)
    if code < 0x80 then return string.char(code) end
    if code < 0x800 then
        return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40)
    end
    if code < 0x10000 then
        return string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40,
            0x80 + code % 0x40)
    end
    return string.char(0xF0 + math.floor(code / 0x40000), 0x80 + math.floor(code / 0x1000) % 0x40,
        0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
end

-- Turns an HTML description into plain text with paragraph breaks.
local function plainText(html)
    local text = html:gsub("\r\n?", "\n")
    text = text:gsub("<[Bb][Rr]%s*/?>", "\n")
    text = text:gsub("</?[Pp][^>]*>", "\n\n")
    text = text:gsub("</?[Dd][Ii][Vv][^>]*>", "\n")
    text = text:gsub("<[^>]*>", "")
    text = text:gsub("&#[xX](%x+);", function(hex) return utf8Char(tonumber(hex, 16)) end)
    text = text:gsub("&#(%d+);", function(dec) return utf8Char(tonumber(dec)) end)
    text = text:gsub("&(%a+);", function(name) return HTML_ENTITIES[name] end)
    -- Tidy whitespace (including no-break spaces): trim lines, at most one
    -- blank line in a row.
    text = text:gsub("\194\160", " "):gsub("[ \t]+", " "):gsub(" *\n *", "\n"):gsub("\n\n\n+", "\n\n")
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function description(value)
    local parts, seen = {}, {}
    for _, part in ipairs(type(value) == "table" and value or { value }) do
        part = plainText(tostring(part))
        if part ~= "" and not seen[part] then
            seen[part] = true
            table.insert(parts, part)
        end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, "\n\n")
end

local function openableFiles(id, files, preferred)
    local preference = {}
    for position, format in ipairs(preferred or Catalog.DEFAULT_PREFERRED) do
        preference[format] = position
    end
    local result = {}
    for index, file in ipairs(type(files) == "table" and files or {}) do
        local kind = type(file) == "table" and OPENABLE_FILES[file.format]
        if kind and file.name and file.private ~= "true" and file.private ~= true then
            table.insert(result, {
                name = file.name,
                format = kind.format,
                label = kind.label,
                ext = kind.ext,
                size = tonumber(file.size),
                url = DOWNLOAD_URL .. encode(id) .. "/" .. encodePath(file.name),
                order = { preference[kind.format] or math.huge, kind.rank, index },
            })
        end
    end
    table.sort(result, function(a, b)
        for i = 1, 3 do
            if a.order[i] ~= b.order[i] then return a.order[i] < b.order[i] end
        end
        return false
    end)
    for _, file in ipairs(result) do file.order = nil end
    return result
end

--- Fetches an Item's details and its Openable Files.
-- @param id               the Item id
-- @param opts.preferred   Preferred format order, e.g. { "EPUB", "PDF", "DjVu" }
-- @return { id, title, creator, year, language, description,
--           files = { {name, format, label, ext, size, url} ... } }
--         files is empty when the Item has no Openable File.
function Catalog:getItem(id, opts)
    local data, err = self:fetchJson(METADATA_URL .. encode(id))
    if not data then return nil, err end
    local metadata = data.metadata
    if type(metadata) ~= "table" then
        return nil, "This Item was not found on the Internet Archive."
    end
    return {
        id = id,
        title = firstValue(metadata.title) or id,
        creator = joinValue(metadata.creator),
        year = yearOf(metadata.year, metadata.date),
        language = joinValue(metadata.language, ", "),
        description = description(metadata.description),
        files = openableFiles(id, data.files, opts and opts.preferred),
    }
end

return Catalog
