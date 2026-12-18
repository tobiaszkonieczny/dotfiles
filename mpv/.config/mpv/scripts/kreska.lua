-- Sends the current video frame to kreska. Default key: k
local mp = require "mp"
local utils = require "mp.utils"

local function binary()
    local override = os.getenv("KRESKA_BIN")
    if override then return override end
    local path = utils.join_path(os.getenv("HOME"), ".cargo/bin/kreska")
    return utils.file_info(path) and path or "kreska"
end

local function send_frame()
    local dir = utils.join_path(os.getenv("XDG_RUNTIME_DIR") or "/tmp", "kreska-frames")
    mp.command_native({ name = "subprocess", args = { "mkdir", "-p", dir }, playback_only = false })

    local title = (mp.get_property("filename/no-ext") or "frame"):gsub("[^%w%._ %-]", "")
    local millis = math.floor((mp.get_property_number("time-pos") or 0) * 1000)
    local time = string.format("%02d-%02d-%06.3f",
        math.floor(millis / 3600000), math.floor(millis / 60000) % 60, (millis % 60000) / 1000)
    local file = utils.join_path(dir, title .. "_" .. time .. ".png")

    -- "video" grabs the frame at source resolution, without subtitles or OSD
    local ok, err = mp.commandv("screenshot-to-file", file, "video")
    if not ok then
        mp.osd_message("kreska: screenshot failed: " .. tostring(err))
        return
    end

    mp.set_property_bool("pause", true)
    mp.command_native({
        name = "subprocess",
        args = { binary(), file },
        playback_only = false,
        detach = true,
    })
    mp.osd_message("kreska: frame sent")
end

mp.add_key_binding("k", "kreska-send-frame", send_frame)
