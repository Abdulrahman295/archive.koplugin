--[[--
The search dialog: a text box, the Language / Format / Sort by pickers, and
a Search button.

    SearchDialog.show{ text = "…", preferences = prefs, on_search = fn }

Each picker reads and saves its choice through Preferences. Picking closes
the dialog for the list of choices, then shows the dialog again with the
typed text kept.
]]

local ButtonDialog = require("ui/widget/buttondialog")
local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local _ = require("gettext")

local Catalog = require("iarchive/application/catalog")
local Display = require("iarchive/ui/display")
local Languages = require("iarchive/domain/languages")
local T = require("ffi/util").template

local SearchDialog = {}

local FORMAT_NAMES = {
    any = _("Any"), EPUB = "EPUB", PDF = "PDF", DjVu = "DjVu",
}
local SORT_NAMES = {
    relevance = _("Relevance"), downloads = _("Most downloaded"), newest = _("Newest"),
}

local function choices(keys, names)
    local list = {}
    for i, key in ipairs(keys) do
        list[i] = { key = key, name = names[key] }
    end
    return list
end

local function languageChoices()
    local list = {}
    for i, language in ipairs(Languages.list) do
        list[i] = { key = language.key, name = language.key == Languages.ANY and _("Any") or language.name }
    end
    return list
end

-- The pickers, showing the current choices.
local function pickers(preferences)
    local function picker(name, label, icon, choice_list, columns)
        return SearchDialog.choicePicker{
            label = label,
            icon = icon,
            choices = choice_list,
            current = preferences:get(name),
            on_choose = function(key) preferences:set(name, key) end,
            columns = columns,
        }
    end
    return {
        picker("search_language", _("Language"), Display.ICON.language, languageChoices()),
        picker("search_format", _("Format"), Display.ICON.format, choices(Catalog.FORMAT_FILTERS, FORMAT_NAMES)),
        picker("search_sort", _("Sort by"), Display.ICON.sort, choices(Catalog.SORTS, SORT_NAMES), 1),
    }
end

--- Shows the dialog.
-- @param opts.text        text to prefill
-- @param opts.preferences Preferences, for the pickers
-- @param opts.on_search   function(text)
function SearchDialog.show(opts)
    local dialog
    local buttons = {}
    local picker_row = {}
    for index, picker in ipairs(opts.preferences and pickers(opts.preferences) or {}) do
        table.insert(picker_row, {
            id = "picker_" .. index,
            text = picker.label,
            callback = function()
                local text = dialog:getInputText()
                UIManager:close(dialog)
                picker.choose(function()
                    SearchDialog.show{ text = text, preferences = opts.preferences, on_search = opts.on_search }
                end)
            end,
        })
        -- Keep rows narrow enough for long Arabic labels.
        if #picker_row == 2 then
            table.insert(buttons, picker_row)
            picker_row = {}
        end
    end
    if #picker_row > 0 then table.insert(buttons, picker_row) end
    table.insert(buttons, {
        {
            text = Display.withIcon(Display.ICON.close, _("Cancel")),
            id = "close",
            callback = function() UIManager:close(dialog) end,
        },
        {
            text = Display.withIcon(Display.ICON.search, _("Search")),
            id = "search",
            is_enter_default = true,
            callback = function()
                local text = dialog:getInputText()
                UIManager:close(dialog)
                opts.on_search(text)
            end,
        },
    })

    dialog = InputDialog:new{
        title = Display.withIcon(Display.ICON.archive, _("Search the Internet Archive")),
        input = opts.text or "",
        input_hint = _("Title or author"),
        buttons = buttons,
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
    return dialog
end

--- Makes a picker that offers a list of choices.
-- @param opts.label     e.g. "Language"; the button reads "Language: X ▼"
-- @param opts.icon      optional icon glyph shown before the label
-- @param opts.choices   list of { key = ..., name = ... }
-- @param opts.current   the key chosen now
-- @param opts.on_choose function(key) when the reader picks one
-- @param opts.columns   choices per row (default 2)
function SearchDialog.choicePicker(opts)
    local current_name = opts.current
    for _i, choice in ipairs(opts.choices) do
        if choice.key == opts.current then current_name = choice.name end
    end
    return {
        label = opts.icon and Display.withIcon(opts.icon, T(_("%1: %2 ▼"), opts.label, current_name))
            or T(_("%1: %2 ▼"), opts.label, current_name),
        choose = function(reopen)
            local chooser
            local buttons, row = {}, {}
            for _i, choice in ipairs(opts.choices) do
                local key = choice.key
                table.insert(row, {
                    id = "choice_" .. tostring(key),
                    text = (key == opts.current and "✓ " or "") .. choice.name,
                    callback = function()
                        UIManager:close(chooser)
                        opts.on_choose(key)
                        reopen()
                    end,
                })
                if #row == (opts.columns or 2) then
                    table.insert(buttons, row)
                    row = {}
                end
            end
            if #row > 0 then table.insert(buttons, row) end
            chooser = ButtonDialog:new{
                title = opts.icon and Display.withIcon(opts.icon, opts.label) or opts.label,
                title_align = "center",
                buttons = buttons,
                -- Tapping outside keeps the current choice.
                tap_close_callback = reopen,
            }
            UIManager:show(chooser)
        end,
    }
end

return SearchDialog
