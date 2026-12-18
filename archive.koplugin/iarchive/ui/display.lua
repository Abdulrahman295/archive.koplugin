--[[--
Small helpers shared by the search, results and details screens.
]]

local Display = {}

--- Shown for a field the Internet Archive does not give.
Display.UNKNOWN = "-"

--- The value as text, or "-" when it is missing or empty.
function Display.orUnknown(value)
    if value == nil or value == "" then return Display.UNKNOWN end
    return tostring(value)
end

--- 1234567 -> "1,234,567"; nil -> "-".
function Display.count(count)
    if count == nil then return Display.UNKNOWN end
    local formatted = tostring(math.floor(count)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (formatted:gsub("^,", ""))
end

--- Icons, as glyphs of the symbols font KOReader ships as a fallback for
-- all its text (Nerd Fonts' Font Awesome range), so they sit inside
-- labels and buttons, follow the text direction, and need no image files.
Display.ICON = {
    archive = "\u{F19C}",     -- building with columns
    search = "\u{F002}",      -- magnifier
    close = "\u{F00D}",       -- cross
    language = "\u{F0AC}",    -- globe
    format = "\u{F15C}",      -- page with text
    sort = "\u{F161}",        -- sorted bars
    author = "\u{F007}",      -- person
    year = "\u{F073}",        -- calendar
    downloads = "\u{F019}",   -- arrow into tray
    description = "\u{F036}", -- lines of text
    info = "\u{F05A}",        -- circled i
    book = "\u{F02D}",        -- closed book
}

--- "icon  text", with a little room (an en space) between them.
function Display.withIcon(icon, text)
    return icon .. "\u{2002}" .. text
end

-- The code point of a 3-byte UTF-8 character.
local function codePoint3(char)
    local b1, b2, b3 = char:byte(1, 3)
    return (b1 - 0xE0) * 4096 + (b2 - 0x80) * 64 + (b3 - 0x80)
end

--- Whether the first letter of the text is in Arabic script, the way the
-- text's own direction is decided. Digits, spaces and punctuation are
-- skipped.
function Display.isArabic(text)
    if not text then return false end
    for char in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        local b1 = char:byte(1)
        if #char == 1 then
            if char:match("%a") then return false end
        elseif #char == 2 then
            -- U+0600-06FF and U+0740-077F
            if (b1 >= 0xD8 and b1 <= 0xDB) or b1 == 0xDD then return true end
            -- U+00C0 onwards: other letters (U+0080-00BF are symbols)
            if b1 >= 0xC3 then return false end
        elseif #char == 3 and b1 == 0xEF then
            local cp = codePoint3(char)
            -- Arabic presentation forms
            if (cp >= 0xFB50 and cp <= 0xFDFF) or (cp >= 0xFE70 and cp <= 0xFEFF) then return true end
        elseif #char == 3 and b1 ~= 0xE2 then
            -- other scripts (U+2000-2FFF are punctuation and symbols)
            return false
        end
    end
    return false
end

--- The labels of a results row for a book with an Arabic title.
Display.ARABIC_ROW_LABELS = {
    author = "الناشر/المؤلف: %1",
    downloads = "التنزيلات: %1",
}

return Display
