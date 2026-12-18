local Catalog = require("iarchive/application/catalog")
local Languages = require("iarchive/domain/languages")
local helpers = require("helpers")

local function queryFor(search)
    local transport = helpers.fakeTransport({ 200, helpers.fixture("search_empty.json") })
    local catalog = Catalog.new{ transport = transport }
    assert(catalog:search(search))
    return helpers.queryParams(transport.requests[1].url).q[1]
end

-- The alternatives searched for each term, e.g. { {"a", "b"}, {"c"} }.
local function titleTerms(query)
    local inner = query:match("%(title:%((.-)%) OR creator:")
    local groups = {}
    for group in (inner .. " AND "):gmatch("(.-) AND ") do
        local variants = {}
        for variant in (group:gsub("^%(", ""):gsub("%)$", "") .. " OR "):gmatch("(.-) OR ") do
            table.insert(variants, variant)
        end
        table.insert(groups, variants)
    end
    return groups
end

local function contains(list, value)
    for _, item in ipairs(list) do
        if item == value then return true end
    end
    return false
end

describe("Search language", function()
    describe("language table", function()
        it("lists Any first, then the languages, with names in their own script", function()
            local names = {}
            for i, language in ipairs(Languages.list) do names[i] = language.name end
            assert.same({ "Any", "العربية", "English", "Français", "Deutsch", "Español", "فارسی",
                "Türkçe", "اردو", "Русский", "Italiano" }, names)
        end)

        it("defaults to Arabic", function()
            assert.equal("ara", Languages.DEFAULT)
        end)

        it("finds a language by key, falling back to the default", function()
            assert.equal("English", Languages.get("eng").name)
            assert.equal("العربية", Languages.get("no-such-key").name)
        end)

        it("names a language from any of its tag variants", function()
            assert.equal("العربية", Languages.nameForTag("ara"))
            assert.equal("English", Languages.nameForTag("English"))
            assert.equal("Français", Languages.nameForTag("FRE"))
            assert.equal("xyz", Languages.nameForTag("xyz"))
        end)
    end)

    describe("language clause", function()
        it("adds all Arabic tag variants for Arabic", function()
            assert.matches("language:(ara OR Arabic OR ar)", queryFor{ text = "x", language = "ara" }, 1, true)
        end)

        it("adds the variants of each language", function()
            assert.matches("language:(eng OR English OR en)", queryFor{ text = "x", language = "eng" }, 1, true)
            assert.matches("language:(fre OR fra OR French OR fr)", queryFor{ text = "x", language = "fre" }, 1, true)
            assert.matches("language:(per OR fas OR Persian OR Farsi OR fa)", queryFor{ text = "x", language = "per" }, 1, true)
        end)

        it("adds no language clause for Any", function()
            assert.is_nil(queryFor{ text = "x", language = "any" }:find("language:", 1, true))
        end)

        it("adds no language clause when none is given", function()
            assert.is_nil(queryFor{ text = "x" }:find("language:", 1, true))
        end)
    end)

    describe("Arabic normalization", function()
        it("matches any alef/hamza spelling", function()
            local terms = titleTerms(queryFor{ text = "الإمام", language = "ara" })
            assert.equal(1, #terms)
            assert.is_true(contains(terms[1], "الامام"))
            assert.is_true(contains(terms[1], "الإمام"))
            assert.is_true(contains(terms[1], "الأمام"))
            assert.is_true(contains(terms[1], "الآمام"))
        end)

        it("finds hamza spellings from a plain-alef query too", function()
            local terms = titleTerms(queryFor{ text = "الامام", language = "ara" })
            assert.is_true(contains(terms[1], "الإمام"))
        end)

        it("does not vary the alef of the definite article", function()
            local terms = titleTerms(queryFor{ text = "الكتب", language = "ara" })
            assert.same({ { "الكتب" } }, terms)
        end)

        it("matches ya and alef maqsura at the end of a word", function()
            local terms = titleTerms(queryFor{ text = "مصطفى", language = "ara" })
            assert.same({ { "مصطفي", "مصطفى" } }, terms)
        end)

        it("strips tashkeel and tatweel", function()
            local plain = titleTerms(queryFor{ text = "الامام", language = "ara" })
            assert.same(plain, titleTerms(queryFor{ text = "الإِمَامُ", language = "ara" }))
            assert.same(plain, titleTerms(queryFor{ text = "الإمـــام", language = "ara" }))
        end)

        it("does not expand ta marbuta", function()
            local terms = titleTerms(queryFor{ text = "مكتبة", language = "ara" })
            assert.same({ { "مكتبة" } }, terms)
        end)

        it("expands each term on its own", function()
            local terms = titleTerms(queryFor{ text = "تفسير ابن كثير", language = "ara" })
            assert.equal(3, #terms)
            assert.same({ "تفسير" }, terms[1])
            assert.is_true(contains(terms[2], "إبن"))
            assert.same({ "كثير" }, terms[3])
        end)

        it("keeps the number of variants of a term bounded", function()
            local terms = titleTerms(queryFor{ text = "اااااااا", language = "ara" })
            assert.is_true(#terms[1] <= 16)
        end)

        it("leaves Arabic text untouched for a non-Arabic Search language", function()
            local query = queryFor{ text = "الإِمَام مصطفى", language = "eng" }
            assert.same({ { "الإِمَام" }, { "مصطفى" } }, titleTerms(query))
        end)

        it("leaves Arabic text untouched for Any", function()
            assert.same({ { "الإمام" } }, titleTerms(queryFor{ text = "الإمام", language = "any" }))
        end)

        it("leaves Latin terms alone under Arabic", function()
            assert.same({ { "Quran" } }, titleTerms(queryFor{ text = "Quran", language = "ara" }))
        end)
    end)
end)
