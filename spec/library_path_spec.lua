local Library = require("iarchive/application/library")

local function library()
    return Library.new{ store = {} }
end

local function fileName(path)
    return path:match("([^/]+)$")
end

local function isValidUtf8(text)
    local i = 1
    while i <= #text do
        local byte = text:byte(i)
        local length = byte < 0x80 and 1 or byte >= 0xF0 and 4 or byte >= 0xE0 and 3 or byte >= 0xC0 and 2
        if not length then return false end
        for j = i + 1, i + length - 1 do
            local continuation = text:byte(j)
            if not continuation or continuation < 0x80 or continuation >= 0xC0 then return false end
        end
        i = i + length
    end
    return true
end

local EPUB = { ext = "epub", name = "prideprejudice00aust.epub" }
local PDF = { ext = "pdf", name = "book.pdf" }

describe("Library targetPath", function()
    it("names the File 'Title - Author.ext' in the folder", function()
        local path = library():targetPath({ title = "Pride and prejudice", creator = "Austen, Jane" }, EPUB, "/mnt/us/Archive")
        assert.equal("/mnt/us/Archive/Pride and prejudice - Austen, Jane.epub", path)
    end)

    it("uses only the first of several creators", function()
        local path = library():targetPath({
            title = "Pride and prejudice",
            creator = "Austen, Jane, 1775-1817; Thomson, Hugh, 1860-1920, ill",
        }, EPUB, "/books")
        assert.equal("/books/Pride and prejudice - Austen, Jane, 1775-1817.epub", path)
    end)

    it("leaves the author out when there is none", function()
        local path = library():targetPath({ title = "Pride and prejudice" }, EPUB, "/books")
        assert.equal("/books/Pride and prejudice.epub", path)
    end)

    it("falls back to the Item id without a title", function()
        local path = library():targetPath({ id = "prideprejudice00aust" }, EPUB, "/books")
        assert.equal("/books/prideprejudice00aust.epub", path)
    end)

    it("does not double a trailing slash in the folder", function()
        local path = library():targetPath({ title = "A" }, EPUB, "/books/")
        assert.equal("/books/A.epub", path)
    end)

    it("keeps Arabic titles and authors in Arabic", function()
        local path = library():targetPath({ title = "الامام محمد احمد المهدي واراؤه العقدية", creator = "المرتضى للكتب السودانية" }, PDF, "/books")
        assert.equal("/books/الامام محمد احمد المهدي واراؤه العقدية - المرتضى للكتب السودانية.pdf", path)
    end)

    it("removes characters that are unsafe in file names", function()
        local path = library():targetPath({ title = 'What? A "tale": of <two>/cities\\ | *' }, EPUB, "/books")
        assert.equal("/books/What A tale of two cities.epub", path)
    end)

    it("removes control characters and collapses whitespace", function()
        local path = library():targetPath({ title = "Line one\nLine\ttwo  \r end" }, EPUB, "/books")
        assert.equal("/books/Line one Line two end.epub", path)
    end)

    it("does not end the name with dots or spaces", function()
        local path = library():targetPath({ title = "Volume 1..." }, EPUB, "/books")
        assert.equal("/books/Volume 1.epub", path)
    end)

    it("shortens long Latin names to a FAT32-safe length", function()
        local path = library():targetPath({ title = string.rep("Long title ", 40), creator = "Someone" }, EPUB, "/books")
        local name = fileName(path)
        assert.is_true(#name <= Library.MAX_NAME_BYTES)
        assert.matches("^Long title Long title", name)
        assert.matches("[^ ]%.epub$", name)
    end)

    it("shortens long Arabic names without breaking a character", function()
        local title = string.rep("شروح رسائل الإمام المجدد محمد بن عبدالوهاب ", 10)
        local path = library():targetPath({ title = title, creator = "عبدالرزاق" }, PDF, "/books")
        local name = fileName(path)
        assert.is_true(#name <= Library.MAX_NAME_BYTES)
        assert.is_true(isValidUtf8(name))
        assert.matches("^شروح رسائل", name)
        assert.matches("%.pdf$", name)
    end)

    it("takes the extension from the File name when the File has none set", function()
        local path = library():targetPath({ title = "A" }, { name = "x/Book.DJVU" }, "/books")
        assert.equal("/books/A.djvu", path)
    end)
end)
