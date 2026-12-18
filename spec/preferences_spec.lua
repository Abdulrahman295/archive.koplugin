local Preferences = require("iarchive/application/preferences")

local function prefs(stored)
    return Preferences.new{
        store = stored or {},
        home_folder = function() return "/mnt/us" end,
    }
end

describe("Preferences defaults", function()
    it("starts with Arabic, any format, relevance, 20 per page", function()
        local p = prefs()
        assert.are.equal("ara", p:get("search_language"))
        assert.are.equal("any", p:get("search_format"))
        assert.are.equal("relevance", p:get("search_sort"))
        assert.are.equal(20, p:get("per_page"))
    end)

    it("downloads to an Archive folder in the home folder", function()
        assert.are.equal("/mnt/us/Archive", prefs():get("download_folder"))
    end)

    it("prefers EPUB, then PDF, then DjVu, then every other Openable format", function()
        assert.are.same({ "EPUB", "PDF", "DjVu", "MOBI", "FB2", "CBZ", "TXT" }, prefs():get("preferred_formats"))
    end)
end)

describe("Preferences:set", function()
    it("stores a value and reads it back", function()
        local stored = {}
        local p = prefs(stored)
        p:set("search_language", "eng")
        p:set("per_page", 40)
        p:set("download_folder", "/mnt/us/books")
        assert.are.equal("eng", p:get("search_language"))
        assert.are.equal(40, p:get("per_page"))
        assert.are.equal("/mnt/us/books", p:get("download_folder"))
        assert.are.equal("eng", stored.search_language)
    end)

    it("goes back to the default on nil", function()
        local p = prefs()
        p:set("download_folder", "/mnt/us/books")
        p:set("download_folder", nil)
        assert.are.equal("/mnt/us/Archive", p:get("download_folder"))
    end)

    it("rejects invalid values", function()
        local p = prefs()
        assert.has_error(function() p:set("search_format", "docx") end)
        assert.has_error(function() p:set("search_sort", "random") end)
        assert.has_error(function() p:set("search_language", "xx") end)
        assert.has_error(function() p:set("per_page", 3) end)
        assert.has_error(function() p:set("per_page", 7.5) end)
        assert.has_error(function() p:set("download_folder", "") end)
    end)

    it("rejects unknown preference names", function()
        assert.has_error(function() prefs():set("colour", "red") end)
        assert.has_error(function() prefs():get("colour") end)
    end)

    it("completes a partial format order and stores it complete", function()
        local stored = {}
        prefs(stored):set("preferred_formats", { "PDF", "EPUB" })
        assert.are.same({ "PDF", "EPUB", "DjVu", "MOBI", "FB2", "CBZ", "TXT" }, stored.preferred_formats)
    end)
end)

describe("Preferences with stale stored values", function()
    it("reads invalid stored values back as defaults", function()
        local p = prefs{
            search_language = "klingon",
            search_format = "docx",
            search_sort = 3,
            per_page = 1000,
            download_folder = false,
        }
        assert.are.equal("ara", p:get("search_language"))
        assert.are.equal("any", p:get("search_format"))
        assert.are.equal("relevance", p:get("search_sort"))
        assert.are.equal(20, p:get("per_page"))
        assert.are.equal("/mnt/us/Archive", p:get("download_folder"))
    end)

    it("drops unknown formats and duplicates from a stored order", function()
        local p = prefs{ preferred_formats = { "TXT", "DOCX", "TXT", "EPUB" } }
        assert.are.same({ "TXT", "EPUB", "PDF", "DjVu", "MOBI", "FB2", "CBZ" }, p:get("preferred_formats"))
    end)
end)

describe("Preferences:searchQuery", function()
    it("builds the first page's query from the current choices", function()
        local p = prefs()
        p:set("search_language", "eng")
        p:set("search_format", "EPUB")
        p:set("search_sort", "downloads")
        p:set("per_page", 10)
        assert.are.same({
            text = "pride", page = 1, per_page = 10,
            language = "eng", format = "EPUB", sort = "downloads",
        }, p:searchQuery("pride"))
    end)
end)

describe("Preferences store", function()
    it("works with a get/set store object", function()
        local data = {}
        local store = {
            get = function(_, key) return data[key] end,
            set = function(_, key, value) data[key] = value end,
        }
        local p = Preferences.new{ store = store, home_folder = function() return "/h" end }
        p:set("search_sort", "newest")
        assert.are.equal("newest", data.search_sort)
        assert.are.equal("newest", p:get("search_sort"))
    end)
end)
