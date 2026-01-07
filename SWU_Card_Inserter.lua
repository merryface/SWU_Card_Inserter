--[[
SWU Card Inserter for DaVinci Resolve (FREE) — Insert cards for ALL markers (V3)
-------------------------------------------------------------------------------

Marker format
-------------
Marker NAME must be:
    <setCode> <cardNumber>
Example:
    sor 82

Behaviour
---------
- Scans ALL timeline markers.
- For valid markers, downloads (if needed), imports, and inserts the card at that marker position on V3.
- Skips insertion if there is already ANY clip spanning that marker frame on V3.

No masking / no cropping
-----------------------
All image processing has been removed. This script inserts the raw card JPG.

Cache directory
---------------
macOS:   /Library/Application Support/Blackmagic Design/DaVinci Resolve/SWU_Cards_Cache
Windows: %APPDATA%\Blackmagic Design\DaVinci Resolve\SWU_Cards_Cache
--]]

---------------------------------------------------------------------------
-- Constants
---------------------------------------------------------------------------

local CLIP_DURATION_SECONDS = 5.0
local TARGET_VIDEO_TRACK_INDEX = 3 -- V3

-- Placement
local ZOOM_X = 0.55
local ZOOM_Y = 0.55
local PAN_PIXELS = -1700.0
local TILT_PIXELS = 0.0

---------------------------------------------------------------------------
-- Platform helpers
---------------------------------------------------------------------------

local function is_windows()
    return package.config:sub(1, 1) == "\\"
end

local function getenv(name)
    if os.getenv then return os.getenv(name) end
    return nil
end

local function join_path(a, b)
    local sep = is_windows() and "\\" or "/"
    if a:sub(-1) == sep then return a .. b end
    return a .. sep .. b
end

local function get_cache_directory()
    if is_windows() then
        local appdata = getenv("APPDATA")
        if appdata == nil or appdata == "" then
            return "SWU_Cards_Cache"
        end
        return join_path(join_path(join_path(appdata, "Blackmagic Design"), "DaVinci Resolve"), "SWU_Cards_Cache")
    end
    return "/Library/Application Support/Blackmagic Design/DaVinci Resolve/SWU_Cards_Cache"
end

local CACHE_DIR = get_cache_directory()

---------------------------------------------------------------------------
-- Utility
---------------------------------------------------------------------------

local function file_exists(path)
    local f = io.open(path, "rb")
    if f then f:close(); return true end
    return false
end

local function ensure_directory_exists(path)
    if is_windows() then
        os.execute('if not exist "' .. path .. '" mkdir "' .. path .. '"')
    else
        os.execute('mkdir -p "' .. path .. '"')
    end
end

local function split_on_whitespace(value)
    local parts = {}
    for part in tostring(value):gmatch("%S+") do
        table.insert(parts, part)
    end
    return parts
end

