-- The scenario scripts/e2e/ui_smoke.lua drives. Each step acts like a reader
-- would, then saves a screenshot.
return function(t)
    local plugin = t.plugin

    t.step("menu entry", function()
        local menu_items = {}
        plugin:addToMainMenu(menu_items)
        local entry = assert(menu_items.internet_archive, "no Internet Archive entry")
        assert(entry.sorting_hint == "search", "not in the Search menu")
        local texts = {}
        for i, item in ipairs(entry.sub_item_table_func()) do texts[i] = item.text end
        assert(table.concat(texts, "|") == "Search|Download history|Settings", table.concat(texts, "|"))
    end)

    t.step("search dialog", function()
        plugin:onArchiveSearch()
        t.shoot("search-dialog")
        t.closeTop()
    end)

    t.step("empty query message", function()
        plugin:search("   ")
        t.shoot("empty-query")
        t.closeTop()
    end)

    t.step("Arabic search results", function()
        plugin:search("الإمام")
        t.shoot("results-arabic")
        local menu = plugin.results_menu
        local rows = 0
        for _, widget in ipairs(menu.item_group) do
            if widget.entry then rows = rows + 1 end
        end
        assert(rows == menu.perpage, "page shows " .. rows .. " of " .. menu.perpage .. " rows")
        local lines, rtl = require("iarchive/ui/resultrow").lines(menu.item_table[1].archive_item)
        assert(rtl, "Arabic title row is not right to left: " .. lines[1])
        assert(lines[2]:find("\u{2002}الناشر/المؤلف: ") and lines[3]:find("\u{2002}التنزيلات: "), table.concat(lines, " | "))
        -- The title bar's search icon opens the search dialog, text kept.
        menu:onLeftButtonTap()
        local dialog = t.findWidget(function(w) return w.getInputText end)
        assert(dialog and dialog:getInputText() == "الإمام", "search icon did not open the dialog with the text")
        t.shoot("results-new-search")
        t.UIManager:close(dialog)
        t.UIManager:forceRePaint()
        assert(plugin.results_menu, "no results menu")
    end)

    t.step("English search results", function()
        t.closeTop()
        plugin:search("pride prejudice")
        t.shoot("results-english")
    end)

    t.step("no results message", function()
        t.closeTop()
        plugin:search("zzqqxxnotabook")
        t.shoot("no-results")
        t.closeTop()
    end)

    -- Issue 02: details, download, open.
    local ARABIC_ID = "d2007me_gmail_20170913"

    t.step("Arabic search then Item details", function()
        plugin:search("الامام محمد احمد المهدي")
        assert(plugin.results_menu, "no results")
        plugin:showItem({ id = "bensaoud_gmail_20180817_1654" })
        assert(plugin.details_view, "no details view")
        local view = plugin.details_view
        local Display = require("iarchive/ui/display")
        assert(view.chip_texts[2] == Display.withIcon(Display.ICON.year, "-"), "unknown year not shown as -: " .. view.chip_texts[2])
        local first = view.button_table:getButtonById("file_1")
        assert(first.text:find("\u{2002}EPUB"), "first File button is " .. first.text)
        t.shoot("details-arabic")
    end)

    t.step("back from details returns to the results", function()
        t.closeTop()
        assert(t.topWidget() == plugin.results_menu, "results menu is not on top")
        t.shoot("back-to-results")
    end)

    t.step("Item without Openable Files", function()
        plugin:showItem({ id = "download_more" })
        t.shoot("details-no-files")
        t.closeTop()
    end)

    t.step("download a File with progress, then offer to open it", function()
        local item = assert(plugin:getCatalog():getItem(ARABIC_ID))
        plugin:download(item, item.files[1])
        t.shoot("download-progress")
        local confirm = t.waitFor(function(widget)
            return widget.text and widget.text:find("Open it now") and widget
        end, 120)
        assert(confirm, "no open-it-now prompt")
        t.shoot("download-done")
        local path = plugin:getLibrary():targetPath(item, item.files[1], plugin:getPreferences():get("download_folder"))
        local handle = assert(io.open(path, "rb"), "downloaded file missing: " .. path)
        local size = handle:seek("end")
        handle:close()
        assert(size == item.files[1].size, "size " .. size .. " ~= " .. tostring(item.files[1].size))
        assert(not io.open(path .. ".part", "rb"), ".part left behind")
        t.downloaded_path = path
        confirm.ok_callback()
        t.UIManager:close(confirm)
        t.runScheduled(2)
        t.shoot("opened-in-reader")
    end)

    -- Issue 03: Search language.
    -- A button of the topmost dialog that has it.
    local function button(id)
        local dialog = t.findWidget(function(widget)
            local table_widget = widget.button_table or widget.buttontable
            return table_widget and table_widget.getButtonById and table_widget:getButtonById(id)
        end)
        assert(dialog, "no button " .. id)
        return (dialog.button_table or dialog.buttontable):getButtonById(id), dialog
    end
    local function inputDialog()
        return t.findWidget(function(widget) return widget.getInputText end)
    end

    t.step("Arabic is the first-run Search language", function()
        assert(plugin:getPreferences():get("search_language") == "ara", "default is " .. tostring(plugin:getPreferences():get("search_language")))
        plugin:showSearch("الإِمَام")
        t.shoot("search-dialog-language")
    end)

    t.step("picking a language keeps the typed text", function()
        local dialog = inputDialog()
        button("picker_1").callback()
        t.shoot("language-chooser")
        button("choice_eng").callback()
        local reopened = inputDialog()
        assert(reopened ~= dialog, "dialog was not reopened")
        assert(reopened:getInputText() == "الإِمَام", "typed text lost: " .. tostring(reopened:getInputText()))
        assert(plugin:getPreferences():get("search_language") == "eng", "language not saved")
        t.shoot("search-dialog-english")
    end)

    t.step("the Search language persists", function()
        local Settings = dofile(t.plugin_dir .. "/iarchive/adapters/settings.lua")
        assert(Settings.open():get("search_language") == "eng", "not written to the settings file")
        t.UIManager:close(inputDialog())
    end)

    t.step("Arabic search with diacritics finds hamza spellings", function()
        plugin:getSettings():set("search_language", "ara")
        plugin:closeScreens()
        plugin:search("الإِمَامُ الطبري")
        assert(plugin.results_menu, "no results")
        t.shoot("results-arabic-normalized")
    end)

    -- Issue 04: format filter, sort, endless paging.
    t.step("format and sort pickers keep the text and persist", function()
        plugin:closeScreens()
        plugin:getSettings():set("search_language", "eng")
        plugin:showSearch("pride prejudice")
        button("picker_2").callback()
        button("choice_PDF").callback()
        button("picker_3").callback()
        t.shoot("sort-chooser")
        button("choice_downloads").callback()
        assert(inputDialog():getInputText() == "pride prejudice", "typed text lost")
        local Settings = dofile(t.plugin_dir .. "/iarchive/adapters/settings.lua")
        assert(Settings.open():get("search_format") == "PDF", "format not saved")
        assert(Settings.open():get("search_sort") == "downloads", "sort not saved")
        t.shoot("search-dialog-filters")
        t.UIManager:close(inputDialog())
    end)

    t.step("results per page is settable", function()
        plugin:getSettings():set("per_page", 5)
        local item = plugin:getSettingsItems()[3]
        assert(item.text_func():find("Results per page: 5", 1, true), item.text_func())
    end)

    t.step("filtered, sorted search", function()
        plugin:search("pride prejudice")
        local menu = assert(plugin.results_menu, "no results")
        t.runScheduled(0)
        t.shoot("results-pdf-by-downloads")
        assert(#menu.item_table >= 5, "first page missing")
    end)

    t.step("turning to the last loaded page appends the next page", function()
        local menu = plugin.results_menu
        local before = #menu.item_table
        menu:onGotoPage(menu.page_num)
        assert(#menu.item_table > before, "nothing appended: " .. before .. " -> " .. #menu.item_table)
        local loaded = #menu.item_table
        local page = menu.page
        assert(menu.page < menu.page_num, "no next page after loading")
        menu:onNextPage()
        assert(menu.page == page + 1, "did not move on")
        assert(menu.page < menu.page_num or not menu.has_more, "landed on a last page with more to load")
        t.shoot("results-paged")
    end)

    t.step("a failed page fetch leaves the list usable", function()
        local menu = plugin.results_menu
        local real_load = menu.load_page
        menu.load_page = function() return nil, "The connection timed out." end
        menu:onGotoPage(menu.page_num)
        local count = #menu.item_table
        t.shoot("results-load-failed")
        t.closeTop()
        menu.load_page = real_load
        menu:onGotoPage(1)
        assert(#menu.item_table == count, "list changed")
        assert(menu.page == 1, "cannot turn pages")
    end)

    -- Issue 05: reliable downloads.
    local function exists(path)
        local handle = io.open(path, "rb")
        if handle then handle:close() end
        return handle ~= nil
    end
    local function textBox(pattern)
        return function(widget) return widget.text and widget.text:find(pattern) and widget end
    end
    local big_item = assert(plugin:getCatalog():getItem("bensaoud_gmail_20180817_1654"))

    t.step("an existing file asks before overwriting", function()
        plugin:closeScreens()
        local epub = big_item.files[1]
        local path = plugin:getLibrary():targetPath(big_item, epub, plugin:getPreferences():get("download_folder"))
        plugin:download(big_item, epub)
        local done = assert(t.waitFor(textBox("Open it now"), 180), "first download did not finish")
        t.UIManager:close(done)
        plugin:download(big_item, epub)
        local confirm = assert(t.waitFor(textBox("already exists"), 5), "no overwrite prompt")
        t.shoot("overwrite-confirm")
        t.UIManager:close(confirm)
        confirm.ok_callback()
        done = assert(t.waitFor(textBox("Open it now"), 180), "overwrite download did not finish")
        t.UIManager:close(done)
        assert(exists(path), "file missing after overwrite")
    end)

    t.step("cancelling a download stops it and deletes the .part file", function()
        local big = big_item.files[#big_item.files]
        local path = plugin:getLibrary():targetPath(big_item, big, plugin:getPreferences():get("download_folder"))
        plugin:download(big_item, big)
        local progress = assert(t.waitFor(function(widget) return widget.reportProgress and widget end, 5))
        -- The first bytes can take a few seconds (redirect, time to first byte).
        local lfs = require("libs/libkoreader-lfs")
        t.waitFor(function() return (lfs.attributes(path .. ".part", "size") or 0) > 100000 end, 30)
        t.waitFor(function() return progress.progress_bar.percentage > 0 end, 5)
        assert(exists(path .. ".part"), "no .part while downloading")
        assert(progress.progress_bar.percentage > 0, "progress bar did not move")
        t.shoot("download-in-progress")
        progress:onDismiss()
        local ask = assert(t.waitFor(textBox("Cancel this download"), 5), "no cancel confirmation")
        t.shoot("cancel-confirm")
        ask.cancel_callback()
        t.waitFor(function() return false end, 3)
        assert(not exists(path .. ".part"), ".part left after cancel")
        assert(not exists(path), "target written after cancel")
        assert(not t.findWidget(function(widget) return widget == progress end), "progress dialog still shown")
    end)

    t.step("a failed download deletes the .part file and offers Retry", function()
        local missing = {
            name = "no-such-file.pdf", ext = "pdf", size = 1000, label = "PDF",
            url = "https://archive.org/download/bensaoud_gmail_20180817_1654/no-such-file.pdf",
        }
        local item = { id = "x", title = "Failure test" }
        local path = plugin:getLibrary():targetPath(item, missing, plugin:getPreferences():get("download_folder"))
        plugin:download(item, missing)
        local failed = assert(t.waitFor(textBox("Download failed"), 60), "no failure message")
        t.shoot("download-failed")
        assert(failed.ok_text == "Retry", "no Retry button")
        assert(not exists(path .. ".part"), ".part left after failure")
        assert(not exists(path), "target written after failure")
        t.UIManager:close(failed)
        failed.ok_callback()
        failed = assert(t.waitFor(textBox("Download failed"), 60), "retry did not run")
        t.UIManager:close(failed)
    end)

    -- Issue 06: Download history.
    t.step("every successful download is recorded, newest first", function()
        local list = plugin:getLibrary():list()
        assert(#list == 2, "expected 2 entries, got " .. #list)
        assert(list[1].format == "EPUB" and list[2].format == "PDF", "wrong order")
        assert(list[1].exists and list[2].exists, "files should exist")
    end)

    t.step("history screen", function()
        plugin:closeScreens()
        plugin:showHistory()
        assert(plugin.history_menu, "no history menu")
        t.shoot("history")
    end)

    t.step("a missing file is offered for download again", function()
        local entry = plugin:getLibrary():list()[1]
        os.remove(entry.path)
        plugin.history_menu:refresh()
        t.shoot("history-missing")
        plugin.history_menu:onMenuSelect(plugin.history_menu.item_table[1])
        local ask = assert(t.waitFor(textBox("no longer on the device"), 5), "no re-download offer")
        t.shoot("history-redownload")
        t.UIManager:close(ask)
        ask.ok_callback()
        local done = assert(t.waitFor(textBox("Open it now"), 180), "re-download did not finish")
        t.UIManager:close(done)
        assert(exists(entry.path), "file not downloaded again")
        assert(plugin:getLibrary():list()[1].exists, "entry still flagged missing")
    end)

    t.step("tapping an entry opens the book", function()
        local opened
        local real_open = plugin.openBook
        plugin.openBook = function(_, path) opened = path end
        plugin.history_menu:onMenuSelect(plugin.history_menu.item_table[2])
        plugin.openBook = real_open
        assert(opened == plugin:getLibrary():list()[2].path, "did not open " .. tostring(opened))
    end)

    t.step("history persists in the plugin's settings file", function()
        local Settings = dofile(t.plugin_dir .. "/iarchive/adapters/settings.lua")
        local stored = Settings.open():get("history")
        assert(type(stored) == "table" and #stored == 2, "history not in settings file")
    end)

    t.step("removing an entry", function()
        local first = plugin:getLibrary():list()[1]
        plugin.history_menu:onMenuHold(plugin.history_menu.item_table[1])
        t.shoot("history-hold")
        button("remove").callback()
        local list = plugin:getLibrary():list()
        assert(#list == 1 and list[1].path ~= first.path, "entry not removed")
        assert(exists(first.path), "removing from history must keep the file")
    end)

    t.step("clearing history", function()
        plugin.history_menu:onLeftButtonTap()
        button("clear").callback()
        local ask = assert(t.waitFor(textBox("Clear the whole"), 5), "no clear confirmation")
        t.UIManager:close(ask)
        ask.ok_callback()
        assert(#plugin:getLibrary():list() == 0, "history not cleared")
        t.shoot("history-cleared")
    end)

    -- Issue 07: settings.
    t.step("settings menu shows the defaults", function()
        local items = plugin:getSettingsItems()
        assert(items[1].text_func():find("Archive", 1, true), items[1].text_func())
        assert(items[2].text_func() == "Preferred format: EPUB > PDF > DjVu > MOBI > FB2 > CBZ > TXT", items[2].text_func())
    end)

    t.step("Preferred format order drives the details screen", function()
        plugin:getSettings():set("preferred_formats", { "PDF", "EPUB" })
        assert(plugin:getPreferences():get("preferred_formats")[1] == "PDF" and #plugin:getPreferences():get("preferred_formats") == 7, "order not read back")
        plugin:closeScreens()
        plugin:showItem({ id = "bensaoud_gmail_20180817_1654" })
        t.shoot("details-pdf-first")
        local first = plugin.details_view.button_table:getButtonById("file_1").text
        assert(first:find("\u{2002}PDF"), "first File is " .. first)
        t.closeTop()
    end)

    t.step("Preferred format chooser", function()
        plugin:getSettingsItems()[2].callback()
        local chooser = t.topWidget()
        assert(chooser.item_table and chooser.item_table[1].format == "PDF", "chooser not showing the saved order")
        t.shoot("preferred-format-chooser")
        t.closeTop()
    end)

    t.step("download folder setting is used and created when needed", function()
        local folder = t.work_dir .. "/chosen/books"
        plugin:getSettings():set("download_folder", folder)
        assert(plugin:getPreferences():get("download_folder") == folder)
        local item = assert(plugin:getCatalog():getItem("d2007me_gmail_20170913"))
        plugin:download(item, item.files[1])
        local done = assert(t.waitFor(textBox("Open it now"), 180), "download did not finish")
        t.UIManager:close(done)
        assert(exists(plugin:getLibrary():targetPath(item, item.files[1], folder)), "not saved in the chosen folder")
        t.shoot("settings")
    end)

    t.step("settings persist in the plugin's settings file", function()
        local Settings = dofile(t.plugin_dir .. "/iarchive/adapters/settings.lua")
        local stored = Settings.open()
        assert(stored:get("download_folder") == t.work_dir .. "/chosen/books")
        assert(stored:get("preferred_formats")[1] == "PDF")
        plugin:getSettings():set("download_folder", nil)
        assert(plugin:getPreferences():get("download_folder"):find("/home/Archive$"), plugin:getPreferences():get("download_folder"))
    end)
end