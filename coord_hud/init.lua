-- Coordinate HUD for Luanti 5.18.0
-- All settings below can be changed to customize the HUD.

local HUD_POSITION = { x = 0.0, y = 0.0 }
local HUD_OFFSET = { x = 100, y = 100 }
local HUD_ALIGNMENT = { x = 0.5, y = 20 }
local HUD_COLOR = 0xFFFFFF

local UPDATE_INTERVAL = 0.2       -- Approximately 5 updates per second
local HUD_RETRY_INTERVAL = 2.0    -- Retry failed HUD creation every 2 seconds

-- Internal state
local hud_id = nil
local hud_owner = nil
local update_timer = 0
local retry_timer = HUD_RETRY_INTERVAL
local warned_add_failure = false
local warned_api_failure = false
local restriction_active = false

local function log_warning(message)
    if type(core.log) == "function" then
        pcall(core.log, "warning", "[coordinate_hud] " .. message)
    end
end

-- Read the server-provided CSM restriction flags safely.
local function get_csm_restrictions()
    if type(core.get_csm_restrictions) ~= "function" then
        return nil
    end

    local ok, restrictions = pcall(core.get_csm_restrictions)

    if ok and type(restrictions) == "table" then
        return restrictions
    end

    return nil
end

local function is_valid_number(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

-- Round a coordinate to the nearest whole number.
local function round_coordinate(value)
    return math.floor(value + 0.5)
end

local function format_coordinates(pos)
    if type(pos) ~= "table" and type(pos) ~= "userdata" then
        return nil
    end

    if not is_valid_number(pos.x)
        or not is_valid_number(pos.y)
        or not is_valid_number(pos.z) then
        return nil
    end

    return string.format(
        "X: %.0f  Y: %.0f  Z: %.0f",
        round_coordinate(pos.x),
        round_coordinate(pos.y),
        round_coordinate(pos.z)
    )
end

-- Create the HUD element once and retain its ID.
local function create_hud(player, text)
    if type(player.hud_add) ~= "function" then
        return false
    end

    local definition = {
        hud_elem_type = "text",
        position = {
            x = HUD_POSITION.x,
            y = HUD_POSITION.y
        },
        offset = {
            x = HUD_OFFSET.x,
            y = HUD_OFFSET.y
        },
        alignment = {
            x = HUD_ALIGNMENT.x,
            y = HUD_ALIGNMENT.y
        },
        text = text,
        number = HUD_COLOR
    }

    local ok, id = pcall(function()
        return player:hud_add(definition)
    end)

    if ok and type(id) == "number" then
        hud_id = id
        return true
    end

    if not warned_add_failure then
        log_warning("Unable to create the coordinate HUD.")
        warned_add_failure = true
    end

    return false
end

-- Update the existing HUD element instead of creating another one.
local function update_hud(player, text)
    if not hud_id then
        if retry_timer < HUD_RETRY_INTERVAL then
            return
        end

        retry_timer = 0
        create_hud(player, text)
        return
    end

    if type(player.hud_change) ~= "function" then
        hud_id = nil
        return
    end

    local ok, result = pcall(function()
        return player:hud_change(hud_id, "text", text)
    end)

    if not ok or not result then
        -- The old HUD ID may no longer be valid. Recreate it on a later update.
        hud_id = nil
        retry_timer = HUD_RETRY_INTERVAL
    end
end

local function remove_hud()
    local player = core.localplayer

    if hud_id and player and type(player.hud_remove) == "function" then
        pcall(function()
            player:hud_remove(hud_id)
        end)
    end

    hud_id = nil
    hud_owner = nil
end

-- Register the recurring client update callback at mod load time.
core.register_globalstep(function(dtime)
    update_timer = update_timer + dtime
    retry_timer = retry_timer + dtime

    if update_timer < UPDATE_INTERVAL then
        return
    end

    -- Retain the remainder to avoid accumulating timing drift.
    update_timer = update_timer % UPDATE_INTERVAL

    -- Restriction bit 0x01 corresponds to load_client_mods.
    local restrictions = get_csm_restrictions()

    if restrictions and restrictions.load_client_mods then
        if not restriction_active then
            log_warning(
                "Client-mod loading is restricted by the server. "
                .. "The coordinate HUD is disabled."
            )
            restriction_active = true
        end

        remove_hud()
        return
    end

    if restriction_active then
        restriction_active = false
        retry_timer = HUD_RETRY_INTERVAL
    end

    -- The local player may not exist during startup or transitions.
    local player = core.localplayer

    if not player then
        return
    end

    if type(player.get_pos) ~= "function" then
        return
    end

    -- A new player reference may require a new HUD element.
    if hud_owner ~= player then
        hud_owner = player
        hud_id = nil
        retry_timer = HUD_RETRY_INTERVAL
    end

    local ok, pos = pcall(function()
        return player:get_pos()
    end)

    if not ok then
        return
    end

    local coordinate_text = format_coordinates(pos)

    if not coordinate_text then
        return
    end

    update_hud(player, coordinate_text)
end)