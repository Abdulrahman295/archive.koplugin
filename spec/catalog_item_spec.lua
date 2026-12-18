local Catalog = require("iarchive/application/catalog")
local helpers = require("helpers")
local json = require("dkjson")

local ARABIC_ID = "bensaoud_gmail_20180817_1654"
local ARABIC_NAME = "شروح رسائل الإمام المجدد محمد بن عبدالوهاب ( فضل الإسلام - كشف الشبهات )"

local function getItemWith(reply, id, opts)
    local transport = helpers.fakeTransport(reply)
    local catalog = Catalog.new{ transport = transport }
    local item, err = catalog:getItem(id, opts)
    return item, err, transport.requests[1]
end

local function names(files)
    local list = {}
    for i, file in ipairs(files) do list[i] = file.name end
    return list
end

local function formats(files)
    local list = {}
    for i, file in ipairs(files) do list[i] = file.format end
    return list
end

describe("Catalog getItem", function()
    it("asks the metadata endpoint for the Item, with large-content timeouts", function()
        local _, _, request = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID)
        assert.equal("https://archive.org/metadata/" .. ARABIC_ID, request.url)
        assert.equal("large", request.timeout)
    end)

    describe("details", function()
        it("returns the Item's details", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_english.json") }, "prideprejudice00aust")
            assert.equal("prideprejudice00aust", item.id)
            assert.equal("Pride and prejudice", item.title)
            assert.equal("Austen, Jane, 1775-1817; Thomson, Hugh, 1860-1920, ill", item.creator)
            assert.equal("1894", item.year)
            assert.equal("eng", item.language)
        end)

        it("drops repeated descriptions", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_english.json") }, "prideprejudice00aust")
            assert.equal("The romantic clash of two opinionated people in England", item.description)
        end)

        it("turns an HTML description into plain text", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID)
            assert.equal("شروح رسائل الإمام المجدد محمد بن عبدالوهاب\n\nفضل الإسلام - كشف الشبهات", item.description)
        end)

        it("handles an Item without creator or year", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_no_openable.json") }, "download_more")
            assert.is_nil(item.creator)
            assert.is_nil(item.year)
        end)
    end)

    describe("Files", function()
        it("keeps only Openable Files, dropping OCR derivatives, torrents, thumbnails and metadata", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID)
            assert.same({
                ARABIC_NAME .. ".epub",
                ARABIC_NAME .. ".pdf",
                ARABIC_NAME .. "_text.pdf",
            }, names(item.files))
        end)

        it("classifies Files by the metadata format, with a readable label", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID)
            assert.same({ "EPUB", "PDF", "PDF" }, formats(item.files))
            assert.equal("EPUB", item.files[1].label)
            assert.equal("PDF (scanned)", item.files[2].label)
            assert.equal("PDF (scanned, with text)", item.files[3].label)
            assert.equal("epub", item.files[1].ext)
            assert.equal("pdf", item.files[2].ext)
        end)

        it("reports sizes as numbers", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID)
            assert.equal(4457199, item.files[1].size)
        end)

        it("URL-encodes Arabic file names with spaces in download URLs", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID)
            assert.equal("https://archive.org/download/bensaoud_gmail_20180817_1654/"
                .. "%D8%B4%D8%B1%D9%88%D8%AD%20%D8%B1%D8%B3%D8%A7%D8%A6%D9%84%20%D8%A7%D9%84%D8%A5%D9%85%D8%A7%D9%85"
                .. "%20%D8%A7%D9%84%D9%85%D8%AC%D8%AF%D8%AF%20%D9%85%D8%AD%D9%85%D8%AF%20%D8%A8%D9%86%20"
                .. "%D8%B9%D8%A8%D8%AF%D8%A7%D9%84%D9%88%D9%87%D8%A7%D8%A8%20%28%20%D9%81%D8%B6%D9%84%20"
                .. "%D8%A7%D9%84%D8%A5%D8%B3%D9%84%D8%A7%D9%85%20-%20%D9%83%D8%B4%D9%81%20"
                .. "%D8%A7%D9%84%D8%B4%D8%A8%D9%87%D8%A7%D8%AA%20%29.epub",
                item.files[1].url)
        end)

        it("orders Files with the default Preferred format first: EPUB, then PDF, then DjVu", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_english.json") }, "prideprejudice00aust")
            assert.same({ "EPUB", "PDF", "PDF" }, formats(item.files))
            assert.same({
                "prideprejudice00aust.epub",
                "prideprejudice00aust.pdf",
                "prideprejudice00aust_bw.pdf",
            }, names(item.files))
        end)

        it("orders Files by a given Preferred format order", function()
            local item = getItemWith({ 200, helpers.fixture("metadata_arabic.json") }, ARABIC_ID,
                { preferred = { "PDF", "EPUB", "DjVu" } })
            assert.same({ "PDF", "PDF", "EPUB" }, formats(item.files))
        end)

        it("leaves out Files the Internet Archive marks private", function()
            local data = json.decode(helpers.fixture("metadata_arabic.json"))
            for _, file in ipairs(data.files) do
                if file.format == "EPUB" then file.private = "true" end
            end
            local item = getItemWith({ 200, json.encode(data) }, ARABIC_ID)
            assert.same({ "PDF", "PDF" }, formats(item.files))
        end)

        it("returns no Files for an Item with nothing Openable", function()
            local item, err = getItemWith({ 200, helpers.fixture("metadata_no_openable.json") }, "download_more")
            assert.is_nil(err)
            assert.same({}, item.files)
        end)
    end)

    describe("errors", function()
        it("reports a missing Item", function()
            local item, err = getItemWith({ 200, helpers.fixture("metadata_missing.json") }, "no_such_item")
            assert.is_nil(item)
            assert.matches("not found", err)
        end)

        it("passes a transport error through", function()
            local item, err = getItemWith({ nil, "Network unreachable" }, ARABIC_ID)
            assert.is_nil(item)
            assert.equal("Network unreachable", err)
        end)

        it("turns malformed JSON into an error", function()
            local item, err = getItemWith({ 200, '{"files": [' }, ARABIC_ID)
            assert.is_nil(item)
            assert.truthy(err)
        end)
    end)
end)
