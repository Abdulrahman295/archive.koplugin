--[[--
Arabic query normalization, used by the Catalog when the Search language is
Arabic.

`Arabic.variants(term)` strips tashkeel and tatweel, then returns the
spellings to search for: each alef may be any of ا أ إ آ, and a final ya may
be ي or ى. The alef of the definite article is left alone, there is no ta
marbuta (ة/ه) expansion, and the number of variants is capped.
]]

local Arabic = {}

--- Most spellings searched for one term.
Arabic.MAX_VARIANTS = 16

local ALEF = "ا"
local ALEF_VARIANTS = { "ا", "أ", "إ", "آ" }
local YA_VARIANTS = { "ي", "ى" }

-- Spellings folded onto the plain letter before expanding.
local FOLD = {
    ["أ"] = ALEF, ["إ"] = ALEF, ["آ"] = ALEF, ["ٱ"] = ALEF,
    ["ى"] = "ي",
}

-- Single-letter prefixes that may come before the definite article.
local ARTICLE_PREFIXES = { ["و"] = true, ["ف"] = true, ["ب"] = true, ["ك"] = true }

local function codepoint(char)
    local b1, b2 = char:byte(1, 2)
    if #char == 2 then return (b1 - 0xC0) * 0x40 + (b2 - 0x80) end
    return nil
end

-- Tashkeel (U+064B..U+065F), superscript alef (U+0670) and tatweel (U+0640).
local function isStripped(char)
    local code = codepoint(char)
    return code and ((code >= 0x064B and code <= 0x065F) or code == 0x0670 or code == 0x0640)
end

local function characters(term)
    local chars = {}
    for char in term:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if not isStripped(char) then
            table.insert(chars, FOLD[char] or char)
        end
    end
    return chars
end

-- The index of the article's alef ("ال", or "وال", "بال"...), if any.
local function articleAlef(chars)
    if chars[1] == ALEF and chars[2] == "ل" and #chars > 2 then return 1 end
    if ARTICLE_PREFIXES[chars[1]] and chars[2] == ALEF and chars[3] == "ل" and #chars > 3 then return 2 end
    return nil
end

-- Positions to vary, most useful first: the alef starting the word (after
-- any article), a final ya, then the other alefs in reading order.
local function variablePositions(chars)
    local article = articleAlef(chars)
    local first_letter = article and article + 2 or 1
    local positions = {}
    if chars[first_letter] == ALEF then
        table.insert(positions, { index = first_letter, options = ALEF_VARIANTS })
    end
    if #chars > 1 and chars[#chars] == "ي" then
        table.insert(positions, { index = #chars, options = YA_VARIANTS })
    end
    for index = first_letter + 1, #chars do
        if chars[index] == ALEF then
            table.insert(positions, { index = index, options = ALEF_VARIANTS })
        end
    end
    return positions
end

--- The normalized spellings to search for a term; the first is the plain
-- spelling.
function Arabic.variants(term)
    local chars = characters(term)
    if #chars == 0 then return { term } end

    -- Vary positions in priority order while the total stays within the cap.
    local chosen, total = {}, 1
    for _, position in ipairs(variablePositions(chars)) do
        if total * #position.options <= Arabic.MAX_VARIANTS then
            total = total * #position.options
            chosen[position.index] = position.options
        end
    end

    local variants = { "" }
    for index, char in ipairs(chars) do
        local options = chosen[index] or { char }
        local next_variants = {}
        for _, prefix in ipairs(variants) do
            for _, option in ipairs(options) do
                table.insert(next_variants, prefix .. option)
            end
        end
        variants = next_variants
    end
    return variants
end

return Arabic
