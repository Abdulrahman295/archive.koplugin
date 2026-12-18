--[[--
The details screen, full screen:

    Book title (bold, up to three lines)
    [person …] [calendar …] [globe …]       (light "chips", wrapping)
    [lines] Description
    ┌──────────────────────────────┐
    │ full description, scrollable │
    └──────────────────────────────┘
    [ [download] EPUB · 4.5 MB ]             (one button per File,
    [ [download] PDF (scanned) · 12.0 MB ]    Preferred format first)

Missing values show as "-".
]]

local BD = require("ui/bidi")
local Blitbuffer = require("ffi/blitbuffer")
local ButtonTable = require("ui/widget/buttontable")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local ScrollTextWidget = require("ui/widget/scrolltextwidget")
local Size = require("ui/size")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local util = require("util")
local _ = require("gettext")
local T = require("ffi/util").template
local Screen = Device.screen

local Display = require("iarchive/ui/display")

local DetailsView = InputContainer:extend{
    item = nil,
    on_download = nil, -- function(file)
    on_close = nil,    -- function(), optional
    covers_fullscreen = true,
}

-- "ara, eng" -> "العربية, English"
local function languageNames(tags)
    if not tags then return nil end
    local Languages = require("iarchive/domain/languages")
    local names = {}
    for tag in tags:gmatch("[^,;]+") do
        table.insert(names, Languages.nameForTag(tag:match("^%s*(.-)%s*$")))
    end
    return table.concat(names, ", ")
end

--- The metadata chips' texts: an icon then the value, or "-" when unknown
-- (author, year, language).
function DetailsView.chipTexts(item)
    return {
        Display.withIcon(Display.ICON.author, BD.auto(Display.orUnknown(item.creator))),
        Display.withIcon(Display.ICON.year, Display.orUnknown(item.year)),
        Display.withIcon(Display.ICON.language, BD.auto(Display.orUnknown(languageNames(item.language)))),
    }
end

--- A File's button text, e.g. "[download] EPUB · 4.5 MB".
function DetailsView.fileButtonText(file)
    return Display.withIcon(Display.ICON.downloads,
        T(_("%1 · %2"), file.label, file.size and util.getFriendlySize(file.size) or Display.UNKNOWN))
end

-- Light rounded boxes laid out left to right, wrapping onto new lines.
local function chipsFlow(texts, width)
    local face = Font:getFace("smallinfofont", 15)
    local gap = Size.padding.default
    local h_padding = Size.padding.default
    local border = Size.border.thin
    local rows = VerticalGroup:new{ align = "left" }
    local row, row_width = HorizontalGroup:new{}, 0
    for _i, text in ipairs(texts) do
        local chip = FrameContainer:new{
            bordersize = border,
            color = Blitbuffer.COLOR_GRAY,
            radius = Size.radius.button,
            margin = 0,
            padding = Size.padding.small,
            padding_left = h_padding,
            padding_right = h_padding,
            TextWidget:new{
                text = text,
                face = face,
                fgcolor = Blitbuffer.COLOR_DARK_GRAY,
                max_width = width - 2 * (h_padding + border),
                -- Icon first on every chip, whatever the value's script.
                para_direction_rtl = BD.mirroredUILayout(),
            },
        }
        local chip_width = chip:getSize().w
        if row_width > 0 and row_width + gap + chip_width > width then
            table.insert(rows, row)
            table.insert(rows, VerticalSpan:new{ width = gap })
            row, row_width = HorizontalGroup:new{}, 0
        end
        if row_width > 0 then
            table.insert(row, HorizontalSpan:new{ width = gap })
            row_width = row_width + gap
        end
        table.insert(row, chip)
        row_width = row_width + chip_width
    end
    if row_width > 0 then table.insert(rows, row) end
    return rows
end