local function parse_number_safely(value, default_value)
    if value == nil then return default_value end
    local normalised = tostring(value):gsub(" DF", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local parsed = tonumber(normalised)
    if parsed == nil then return default_value end
    return parsed
end

local function download_url(url, destination)
    local cmd
    if is_windows() then
        cmd =
            'powershell -NoProfile -ExecutionPolicy Bypass -Command ' ..
            '"try { ' ..
                'Invoke-WebRequest -Uri \'' .. url .. '\' -OutFile \'' .. destination .. '\' -UseBasicParsing; ' ..
                'exit 0 ' ..
            '} catch { exit 1 }"'
    else
        cmd =
            'curl -L --silent --show-error --fail "' ..
            url .. '" -o "' .. destination .. '"'
    end

    local ok = os.execute(cmd)
    return ok ~= nil and ok ~= false
end

---------------------------------------------------------------------------
-- Resolve timeline helpers
---------------------------------------------------------------------------

local function get_item_list_in_track_safe(timeline, track_index)
    if type(timeline.GetItemListInTrack) ~= "function" then
        return nil, "timeline:GetItemListInTrack() not available"
    end
    local items = timeline:GetItemListInTrack("video", track_index)
    if items == nil then
        return nil, "timeline:GetItemListInTrack() returned nil"
    end
    return items, "ok"
end

local function any_item_spans_frame(items, record_frame_position)
    for _, item in ipairs(items) do
        if item ~= nil and type(item.GetStart) == "function" and type(item.GetEnd) == "function" then
            local s = tonumber(item:GetStart()) or -1
            local e = tonumber(item:GetEnd()) or -1
            if record_frame_position >= s and record_frame_position <= e then
                return true, s, e
            end
        end
    end
    return false, nil, nil
end

local function get_all_markers_sorted(timeline)
    local markers = timeline:GetMarkers()
    if markers == nil then
        return nil, "timeline:GetMarkers() returned nil"
    end

    local keys = {}
    for key, _ in pairs(markers) do
        local n = tonumber(key)
        if n ~= nil then table.insert(keys, n) end
    end
    table.sort(keys)

    local out = {}
    for _, k in ipairs(keys) do
        local m = markers[k]
        if m ~= nil then
            out[#out + 1] = { key = k, marker = m }
        end
    end
    return out, "ok"
end

local function try_append_clip(media_pool, clip_info)
    local result = media_pool:AppendToTimeline({ clip_info })
    return result ~= nil and result ~= false
end

local function find_item_spanning_frame(items, record_frame_position)
    for _, item in ipairs(items) do
        if item ~= nil and type(item.GetStart) == "function" and type(item.GetEnd) == "function" then
            local s = tonumber(item:GetStart()) or -1
            local e = tonumber(item:GetEnd()) or -1
            if record_frame_position >= s and record_frame_position <= e then
                return item
            end
        end
    end
    return nil
end

local function set_transform_if_possible(item)
    if item == nil then return false end
    if type(item.SetProperty) ~= "function" then return false end

    item:SetProperty("ZoomX", ZOOM_X)
    item:SetProperty("ZoomY", ZOOM_Y)
    item:SetProperty("Pan", PAN_PIXELS)
    item:SetProperty("Tilt", TILT_PIXELS)
    return true
end

---------------------------------------------------------------------------
-- Marker parsing / URL / cache path
---------------------------------------------------------------------------

local function parse_marker_name(marker_name)
    local parts = split_on_whitespace(marker_name)
    if #parts ~= 2 then
        return nil, nil, 'Marker NAME must be "<setCode> <cardNumber>"'
    end

    local set_code = string.lower(parts[1])

    local card_number_text = tostring(parts[2]):gsub("^0+", "")
    if card_number_text == "" then card_number_text = "0" end

    -- basic guard: ensure numeric-ish card number
    if not card_number_text:match("^%d+$") then
        return nil, nil, "Card number must be digits"
    end

    return set_code, card_number_text, "ok"
end

local function build_card_url(set_code, card_number_text)
    return "https://api.swu-db.com/cards/" .. set_code .. "/" .. card_number_text .. "?format=image"
end

local function build_cache_jpg_path(set_code, card_number_text)
    return join_path(CACHE_DIR, set_code .. "_" .. card_number_text .. ".jpg")
end

---------------------------------------------------------------------------
-- Main
---------------------------------------------------------------------------

local function main()
    local resolve_app = nil
    if type(Resolve) == "function" then
        resolve_app = Resolve()
    end
    if resolve_app == nil then
        resolve_app = resolve
    end
    if resolve_app == nil then
        error("Resolve scripting host is not available.")
    end

    local pm = resolve_app:GetProjectManager()
    local project = pm and pm:GetCurrentProject() or nil
    local timeline = project and project:GetCurrentTimeline() or nil
    if project == nil or timeline == nil then
        error("No active project or timeline is open.")
    end

    local media_pool = project:GetMediaPool()
    if media_pool == nil then
        error("Unable to access Media Pool.")
    end

    ensure_directory_exists(CACHE_DIR)

    local markers, marker_status = get_all_markers_sorted(timeline)
    if markers == nil then
        error("Cannot read markers. " .. tostring(marker_status))
    end
    if #markers == 0 then
        error("No markers found on this timeline.")
    end

    local items, items_status = get_item_list_in_track_safe(timeline, TARGET_VIDEO_TRACK_INDEX)
    if items == nil then
        error("Cannot read items in V3. " .. tostring(items_status))
    end

    local fps = parse_number_safely(project:GetSetting("timelineFrameRate"), 24.0)
    local duration_frames = math.floor((CLIP_DURATION_SECONDS * fps) + 0.5)
    local timeline_start_frame = tonumber(timeline:GetStartFrame()) or 0

    -- Caches to avoid repeated work
    local media_pool_item_by_path = {} -- filepath -> mediapoolitem
    local downloaded_paths = {}        -- filepath -> true

    local inserted = 0
    local skipped_existing = 0
    local skipped_bad_marker = 0
    local errors = 0

    for _, entry in ipairs(markers) do
        local marker_key = entry.key
        local marker = entry.marker
        local marker_name = marker and marker.name or ""
        marker_name = tostring(marker_name or "")

        local set_code, card_number_text, parse_status = parse_marker_name(marker_name)
        if set_code == nil then
            skipped_bad_marker = skipped_bad_marker + 1
            goto continue_marker
        end

        local record_frame = timeline_start_frame + marker_key

        -- Skip if anything already spans this marker frame on V3
        local exists = any_item_spans_frame(items, record_frame)
        if exists then
            skipped_existing = skipped_existing + 1
            goto continue_marker
        end

        -- Download if needed
        local jpg_path = build_cache_jpg_path(set_code, card_number_text)
        if not file_exists(jpg_path) then
            local url = build_card_url(set_code, card_number_text)
            local ok_dl = download_url(url, jpg_path)
            if not ok_dl or not file_exists(jpg_path) then
                print("ERROR: download failed: " .. url)
                errors = errors + 1
                goto continue_marker
            end
        end
        downloaded_paths[jpg_path] = true

        -- Import if needed (per filepath)
        local mpi = media_pool_item_by_path[jpg_path]
        if mpi == nil then
            local imported = media_pool:ImportMedia({ jpg_path })
            if imported == nil or #imported == 0 then
                print("ERROR: import failed: " .. jpg_path)
                errors = errors + 1
                goto continue_marker
            end
            mpi = imported[1]
            media_pool_item_by_path[jpg_path] = mpi
        end

        -- Insert
        local clip_info = {
            mediaPoolItem = mpi,
            startFrame = 0,
            endFrame = duration_frames,
            mediaType = 1,
            trackIndex = TARGET_VIDEO_TRACK_INDEX,
            recordFrame = record_frame,
        }

        if not try_append_clip(media_pool, clip_info) then
            print("ERROR: insert failed at frame " .. tostring(record_frame) .. " (marker '" .. marker_name .. "'). Is V3 unlocked?")
            errors = errors + 1
            goto continue_marker
        end

        -- Refresh items list so subsequent markers see newly inserted clips
        items, _ = get_item_list_in_track_safe(timeline, TARGET_VIDEO_TRACK_INDEX)

        -- Apply transform to the inserted item (best effort)
        local inserted_item = find_item_spanning_frame(items, record_frame)
        set_transform_if_possible(inserted_item)

        inserted = inserted + 1
        print("Inserted: " .. string.upper(set_code) .. " " .. card_number_text .. " | frame=" .. tostring(record_frame))

        ::continue_marker::
    end

    print("----")
    print("Markers scanned: " .. tostring(#markers))
    print("Inserted: " .. tostring(inserted))
    print("Skipped (already clip on V3 at marker): " .. tostring(skipped_existing))
    print("Skipped (bad marker name): " .. tostring(skipped_bad_marker))
    print("Errors: " .. tostring(errors))
    print("Cache dir: " .. CACHE_DIR)
end

main()
