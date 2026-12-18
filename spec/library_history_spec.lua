local Library = require("iarchive/application/library")
local helpers = require("helpers")

-- A key/value store over a plain table, like the plugin's settings file.
local function memoryStore()
    local data = {}
    return {
        data = data,
        get = function(_, key) return data[key] end,
        set = function(_, key, value) data[key] = value end,
    }
end

describe("Library Download history", function()
    local folder, store, clock, library

    local function entry(n, extra)
        local e = {
            item_id = "item" .. n,
            title = "Title " .. n,
            creator = "Author " .. n,
            format = "EPUB",
            path = folder .. "/book" .. n .. ".epub",
            url = "https://archive.org/download/item" .. n .. "/book.epub",
        }
        for k, v in pairs(extra or {}) do e[k] = v end
        return e
    end

    local function titles(list)
        local result = {}
        for i, e in ipairs(list) do result[i] = e.title end
        return result
    end

    before_each(function()
        folder = helpers.tempDir()
        store = memoryStore()
        clock = 1000
        library = Library.new{ store = store, now = function() return clock end }
    end)

    after_each(function()
        helpers.removeDir(folder)
    end)

    it("starts empty", function()
        assert.same({}, library:list())
    end)

    it("records an entry with its details and date", function()
        library:record(entry(1))
        local list = library:list()
        assert.equal(1, #list)
        assert.equal("item1", list[1].item_id)
        assert.equal("Title 1", list[1].title)
        assert.equal("Author 1", list[1].creator)
        assert.equal("EPUB", list[1].format)
        assert.equal(folder .. "/book1.epub", list[1].path)
        assert.equal(1000, list[1].date)
    end)

    it("lists newest first", function()
        library:record(entry(1))
        clock = 2000
        library:record(entry(2))
        assert.same({ "Title 2", "Title 1" }, titles(library:list()))
    end)

    it("moves a File downloaded again to the top instead of listing it twice", function()
        library:record(entry(1))
        library:record(entry(2))
        clock = 3000
        library:record(entry(1, { title = "Title 1 again" }))
        local list = library:list()
        assert.same({ "Title 1 again", "Title 2" }, titles(list))
        assert.equal(3000, list[1].date)
    end)

    it("keeps only the latest 100 entries", function()
        for n = 1, 105 do library:record(entry(n)) end
        local list = library:list()
        assert.equal(100, #list)
        assert.equal("Title 105", list[1].title)
        assert.equal("Title 6", list[100].title)
    end)

    it("flags whether each File is still on disk", function()
        library:record(entry(1))
        library:record(entry(2))
        helpers.touch(folder .. "/book2.epub")
        local list = library:list()
        assert.is_true(list[1].exists)
        assert.is_false(list[2].exists)
    end)

    it("removes one entry by its path", function()
        library:record(entry(1))
        library:record(entry(2))
        library:record(entry(3))
        library:remove(folder .. "/book2.epub")
        assert.same({ "Title 3", "Title 1" }, titles(library:list()))
    end)

    it("clears the whole history", function()
        library:record(entry(1))
        library:record(entry(2))
        library:clear()
        assert.same({}, library:list())
    end)

    it("keeps history in the store, so a new Library sees it", function()
        library:record(entry(1))
        local reopened = Library.new{ store = store }
        assert.same({ "Title 1" }, titles(reopened:list()))
    end)

    it("does not store the exists flag", function()
        library:record(entry(1))
        library:list()
        assert.is_nil(store.data.history[1].exists)
    end)
end)