function DetailsView:init()
    local item = self.item
    local width, height = Screen:getWidth(), Screen:getHeight()
    self.dimen = Geom:new{ x = 0, y = 0, w = width, h = height }
    local padding = Size.padding.large
    local inner_width = width - 2 * padding
    local gap = Size.padding.large

    local title_bar = TitleBar:new{
        width = width,
        fullscreen = true,
        title = Display.withIcon(Display.ICON.book, _("Book details")),
        with_bottom_line = true,
        close_callback = function() self:onClose() end,
        show_parent = self,
    }

    local title_face = Font:getFace("cfont", 22)
    local title = TextBoxWidget:new{
        text = item.title or item.id,
        face = title_face,
        bold = true,
        width = inner_width,
        height = 3 * math.floor((1 + TextBoxWidget.line_height) * title_face.size + 0.5),
        height_adjust = true,
        height_overflow_show_ellipsis = true,
        auto_para_direction = true,
    }

    self.chip_texts = DetailsView.chipTexts(item)
    local chips = chipsFlow(self.chip_texts, inner_width)

    local label = TextWidget:new{
        text = Display.withIcon(Display.ICON.description, _("Description")),
        face = Font:getFace("smallinfofontbold", 16),
    }

    -- One button per File; two per row when there are many.
    local buttons = {}
    local per_row = #item.files > 4 and 2 or 1
    for index, file in ipairs(item.files) do
        if (index - 1) % per_row == 0 then table.insert(buttons, {}) end
        table.insert(buttons[#buttons], {
            id = "file_" .. index,
            text = DetailsView.fileButtonText(file),
            callback = function() self.on_download(file) end,
        })
    end
    local files_widget
    if #buttons > 0 then
        self.button_table = ButtonTable:new{
            width = inner_width,
            buttons = buttons,
            zero_sep = true,
            show_parent = self,
        }
        files_widget = self.button_table
    else
        files_widget = TextWidget:new{
            text = Display.withIcon(Display.ICON.info, _("No files in a format KOReader can open.")),
            face = Font:getFace("smallinfofont", 16),
            fgcolor = Blitbuffer.COLOR_DARK_GRAY,
            max_width = inner_width,
        }
    end

    -- The description box takes whatever height is left.
    local box_border, box_padding = Size.border.thin, Size.padding.default
    local used = title_bar:getHeight() + gap + title:getSize().h + gap + chips:getSize().h + gap
        + label:getSize().h + Size.padding.small + 2 * (box_border + box_padding) + gap
        + files_widget:getSize().h + gap
    local description_height = math.max(Screen:scaleBySize(60), height - used)
    self.description = ScrollTextWidget:new{
        text = item.description or Display.UNKNOWN,
        face = Font:getFace("cfont", 17),
        width = inner_width - 2 * (box_border + box_padding),
        height = description_height,
        dialog = self,
        auto_para_direction = true,
    }

    self[1] = FrameContainer:new{
        width = width,
        height = height,
        background = Blitbuffer.COLOR_WHITE,
        bordersize = 0,
        padding = 0,
        VerticalGroup:new{
            align = "left",
            title_bar,
            FrameContainer:new{
                bordersize = 0,
                padding = 0,
                padding_left = padding,
                padding_right = padding,
                padding_top = gap,
                VerticalGroup:new{
                    align = "left",
                    title,
                    VerticalSpan:new{ width = gap },
                    chips,
                    VerticalSpan:new{ width = gap },
                    label,
                    VerticalSpan:new{ width = Size.padding.small },
                    FrameContainer:new{
                        bordersize = box_border,
                        color = Blitbuffer.COLOR_GRAY,
                        radius = Size.radius.window,
                        padding = box_padding,
                        margin = 0,
                        self.description,
                    },
                    VerticalSpan:new{ width = gap },
                    files_widget,
                },
            },
        },
    }

    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
end

function DetailsView:onShow()
    UIManager:setDirty(self, "ui")
    return true
end

function DetailsView:onCloseWidget()
    UIManager:setDirty(nil, "ui")
end

function DetailsView:onClose()
    UIManager:close(self)
    if self.on_close then self.on_close() end
    return true
end

--- Shows the details.
-- @param opts.item         the Item from Catalog getItem
-- @param opts.on_download  function(file) when a File's button is tapped
-- @param opts.on_close     function() after the screen closes, optional
function DetailsView.show(opts)
    local view = DetailsView:new{
        item = opts.item,
        on_download = opts.on_download,
        on_close = opts.on_close,
    }
    UIManager:show(view)
    return view
end

return DetailsView
