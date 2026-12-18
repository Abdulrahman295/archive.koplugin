--[[--
Internet Archive: search the Internet Archive and download openly available
books.

The plugin's modules are layered; each depends only on layers above it in
this list:
- iarchive/domain: pure rules (Arabic spelling variants, Search languages)
- iarchive/application: the use cases, with storage and HTTP injected:
  catalog (search, Item details), library (file paths, Download history),
  preferences (the reader's choices)
- iarchive/adapters: KOReader-backed transport (HTTP) and settings (file)
- iarchive/ui: the dialogs and menus

This file is the composition root: the only place that knows the adapters
and hands them to the application and ui modules. It also owns the screens' lifetimes (a new search replaces the old results,
opening a book closes every screen) and the download flow.

@module koplugin.archive
]]

local BD = require("ui/bidi")
local Dispatcher = require("dispatcher")
local InfoMessage = require("ui/widget/infomessage")
local NetworkMgr = require("ui/network/manager")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")
local T = require("ffi/util").template

local Archive = WidgetContainer:extend{
    name = "archive",
    is_doc_only = false,
}

function Archive:onDispatcherRegisterActions()
    Dispatcher:registerAction("archive_search", {
        category = "none",
        event = "ArchiveSearch",
        title = _("Internet Archive search"),
        general = true,
    })
end

function Archive:init()
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

function Archive:getSettings()
    if not self.settings then
        self.settings = require("iarchive/adapters/settings").open()
    end
    return self.settings
end

--- The reader's choices; see iarchive/application/preferences.
function Archive:getPreferences()
    if not self.preferences then
        self.preferences = require("iarchive/application/preferences").new{
            store = self:getSettings(),
            home_folder = function() return require("apps/filemanager/filemanagerutil").getHomeFolder() end,
        }
    end
    return self.preferences
end

function Archive:getCatalog()
    if not self.catalog then
        local Transport = require("iarchive/adapters/transport")
        self.catalog = require("iarchive/application/catalog").new{
            transport = Transport.request,
        }
    end
    return self.catalog
end

function Archive:addToMainMenu(menu_items)
    menu_items.internet_archive = {
        text = _("Internet Archive"),
        sorting_hint = "search",
        sub_item_table_func = function() return self:getMenuItems() end,
    }
end

function Archive:getMenuItems()
    return {
        {
            text = _("Search"),
            callback = function() self:showSearch() end,
        },
        {
            text = _("Download history"),
            callback = function() self:showHistory() end,
        },
        {
            text = _("Settings"),
            sub_item_table_func = function() return self:getSettingsItems() end,
        },
    }
end

function Archive:getSettingsItems()
    return require("iarchive/ui/settingsmenu").items(self:getPreferences())
end

function Archive:onArchiveSearch()
    self:showSearch()
    return true
end

-- A path as shown to the reader: relative to the home folder when inside it.
local function displayPath(path)
    return BD.filepath(require("apps/filemanager/filemanagerutil").abbreviate(path))
end

local function showMessage(text)
    UIManager:show(InfoMessage:new{ text = text })
end

function Archive:showSearch(text)
    require("iarchive/ui/searchdialog").show{
        text = text or self.last_text,
        preferences = self:getPreferences(),
        on_search = function(query_text) self:search(query_text) end,
    }
end

function Archive:search(text)
    self.last_text = text
    if not text:find("%S") then
        showMessage(_("Please enter a title or author to search for."))
        return
    end
    NetworkMgr:runWhenOnline(function() self:runSearch(text) end)
end

function Archive:runSearch(text)
    local query = self:getPreferences():searchQuery(text)
    local busy = InfoMessage:new{ text = _("Searching the Internet Archive…") }
    UIManager:show(busy)
    UIManager:forceRePaint()
    local result, err = self:getCatalog():search(query)
    UIManager:close(busy)
    if not result then
        showMessage(err)
        return
    end
    if #result.items == 0 then
        showMessage(_("No results. Try other words or another language."))
        return
    end
    -- A new search replaces the results of the last one.
    if self.results_menu then UIManager:close(self.results_menu) end
    self.results_menu = require("iarchive/ui/resultsmenu").showResults{
        title = text,
        result = result,
        on_select = function(item) self:showItem(item) end,
        on_new_search = function() self:showSearch() end,
        load_page = function(page)
            local next_query = {}
            for key, value in pairs(query) do next_query[key] = value end
            next_query.page = page
            return self:getCatalog():search(next_query)
        end,
    }
    self.results_menu.close_callback = function() self.results_menu = nil end
