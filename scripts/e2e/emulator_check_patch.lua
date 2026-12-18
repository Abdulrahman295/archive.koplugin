-- Late userpatch used by scripts/e2e/emulator_check.sh: once the file manager is
-- up, checks the Internet Archive plugin was loaded by KOReader itself, sits
-- in the Search menu and answers its gesture action, saves screenshots, then
-- quits KOReader.
local Device = require("device")
local Event = require("ui/event")
local UIManager = require("ui/uimanager")

local out_dir = os.getenv("ARCHIVE_CHECK_DIR")
local results = {}
local function check(name, ok, detail)
    table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail and (": " .. tostring(detail)) or ""))
end
local function shoot(name)
    UIManager:forceRePaint()
    Device.screen:shot(out_dir .. "/" .. name .. ".png")
end
local function finish()
    local handle = io.open(out_dir .. "/result.txt", "w")
    handle:write(table.concat(results, "\n") .. "\n")
    handle:close()
    UIManager:quit()
end

UIManager:scheduleIn(3, function()
    local ok, err = pcall(function()
        local fm = require("apps/filemanager/filemanager").instance
        check("file manager started", fm ~= nil)
        -- Dismiss first-run notices, so events reach the file manager.
        for i = #UIManager._window_stack, 1, -1 do
            local widget = UIManager._window_stack[i].widget
            if widget ~= fm then UIManager:close(widget) end
        end
        UIManager:forceRePaint()
        local plugin = fm.archive
        check("plugin loaded by KOReader's PluginLoader", plugin ~= nil)

        -- Find the main-menu tab and position of the plugin's entry.
        fm.menu:onShowMenu()
        local menu_container = fm.menu.menu_container
        local touch_menu = menu_container and menu_container[1]
        local found_tab, found_text
        for tab_index, tab in ipairs(touch_menu and touch_menu.tab_item_table or {}) do
            for _, item in ipairs(tab) do
                if item.text == "Internet Archive" then
                    found_tab = tab_index
                    found_text = tab.icon
                end
            end
        end
        check("'Internet Archive' entry in the Search menu", found_text == "appbar.search", found_text)
        if found_tab then
            touch_menu:switchMenuTab(found_tab)
            -- Go to the page with the entry.
            local index = 1
            for i, entry in ipairs(touch_menu.item_table) do
                if entry.text == "Internet Archive" then index = i end
            end
            for _ = 2, math.ceil(index / touch_menu.perpage) do
                touch_menu:onNextPage()
            end
            shoot("search-menu")
            -- Into the plugin's own menu, then its Settings.
            local entry
            for _, candidate in ipairs(touch_menu.item_table) do
                if candidate.text == "Internet Archive" then entry = candidate end
            end
            touch_menu:onMenuSelect(entry)
            shoot("plugin-menu")
            for _, candidate in ipairs(touch_menu.item_table) do
                if candidate.text == "Settings" then entry = candidate end
            end
            touch_menu:onMenuSelect(entry)
            check("Settings submenu lists 3 settings", #touch_menu.item_table == 3, #touch_menu.item_table)
            shoot("settings-menu")
        end
        fm.menu:onCloseFileManagerMenu()

        -- The gesture action sends this event.
        UIManager:sendEvent(Event:new("ArchiveSearch"))
        UIManager:forceRePaint()
        local stack = UIManager._window_stack
        local dialog_shown = false
        for _, window in ipairs(stack) do
            if window.widget.getInputText then dialog_shown = true end
        end
        check("gesture action opens the search dialog", dialog_shown)
        shoot("gesture-search")
    end)
    if not ok then check("check script", false, err) end
    finish()
end)
