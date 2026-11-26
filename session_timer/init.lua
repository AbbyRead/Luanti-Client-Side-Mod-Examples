local restrictions = core.get_csm_restrictions()
if restrictions and restrictions.load_client_mods then
    return
end

local elapsed = 0
local accum = 0
local last_displayed_sec = -1
local hud_id = nil

local function format_hh_mm_ss(total_seconds)
    local sec = math.floor(math.max(0, total_seconds))
    local hours = math.floor(sec / 3600)
    local minutes = math.floor((sec % 3600) / 60)
    local seconds = sec % 60
    return string.format("%02d:%02d:%02d", hours, minutes, seconds)
end

local function update_hud(player, formatted)
    if not hud_id then
        hud_id = player:hud_add({
            hud_elem_type = "text",
            position = {x = 1, y = 0},
            offset = {x = -15, y = 25},
            alignment = {x = -1, y = 1},
            text = "Session: " .. formatted,
            number = 0xFFFFFF,
        })
    elseif sec ~= last_displayed_sec then
        player:hud_change(hud_id, "text", "Session: " .. formatted)
    end
end

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    accum = accum + dtime

    local player = core.localplayer
    if not player then
        return
    end

    -- Throttle HUD updates to roughly once per second.
    if accum >= 1 then
        accum = accum - 1
        local whole_sec = math.floor(elapsed)
        if whole_sec ~= last_displayed_sec then
            last_displayed_sec = whole_sec
            update_hud(player, format_hh_mm_ss(elapsed))
        end
    end
end)

core.register_chatcommand("session", {
    params = "",
    description = "Display current session elapsed time",
    func = function()
        local formatted = format_hh_mm_ss(elapsed)
        core.display_chat_message("Session elapsed time: " .. formatted)
        return true, "Session elapsed time: " .. formatted
    end,
})