end

function Archive:getLibrary()
    if not self.library then
        self.library = require("iarchive/application/library").new{ store = self:getSettings() }
    end
    return self.library
end

function Archive:showItem(summary)
    NetworkMgr:runWhenOnline(function() self:loadItem(summary) end)
end

function Archive:loadItem(summary)
    local busy = InfoMessage:new{ text = _("Loading details…") }
    UIManager:show(busy)
    UIManager:forceRePaint()
    local item, err = self:getCatalog():getItem(summary.id, { preferred = self:getPreferences():get("preferred_formats") })
    UIManager:close(busy)
    if not item then
        showMessage(err)
        return
    end
    self.details_view = require("iarchive/ui/detailsview").show{
        item = item,
        on_download = function(file) self:download(item, file) end,
        on_close = function() self.details_view = nil end,
    }
end

function Archive:download(item, file)
    local path = self:getLibrary():targetPath(item, file, self:getPreferences():get("download_folder"))
    if require("util").fileExists(path) then
        UIManager:show(require("ui/widget/confirmbox"):new{
            text = T(_("A file with this name already exists:\n%1\n\nOverwrite it?"), displayPath(path)),
            ok_text = _("Overwrite"),
            ok_callback = function() self:downloadWhenOnline(item, file, path) end,
        })
        return
    end
    self:downloadWhenOnline(item, file, path)
end

-- Starts the download now if online; otherwise asks to turn Wi-Fi on and
-- starts it once connected.
function Archive:downloadWhenOnline(item, file, path)
    NetworkMgr:runWhenOnline(function() self:startDownload(item, file, path) end)
end

function Archive:startDownload(item, file, path)
    require("iarchive/ui/downloader").start{
        fetch = require("iarchive/adapters/transport").download,
        url = file.url,
        path = path,
        size = file.size,
        title = item.title,
        on_done = function(done_path) self:onDownloaded(item, file, done_path) end,
        on_error = function(message) self:onDownloadFailed(item, file, path, message) end,
    }
end

function Archive:onDownloadFailed(item, file, path, message)
    UIManager:show(require("ui/widget/confirmbox"):new{
        text = T(_("Download failed:\n%1"), message),
        ok_text = _("Retry"),
        cancel_text = _("Close"),
        ok_callback = function() self:downloadWhenOnline(item, file, path) end,
    })
end

function Archive:onDownloaded(item, file, path)
    self:getLibrary():record{
        item_id = item.id,
        title = item.title,
        creator = item.creator,
        format = file.format,
        label = file.label,
        name = file.name,
        ext = file.ext,
        size = file.size,
        url = file.url,
        path = path,
    }
    if self.history_menu then self.history_menu:refresh() end
    UIManager:show(require("ui/widget/confirmbox"):new{
        text = T(_("Downloaded to:\n%1\n\nOpen it now?"), displayPath(path)),
        ok_text = _("Open"),
        cancel_text = _("Later"),
        ok_callback = function() self:openBook(path) end,
    })
end

function Archive:showHistory()
    if self.history_menu then UIManager:close(self.history_menu) end
    self.history_menu = require("iarchive/ui/historymenu").showHistory{
        library = self:getLibrary(),
        on_open = function(entry) self:openBook(entry.path) end,
        on_download = function(entry) self:downloadAgain(entry) end,
    }
    self.history_menu.close_callback = function() self.history_menu = nil end
end

--- Downloads a history entry's File again, to the path it had.
function Archive:downloadAgain(entry)
    local item = { id = entry.item_id, title = entry.title, creator = entry.creator }
    local file = {
        format = entry.format, label = entry.label, name = entry.name,
        ext = entry.ext, size = entry.size, url = entry.url,
    }
    self:downloadWhenOnline(item, file, entry.path)
end

--- Closes the plugin's screens and opens a book in the reader.
function Archive:closeScreens()
    for _i, key in ipairs({ "details_view", "results_menu", "history_menu" }) do
        if self[key] then
            UIManager:close(self[key])
            self[key] = nil
        end
    end
end

function Archive:openBook(path)
    self:closeScreens()
    require("apps/reader/readerui"):showReader(path)
end

return Archive
