local Catalog = require("iarchive/application/catalog")
local helpers = require("helpers")

local function requestFor(search, body)
    local transport = helpers.fakeTransport({ 200, body or helpers.fixture("search_empty.json") })
    local catalog = Catalog.new{ transport = transport }
    local result = assert(catalog:search(search))
    return helpers.queryParams(transport.requests[1].url), result
end

local function formatClause(params)
    return params.q[1]:match("(format:%b())")
end

-- A real response with its total changed.
local function responseWithTotal(total)
    return (helpers.fixture("search_arabic.json"):gsub('"numFound":%d+', '"numFound":' .. total))
end

describe("Catalog search filters, sort and paging", function()
    describe("format filter", function()
        it("searches every Openable format for any format", function()
            local any = formatClause(requestFor{ text = "x", format = "any" })
            assert.equal('format:(EPUB OR "Text PDF" OR "Image Container PDF" OR DjVu OR MOBI OR FictionBook OR "Comic Book ZIP")', any)
            assert.equal(any, formatClause(requestFor{ text = "x" }))
        end)

        it("maps EPUB, PDF and DjVu to their Internet Archive format values", function()
            assert.equal("format:(EPUB)", formatClause(requestFor{ text = "x", format = "EPUB" }))
            assert.equal('format:("Text PDF" OR "Image Container PDF")', formatClause(requestFor{ text = "x", format = "PDF" }))
            assert.equal("format:(DjVu)", formatClause(requestFor{ text = "x", format = "DjVu" }))
        end)

        it("has exactly one format clause", function()
            local params = requestFor{ text = "x", format = "PDF" }
            local _, count = params.q[1]:gsub("format:", "")
            assert.equal(1, count)
        end)
    end)

    describe("sort", function()
        it("sends no sort for relevance", function()
            assert.is_nil(requestFor{ text = "x", sort = "relevance" }["sort[]"])
            assert.is_nil(requestFor{ text = "x" }["sort[]"])
        end)

        it("sorts by downloads for most downloaded", function()
            assert.same({ "downloads desc" }, requestFor{ text = "x", sort = "downloads" }["sort[]"])
        end)

        it("sorts by publication date for newest", function()
            assert.same({ "publicdate desc" }, requestFor{ text = "x", sort = "newest" }["sort[]"])
        end)
    end)

    describe("paging", function()
        it("sends page and rows", function()
            local params = requestFor{ text = "x", page = 3, per_page = 50 }
            assert.same({ "3" }, params.page)
            assert.same({ "50" }, params.rows)
        end)

        it("defaults to the first page of 20", function()
            local params = requestFor{ text = "x" }
            assert.same({ "1" }, params.page)
            assert.same({ "20" }, params.rows)
        end)

        it("has more when later pages remain", function()
            local _, result = requestFor({ text = "x", page = 2, per_page = 20 }, responseWithTotal(45))
            assert.is_true(result.has_more)
        end)

        it("has no more on the last, partial page", function()
            local _, result = requestFor({ text = "x", page = 3, per_page = 20 }, responseWithTotal(45))
            assert.is_false(result.has_more)
        end)

        it("has no more when the last page is exactly full", function()
            local _, result = requestFor({ text = "x", page = 2, per_page = 20 }, responseWithTotal(40))
            assert.is_false(result.has_more)
        end)

        it("has no more when a page comes back empty, whatever the total says", function()
            local empty_page = helpers.fixture("search_empty.json"):gsub('"numFound":%d+', '"numFound":500')
            local _, result = requestFor({ text = "x", page = 9, per_page = 20 }, empty_page)
            assert.is_false(result.has_more)
        end)
    end)
end)
