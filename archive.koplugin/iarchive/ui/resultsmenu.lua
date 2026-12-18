--[[--
The results menu: a list of Items from a Catalog search.

Each row has three lines: the title in bold, then the publisher/author and
the download count in a lighter colour; missing values show as "-".
Reaching the last loaded page fetches the next page of results and appends
it.
]]

local InfoMessage = require("ui/widget/infomessage")
local Menu = require("ui/widget/menu")
local UIManager = require("ui/uimanager")
local util = require("util")
local _ = require("gettext")
local N_ = _.ngettext
local T = require("ffi/util").template

local Display = require("iarchive/ui/display")
local ResultRow = require("iarchive/ui/resultrow")

local ResultsMenu = Menu:extend{
    is_borderless = true,
    is_popout = false,
    covers_fullscreen = true,
    title_bar_fm_style = true,
    title_bar_left_icon = "appbar.search", -- a new search
}

function ResultsMenu:onLeftButtonTap()
    if self.on_new_search then self.on_new_search() end
end

--- Plain text of one entry, for Menu's own use (e.g. its search).
function ResultsMenu.entryText(item)
    return util.htmlEntitiesToUtf8(item.title or item.id) .. " — " .. Display.orUnknown(item.creator)
end

function ResultsMenu:init()
    self.row_layout = ResultRow.layout(self.width or require("device").screen:getWidth())
    Menu.init(self)
end

-- As many rows as fit; extra height is shared out.
function ResultsMenu:_recalculateDimen(no_recalculate_dimen)
    Menu._recalculateDimen(self, no_recalculate_dimen)
    local layout = self.row_layout
    local available = self.available_height
    local rows = math.max(1, math.floor(available / layout.row_height))
    if rows ~= self.perpage then
        self.items_per_page = rows
        Menu._recalculateDimen(self, false)
    end
    self.item_dimen.h = math.floor(available / self.perpage)
end

-- Like Menu:updateItems, with our three-line rows instead of Menu's
-- one-paragraph items.
function ResultsMenu:updateItems(select_number, no_recalculate_dimen)
    local old_dimen = self.dimen and self.dimen:copy()
    self.layout = {}
    self.item_group:clear()
    self.page_info:resetLayout()
    self.return_button:resetLayout()
    self.content_group:resetLayout()
    self:_recalculateDimen(no_recalculate_dimen)

    local offset = (self.page - 1) * self.perpage
    for idx = 1, self.perpage do
        local index = offset + idx
        local entry = self.item_table[index]
        if entry == nil then break end
        entry.idx = index
        local row = ResultRow:new{
            entry = entry,
            menu = self,
            layout = self.row_layout,
            dimen = self.item_dimen:copy(),
            show_parent = self.show_parent,
        }
        table.insert(self.item_group, row)
        table.insert(self.layout, { row })
    end

    self:updatePageInfo(select_number)
    self:mergeTitleBarIntoLayout()
    UIManager:setDirty(self.show_parent, function()
        return "ui", old_dimen and old_dimen:combine(self.dimen) or self.dimen
    end)
end

--- Shows the results.
-- @param opts.title       title bar text
-- @param opts.result      the first Catalog search result
-- @param opts.on_select   function(item) when an Item is tapped
-- @param opts.load_page   function(page) -> next Catalog result, or nil, err
-- @param opts.on_new_search function() for the title bar's search icon
function ResultsMenu.showResults(opts)
    local menu = ResultsMenu:new{
        title = opts.title,
        subtitle = ResultsMenu.countText(opts.result.total),
        item_table = ResultsMenu.entriesFor(opts.result.items),
        on_select = opts.on_select,
        load_page = opts.load_page,
        on_new_search = opts.on_new_search,
        loaded_page = 1,
        has_more = opts.result.has_more,
    }
    UIManager:show(menu)
    -- When the first batch fits on one page, it is already the last one.
    UIManager:nextTick(function() menu:loadMoreIfOnLastPage() end)
    return menu
end

--- Fetches and appends the next page of results. Returns true if it did.
-- A failed fetch shows the error and leaves the list as it was, so turning
-- the page again retries.
function ResultsMenu:loadMore()
    if not self.has_more or self.loading or not self.load_page then return false end
    self.loading = true
    local busy = InfoMessage:new{ text = _("Loading more results…") }
    UIManager:show(busy)
    UIManager:forceRePaint()
    local result, err = self.load_page(self.loaded_page + 1)
    UIManager:close(busy)
    self.loading = false
    if not result then
        UIManager:show(InfoMessage:new{ text = err })
        return false
    end
    self.loaded_page = self.loaded_page + 1
    self.has_more = result.has_more
    for _i, entry in ipairs(ResultsMenu.entriesFor(result.items)) do
        table.insert(self.item_table, entry)
    end
    -- -1: keep the reader on the page they are on.
    self:switchItemTable(nil, self.item_table, -1)
    return #result.items > 0
end

-- On the last page, fetch until there is a next page (a small batch may
-- fit on the current page), so the next-page arrow is enabled.
function ResultsMenu:loadMoreIfOnLastPage()
    local fetches = 0
    while self.page >= self.page_num and self.has_more and fetches < 5 do
        if not self:loadMore() then return end
        fetches = fetches + 1
    end
end

function ResultsMenu:onGotoPage(page)
    Menu.onGotoPage(self, page)
    self:loadMoreIfOnLastPage()
    return true
end

-- Menu wraps from the last page to the first; with more results to load,
-- go on to them instead.
function ResultsMenu:onNextPage()
    if self.page >= self.page_num and self.has_more then
        self:loadMoreIfOnLastPage()
        if self.page < self.page_num then
            return self:onGotoPage(self.page + 1)
        end
        return true
    end
    return Menu.onNextPage(self)
end

function ResultsMenu.countText(total)
    return T(N_("1 result", "%1 results", total), Display.count(total))
end

function ResultsMenu.entriesFor(items)
    local entries = {}
    for _i, item in ipairs(items) do
        table.insert(entries, {
            text = ResultsMenu.entryText(item),
            archive_item = item,
        })
    end
    return entries
end

function ResultsMenu:onMenuSelect(entry)
    if entry.archive_item and self.on_select then
        self.on_select(entry.archive_item)
    end
    return true
end

return ResultsMenu
