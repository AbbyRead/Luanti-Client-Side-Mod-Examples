local HUD_POSITION = {x = 0.1, y = 0.85}
local HUD_OFFSET = {x = 0, y = 0}
local HUD_ALIGNMENT = {x = 1, y = -1}
local HUD_COLOR = 0xFFFFFF
local UPDATE_INTERVAL = 0.2

local hud_id = nil
local elapsed = 0

local function format_speed(vel)
    local speed = math.hypot(vel.x, vel.z)
    local rounded = math.floor(speed * 10 + 0.5) / 10
    return string.format("%.1f n/s", rounded)
end

local function ensure_hud(player)
    if hud_id ~= nil then
        return true
    end
    -- HUD definition schema is referenced in lua_api.md
    hud_id = player:hud_add({
        type = "text",
        position = HUD_POSITION,
        offset = HUD_OFFSET,
        alignment = HUD_ALIGNMENT,
        text = "0.0 n/s",
        number = HUD_COLOR,
    })
    return hud_id ~= nil
end

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    if elapsed < UPDATE_INTERVAL then
        return
    end
    elapsed = elapsed % UPDATE_INTERVAL

    local player = core.localplayer
    if player == nil then
        hud_id = nil
        return
    end

    if not ensure_hud(player) then
        return
    end

    local vel = player:get_velocity()
    if vel == nil then
        return
    end

    player:hud_change(hud_id, "text", format_speed(vel))
end)