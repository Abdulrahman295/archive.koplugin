local Catalog = require("iarchive/application/catalog")
local helpers = require("helpers")

local function searchWith(reply, query)
    local transport = helpers.fakeTransport(reply)
    local catalog = Catalog.new{ transport = transport }
    local result, err = catalog:search(query)
    return result, err, transport.requests[1]
end

local function sentQuery(request)
    return helpers.queryParams(request.url).q[1]
end

describe("Catalog search", function()
    describe("outgoing request", function()
        it("calls the advanced search endpoint for JSON output", function()
            local _, _, request = searchWith({ 200, helpers.fixture("search_empty.json") },
                { text = "pride prejudice" })
            assert.matches("^https://archive%.org/advancedsearch%.php%?", request.url)
            assert.same({ "json" }, helpers.queryParams(request.url).output)
        end)

        it("restricts results to Open Items with an Openable File", function()
            local _, _, request = searchWith({ 200, helpers.fixture("search_empty.json") },
                { text = "pride" })
            local q = sentQuery(request)
            assert.matches("mediatype:texts", q, 1, true)
            assert.matches("-collection:inlibrary", q, 1, true)
            assert.matches("-access-restricted-item:true", q, 1, true)
            assert.matches('format:(EPUB OR "Text PDF" OR "Image Container PDF" OR DjVu OR MOBI OR FictionBook OR "Comic Book ZIP")', q, 1, true)
        end)

        it("matches the text against title and creator only", function()
            local _, _, request = searchWith({ 200, helpers.fixture("search_empty.json") },
                { text = "  pride   prejudice " })
            assert.matches("(title:(pride AND prejudice) OR creator:(pride AND prejudice))", sentQuery(request), 1, true)
        end)

        it("escapes query syntax typed by the reader", function()
            local _, _, request = searchWith({ 200, helpers.fixture("search_empty.json") },
                { text = 'a:b (c) "d"' })
            assert.matches([[title:(a\:b AND \(c\) AND \"d\")]], sentQuery(request), 1, true)
        end)

        it("asks for the fields shown in results", function()
            local _, _, request = searchWith({ 200, helpers.fixture("search_empty.json") },
                { text = "x" })
            assert.same({ "identifier", "title", "creator", "year", "date", "downloads" },
                helpers.queryParams(request.url)["fl[]"])
        end)

        it("uses the large-content timeouts", function()
            local _, _, request = searchWith({ 200, helpers.fixture("search_empty.json") },
                { text = "x" })
            assert.equal("large", request.timeout)
        end)

        it("refuses an empty query without calling the network", function()
            local transport = helpers.fakeTransport()
            local catalog = Catalog.new{ transport = transport }
            local result, err = catalog:search{ text = "   " }
            assert.is_nil(result)
            assert.truthy(err)
            assert.equal(0, #transport.requests)
        end)
    end)

    describe("response parsing", function()
        it("parses a real Arabic response into Items", function()
            local result = searchWith({ 200, helpers.fixture("search_arabic.json") }, { text = "الإمام" })
            assert.equal(6808, result.total)
            assert.equal(5, #result.items)
            assert.same({
                id = "bensaoud_gmail_20180817_1654",
                title = "شروح رسائل الإمام المجدد محمد بن عبدالوهاب ( فضل الإسلام كشف الشبهات )",
                creator = "عبدالرزاق",
                downloads = 273,
            }, result.items[2])
        end)

        it("takes the year from year, falling back to date", function()
            local result = searchWith({ 200, helpers.fixture("search_arabic.json") }, { text = "x" })
            assert.equal("2021", result.items[3].year)
            assert.is_nil(result.items[1].year)
        end)

        it("joins several creators", function()
            local result = searchWith({ 200, helpers.fixture("search_english.json") }, { text = "x" })
            assert.equal("Austen, Jane, 1775-1817; Thomson, Hugh, 1860-1920, ill", result.items[1].creator)
            assert.equal("Pride and prejudice", result.items[1].title)
        end)

        it("returns no Items for an empty result", function()
            local result = searchWith({ 200, helpers.fixture("search_empty.json") }, { text = "zzz" })
            assert.equal(0, result.total)
            assert.same({}, result.items)
            assert.is_false(result.has_more)
        end)
    end)

    describe("errors", function()
        it("passes a transport error through as an error", function()
            local result, err = searchWith({ nil, "Network unreachable" }, { text = "x" })
            assert.is_nil(result)
            assert.equal("Network unreachable", err)
        end)

        it("turns an HTTP error status into an error", function()
            local result, err = searchWith({ 503, "Service Unavailable" }, { text = "x" })
            assert.is_nil(result)
            assert.matches("503", err)
        end)

        it("turns malformed JSON into an error", function()
            local result, err = searchWith({ 200, "<html>oops" }, { text = "x" })
            assert.is_nil(result)
            assert.truthy(err)
        end)

        it("turns a JSON body without a response into an error", function()
            local result, err = searchWith({ 200, '{"error":"bad query"}' }, { text = "x" })
            assert.is_nil(result)
            assert.truthy(err)
        end)
    end)
end)
