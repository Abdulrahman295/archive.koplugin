--[[--
The Download history screen: downloaded Files, newest first, with title,
author, format and date. Tapping opens the book, or offers to download it
again when the file is gone. Holding offers removal; the title-bar menu
clears the whole history.
]]

local BD = require("ui/bidi")
local ButtonDialog = require("ui/widget/buttondialog")
local ConfirmBox = require("ui/widget/confirmbox")
local Menu = require("ui/widget/menu")
local UIManager = require("ui/uimanager")
local _ = require("gettext")
local T = require("ffi/util").template

local HistoryMenu = Menu:extend{
    is_borderless = true,
    is_popout = false,
    covers_fullscreen = true,
    title_bar_fm_style = true,
    title_bar_left_icon = "appbar.menu",
    items_max_lines = 4,
}

--- The text of one entry: "Title — Author · EPUB · 2026-12-18".
function HistoryMenu.entryText(entry)
    local details = {}
    if entry.creator then table.insert(details, BD.auto(entry.creator)) end
    if entry.format then table.insert(details, BD.ltr(entry.format)) end
    if entry.date then table.insert(details, BD.ltr(os.date("%Y-%m-%d", entry.date))) end
    if not entry.exists then table.insert(details, _("file missing")) end
    local text = entry.title or entry.path
    if #details > 0 then
        text = text .. " — " .. table.concat(details, " · ")
    end
    return text
end

--- Shows the history.
-- @param opts.library      the Library
-- @param opts.on_open      function(entry) to open an entry's book
-- @param opts.on_download  function(entry) to download an entry again
function HistoryMenu.showHistory(opts)
    local menu = HistoryMenu:new{
        title = _("Download history"),
        item_table = {},
        library = opts.library,
        on_open = opts.on_open,
        on_download = opts.on_download,
    }
    menu:refresh()
    UIManager:show(menu)
    return menu
end

function HistoryMenu:refresh()
    local entries = {}
    for _i, entry in ipairs(self.library:list()) do
        table.insert(entries, {
            text = HistoryMenu.entryText(entry),
            dim = not entry.exists,
            history_entry = entry,
        })
    end
    if #entries == 0 then
        table.insert(entries, { text = _("No downloads yet."), select_enabled = false })
    end
    self:switchItemTable(nil, entries, -1, nil, T(_("%1 of %2 kept"), #self.library:list(), self.library.HISTORY_LIMIT))
end

function HistoryMenu:onMenuSelect(item)
    local entry = item.history_entry
    if not entry then return true end
    if entry.exists then
        self.on_open(entry)
    else
        UIManager:show(ConfirmBox:new{
            text = T(_("This file is no longer on the device:\n%1\n\nDownload it again?"), BD.filepath(entry.path)),
            ok_text = _("Download"),
            ok_callback = function() self.on_download(entry) end,
        })
    end
    return true
end

function HistoryMenu:onMenuHold(item)
    local entry = item.history_entry
    if not entry then return true end
    local dialog
    dialog = ButtonDialog:new{
        title = entry.title,
        buttons = {
            {
                {
                    id = "remove",
                    text = _("Remove from history"),
                    callback = function()
                        UIManager:close(dialog)
                        self.library:remove(entry.path)
                        self:refresh()
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    return true
end

function HistoryMenu:onLeftButtonTap()
    local dialog
    dialog = ButtonDialog:new{
        buttons = {
            {
                {
                    id = "clear",
                    text = _("Clear history"),
                    enabled = #self.library:list() > 0,
                    callback = function()
                        UIManager:close(dialog)
                        UIManager:show(ConfirmBox:new{
                            text = _("Clear the whole Download history? Downloaded files are kept."),
                            ok_text = _("Clear"),
                            ok_callback = function()
                                self.library:clear()
                                self:refresh()
                            end,
                        })
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    return true
end

return HistoryMenu
