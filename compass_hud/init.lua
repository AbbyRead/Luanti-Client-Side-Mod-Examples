-- Configurable HUD screen position (normalized 0.0 to 1.0).
local HUD_POS = {x = 0.5, y = 0.05}
local HUD_ALIGNMENT = {x = 0, y = 0}
local HUD_OFFSET = {x = 0, y = 0}

local UPDATE_INTERVAL = 0.05
local DIRECTIONS = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"}

local elapsed = 0
local hud_id = nil

local function yaw_to_compass(yaw)
    -- Luanti yaw 0 faces +Z (South) and increases counter-clockwise;
    -- convert to clockwise degrees from North (0 = N, 90 = E, 180 = S, 270 = W).
    local heading = (180 - math.deg(yaw)) % 360
    local idx = math.floor(((heading + 22.5) % 360) / 45) + 1
    return DIRECTIONS[idx], math.floor(heading + 0.5) % 360
end

local function update_hud(text)
    local player = core.localplayer
    if not player then
        return
    end

    if hud_id == nil then
        hud_id = player:hud_add({
            type = "text",
            position = HUD_POS,
            alignment = HUD_ALIGNMENT,
            offset = HUD_OFFSET,
            text = text,
            number = 0xFFFFFF
        })
    elseif hud_id ~= nil then
        player:hud_change(hud_id, "text", text)
    end
end

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    if elapsed < UPDATE_INTERVAL then
        return
    end
    elapsed = elapsed % UPDATE_INTERVAL

    if not core.camera or not core.localplayer then
        return
    end

    local dir, deg = yaw_to_compass(core.camera:get_look_horizontal())
    update_hud(string.format("%s (%d deg)", dir, deg))
end)