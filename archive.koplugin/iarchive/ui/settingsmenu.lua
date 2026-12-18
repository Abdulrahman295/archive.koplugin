--[[--
The Settings submenu: Download folder, Preferred format order and Results
per page, each read and saved through Preferences.

    sub_item_table_func = function() return SettingsMenu.items(prefs) end
]]

local BD = require("ui/bidi")
local UIManager = require("ui/uimanager")
local _ = require("gettext")
local T = require("ffi/util").template

local Preferences = require("iarchive/application/preferences")

local SettingsMenu = {}

local function refresh(touchmenu_instance)
    if touchmenu_instance then touchmenu_instance:updateItems() end
end

local function chooseDownloadFolder(preferences, touchmenu_instance)
    require("ui/downloadmgr"):new{
        onConfirm = function(path)
            preferences:set("download_folder", path)
            refresh(touchmenu_instance)
        end,
    }:chooseDir(preferences:get("download_folder"))
end

local function choosePreferredFormats(preferences, touchmenu_instance)
    local items = {}
    for i, format in ipairs(preferences:get("preferred_formats")) do
        items[i] = { text = format, format = format }
    end
    UIManager:show(require("ui/widget/sortwidget"):new{
        title = _("Preferred format order"),
        item_table = items,
        callback = function()
            local order = {}
            for i, item in ipairs(items) do order[i] = item.format end
            preferences:set("preferred_formats", order)
            refresh(touchmenu_instance)
        end,
    })
end

local function choosePerPage(preferences, touchmenu_instance)
    UIManager:show(require("ui/widget/spinwidget"):new{
        title_text = _("Results per page"),
        value = preferences:get("per_page"),
        value_min = Preferences.PER_PAGE_MIN,
        value_max = Preferences.PER_PAGE_MAX,
        value_step = 5,
        value_hold_step = 20,
        default_value = 20,
        callback = function(spin)
            preferences:set("per_page", spin.value)
            refresh(touchmenu_instance)
        end,
    })
end

--- The submenu's items.
function SettingsMenu.items(preferences)
    return {
        {
            text_func = function()
                local folder = preferences:get("download_folder")
                return T(_("Download folder: %1"),
                    BD.dirpath(require("apps/filemanager/filemanagerutil").abbreviate(folder)))
            end,
            help_text = _("Where downloaded books are saved. Hold to go back to the Archive folder in your home folder."),
            keep_menu_open = true,
            callback = function(touchmenu_instance) chooseDownloadFolder(preferences, touchmenu_instance) end,
            hold_callback = function(touchmenu_instance)
                preferences:set("download_folder", nil)
                refresh(touchmenu_instance)
            end,
        },
        {
            text_func = function()
                return T(_("Preferred format: %1"), table.concat(preferences:get("preferred_formats"), " > "))
            end,
            keep_menu_open = true,
            callback = function(touchmenu_instance) choosePreferredFormats(preferences, touchmenu_instance) end,
        },
        {
            text_func = function() return T(_("Results per page: %1"), preferences:get("per_page")) end,
            keep_menu_open = true,
            callback = function(touchmenu_instance) choosePerPage(preferences, touchmenu_instance) end,
        },
    }
end

return SettingsMenu
