-- Scenario for scripts/e2e/ui_smoke.sh that takes the README screenshots
-- (run `make screenshots`). It walks the main features against the live
-- Internet Archive, one screenshot per feature.

return function(t)
    local plugin = t.plugin
    local prefs = plugin:getPreferences()
    local UIManager = t.UIManager

    local function inputDialog()
        return t.findWidget(function(widget) return widget.getInputText end)
    end
    local function withText(pattern)
        return function(widget) return widget.text and widget.text:find(pattern) and widget end
    end

    t.step("search dialog", function()
        plugin:showSearch("الإمام الطبري")
        t.shoot("search-dialog")
    end)

    t.step("language picker", function()
        local dialog = assert(inputDialog(), "no search dialog")
        dialog.button_table:getButtonById("picker_1").callback()
        t.shoot("language-picker")
        UIManager:close(t.topWidget())
        UIManager:forceRePaint()
    end)

    t.step("Arabic results", function()
        prefs:set("search_language", "ara")
        plugin:search("الإمام الطبري")
        assert(plugin.results_menu, "no results")
        t.shoot("results-arabic")
    end)

    t.step("English results", function()
        plugin:closeScreens()
        prefs:set("search_language", "eng")
        plugin:search("pride and prejudice")
        assert(plugin.results_menu, "no results")
        t.shoot("results-english")
    end)

    t.step("Arabic details", function()
        plugin:showItem({ id = "bensaoud_gmail_20180817_1654" })
        assert(plugin.details_view, "no details")
        t.shoot("details-arabic")
        plugin.details_view:onClose()
    end)

    local item = assert(plugin:getCatalog():getItem("prideprejudice00aust",
        { preferred = prefs:get("preferred_formats") }))

    t.step("English details", function()
        plugin:showItem({ id = item.id })
        assert(plugin.details_view, "no details")
        t.shoot("details-english")
    end)

    t.step("download progress and completion", function()
        plugin:download(item, item.files[1])
        local progress = assert(t.waitFor(function(widget) return widget.reportProgress and widget end, 10),
            "no progress dialog")
        t.waitFor(function() return progress.progress_bar.percentage > 0.3 end, 60)
        t.shoot("download-progress")
        local confirm = assert(t.waitFor(withText("Open it now"), 120), "no open-it-now prompt")
        t.shoot("download-complete")
        UIManager:close(confirm)
        t.downloaded_path = plugin:getLibrary():list()[1].path
    end)

    t.step("download history", function()
        plugin:closeScreens()
        plugin:showHistory()
        assert(plugin.history_menu, "no history")
        -- The emulator has a keyboard; hide the key hints touch devices lack.
        plugin.history_menu.is_enable_shortcut = false
        plugin.history_menu:updateItems()
        t.shoot("download-history")
    end)

    t.step("book opened in the reader", function()
        plugin:openBook(t.downloaded_path)
        t.runScheduled(2)
        -- Close KOReader's own first-run notices over the book.
        local ReaderUI = require("apps/reader/readerui")
        while t.topWidget() and t.topWidget() ~= ReaderUI.instance do
            UIManager:close(t.topWidget())
        end
        t.shoot("reader")
    end)
end
