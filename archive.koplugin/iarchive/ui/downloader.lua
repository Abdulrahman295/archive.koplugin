--[[--
Download controller: downloads one File in a subprocess, with a cancellable
progress bar.

The subprocess writes to "<target>.part". The parent polls the size of that
file to move the progress bar, so the UI stays responsive. On success the
partial file is renamed to the target; on failure or cancel it is deleted.

The transfer itself is injected (`opts.fetch`), so this screen does not
depend on the network adapter.
]]

local ProgressbarDialog = require("ui/widget/progressbardialog")
local UIManager = require("ui/uimanager")
local ffiutil = require("ffi/util")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")
local util = require("util")
local _ = require("gettext")

local Downloader = {}

local POLL_SECONDS = 1

local function partialSize(path)
    return lfs.attributes(path, "size") or 0
end

--- Starts a download.
-- @param opts.fetch     function(url, path) -> true | nil, message; runs
--                       in the subprocess and writes the File to path
-- @param opts.url       File URL
-- @param opts.path      target path
-- @param opts.size      expected size in bytes, if known (drives the bar)
-- @param opts.title     shown under "Downloading…"
-- @param opts.on_done   function(path) after the File is in place
-- @param opts.on_error  function(message) after a failure (not on cancel)
-- @param opts.on_cancel function() after the reader cancelled, optional
function Downloader.start(opts)
    local part = opts.path .. ".part"
    local folder = opts.path:match("^(.*)/[^/]*$")
    if folder and folder ~= "" and not util.directoryExists(folder) then
        local ok, err = util.makePath(folder)
        if not ok then
            opts.on_error(_("Could not create the download folder: ") .. tostring(err))
            return
        end
    end
    -- A .part left by an earlier, interrupted run.
    os.remove(part)

    local pid, read_fd = ffiutil.runInSubProcess(function(_pid, write_fd)
        local ok, err = opts.fetch(opts.url, part)
        ffiutil.writeToFD(write_fd, ok and "ok" or ("error:" .. tostring(err)), true)
    end, true)
    if not pid then
        opts.on_error(_("Could not start the download: ") .. tostring(read_fd))
        return
    end

    local size = opts.size and opts.size > 0 and opts.size or nil
    local dialog
    local poll

    local function finish(result)
        UIManager:unschedule(poll)
        -- Closing runs dismiss_callback, which means "cancelled": unset it.
        dialog.dismiss_callback = nil
        dialog:close()
        if result == "ok" then
            local renamed, rename_err = os.rename(part, opts.path)
            if renamed then
                opts.on_done(opts.path)
            else
                os.remove(part)
                opts.on_error(_("Could not save the file: ") .. tostring(rename_err))
            end
        else
            os.remove(part)
            local message = result and result:match("^error:(.*)$")
            opts.on_error(message or _("The download failed."))
        end
    end

    local function cancel()
        UIManager:unschedule(poll)
        ffiutil.terminateSubProcess(pid)
        -- Collect the killed subprocess so it does not linger as a zombie.
        local function collect()
            if ffiutil.isSubProcessDone(pid) then
                if read_fd then ffiutil.readAllFromFD(read_fd) end
                os.remove(part)
                logger.dbg("Archive: collected cancelled download")
            else
                UIManager:scheduleIn(POLL_SECONDS, collect)
            end
        end
        collect()
        os.remove(part)
        if opts.on_cancel then opts.on_cancel() end
    end

    poll = function()
        if ffiutil.isSubProcessDone(pid) then
            local result = read_fd and ffiutil.readAllFromFD(read_fd)
            finish(result)
            return
        end
        if size then
            dialog:reportProgress(math.min(partialSize(part), size))
        end
        UIManager:scheduleIn(POLL_SECONDS, poll)
    end

    dialog = ProgressbarDialog:new{
        title = _("Downloading…"),
        subtitle = opts.title,
        progress_max = size,
        refresh_time_seconds = 2,
        dismissable = true,
        dismiss_text = _("Cancel this download?"),
        dismiss_callback = cancel,
    }
    dialog:show()
    UIManager:scheduleIn(POLL_SECONDS, poll)
end

return Downloader
