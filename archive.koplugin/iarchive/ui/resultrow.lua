--[[--
One row of the results list, three lines:

    Book title (bold, one line, "…" when longer)
    [person] Publisher/Author: name        (lighter)
    [download] Downloads: 1,234            (lighter)

Missing values show as "-". A book with an Arabic title gets Arabic labels
and the whole row reads right to left, like its title.
]]

local BD = require("ui/bidi")
local Blitbuffer = require("ffi/blitbuffer")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local LeftContainer = require("ui/widget/container/leftcontainer")
local RightContainer = require("ui/widget/container/rightcontainer")
local LineWidget = require("ui/widget/linewidget")
local Size = require("ui/size")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local util = require("util")
local _ = require("gettext")
local T = require("ffi/util").template

local Display = require("iarchive/ui/display")

local ResultRow = InputContainer:extend{
    entry = nil,  -- menu entry, with archive_item
    menu = nil,
    layout = nil, -- from ResultRow.layout()
}

local function lineHeight(face)
    return math.floor((1 + TextBoxWidget.line_height) * face.size + 0.5)
end

--- Fonts and sizes shared by every row of a menu of the given width.
function ResultRow.layout(width)
    local layout = {
        title_face = Font:getFace("smallinfofont", 20),
        detail_face = Font:getFace("smallinfofont", 16),
        h_padding = Size.padding.fullscreen,
        v_padding = Size.padding.default,
    }
    layout.inner_width = width - 2 * layout.h_padding
    layout.title_height = lineHeight(layout.title_face)
    layout.detail_height = lineHeight(layout.detail_face)
    layout.row_height = 2 * layout.v_padding + layout.title_height + 2 * layout.detail_height + Size.line.thin
    return layout
end

--- The three lines of a row, as text, and whether the row reads right to
-- left (its title is Arabic).
function ResultRow.lines(item)
    local title = util.htmlEntitiesToUtf8(item.title or item.id)
    local rtl = Display.isArabic(title)
    local labels = rtl and Display.ARABIC_ROW_LABELS
        or { author = _("Publisher/Author: %1"), downloads = _("Downloads: %1") }
    -- Only the first of several creators ("A; B").
    local author = item.creator and item.creator:match("^%s*([^;]-)%s*$") or nil
    if author == "" then author = nil end
    return {
        title,
        Display.withIcon(Display.ICON.author, T(labels.author, BD.auto(Display.orUnknown(author)))),
        Display.withIcon(Display.ICON.downloads, T(labels.downloads, Display.count(item.downloads))),
    }, rtl
end

function ResultRow:init()
    local layout = self.layout
    local lines, rtl = ResultRow.lines(self.entry.archive_item)
    local title = TextBoxWidget:new{
        text = lines[1],
        face = layout.title_face,
        bold = true,
        width = layout.inner_width,
        height = layout.title_height,
        height_overflow_show_ellipsis = true,
        para_direction_rtl = rtl,
    }
    -- Each line sits at the start side of the row: left, or right for RTL.
    -- (allow_mirroring = false: the book decides, not the UI language.)
    local Side = rtl and RightContainer or LeftContainer
    local function detail(text)
        return Side:new{
            dimen = Geom:new{ w = layout.inner_width, h = layout.detail_height },
            allow_mirroring = false,
            TextWidget:new{
                text = text,
                face = layout.detail_face,
                fgcolor = Blitbuffer.COLOR_DARK_GRAY,
                max_width = layout.inner_width,
                para_direction_rtl = rtl,
            },
        }
    end

    local content_height = self.dimen.h - Size.line.thin
    self[1] = VerticalGroup:new{
        align = "left",
        FrameContainer:new{
            bordersize = 0,
            padding = 0,
            padding_left = layout.h_padding,
            padding_right = layout.h_padding,
            LeftContainer:new{
                dimen = Geom:new{ w = layout.inner_width, h = content_height },
                VerticalGroup:new{
                    align = "left",
                    title,
                    detail(lines[2]),
                    detail(lines[3]),
                },
            },
        },
        LineWidget:new{
            dimen = Geom:new{ w = layout.inner_width + 2 * layout.h_padding, h = Size.line.thin },
            background = Blitbuffer.COLOR_LIGHT_GRAY,
        },
    }

    self.ges_events = {
        TapSelect = { GestureRange:new{ ges = "tap", range = self.dimen } },
        HoldSelect = { GestureRange:new{ ges = "hold", range = self.dimen } },
    }
end

function ResultRow:onTapSelect()
    self.menu:onMenuSelect(self.entry)
    return true
end

function ResultRow:onHoldSelect()
    self.menu:onMenuHold(self.entry)
    return true
end

return ResultRow
