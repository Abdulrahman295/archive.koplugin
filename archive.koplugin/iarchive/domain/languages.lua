--[[--
The Search language table.

Each language has a key, its name in its own script, and the tag variants
the Internet Archive uses for it in the `language` field (checked against the
live index, 18 Dec 2026). Adding a language is a one-entry change.
]]

local Languages = {}

Languages.ANY = "any"
Languages.DEFAULT = "ara"

Languages.list = {
    { key = "any", name = "Any",      tags = {} },
    { key = "ara", name = "العربية",  tags = { "ara", "Arabic", "ar" } },
    { key = "eng", name = "English",  tags = { "eng", "English", "en" } },
    { key = "fre", name = "Français", tags = { "fre", "fra", "French", "fr" } },
    { key = "ger", name = "Deutsch",  tags = { "ger", "deu", "German", "de" } },
    { key = "spa", name = "Español",  tags = { "spa", "Spanish", "es" } },
    { key = "per", name = "فارسی",    tags = { "per", "fas", "Persian", "Farsi", "fa" } },
    { key = "tur", name = "Türkçe",   tags = { "tur", "Turkish", "tr" } },
    { key = "urd", name = "اردو",     tags = { "urd", "Urdu", "ur" } },
    { key = "rus", name = "Русский",  tags = { "rus", "Russian", "ru" } },
    { key = "ita", name = "Italiano", tags = { "ita", "Italian", "it" } },
}

local by_key, by_tag = {}, {}
for _, language in ipairs(Languages.list) do
    by_key[language.key] = language
    for _, tag in ipairs(language.tags) do
        by_tag[tag:lower()] = language
    end
end

--- The language with this key, or the default language.
function Languages.get(key)
    return by_key[key] or by_key[Languages.DEFAULT]
end

--- A readable name for an Internet Archive language tag, e.g. "ara" ->
-- "العربية". Unknown tags are returned as they are.
function Languages.nameForTag(tag)
    local language = tag and by_tag[tostring(tag):lower()]
    return language and language.name or tag
end

return Languages
