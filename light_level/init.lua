local UPDATE_INTERVAL = 0.2
local elapsed = 0
local hud_id = nil

local function get_head_node_pos(player)
    local pos = player:get_pos()
    -- Approximate eye/head height above feet and snap to node coordinates
    return {
        x = math.floor(pos.x + 0.5),
        y = math.floor(pos.y + 1.5 + 0.5),
        z = math.floor(pos.z + 0.5),
    }
end

local function format_light_text(light)
    if light == nil then
        return "Light: Unknown"
    end
    return "Light: " .. tostring(light) .. "/15"
end

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    if elapsed < UPDATE_INTERVAL then
        return
    end
    elapsed = elapsed % UPDATE_INTERVAL

    local player = core.localplayer
    if not player then
        return
    end

    local pos = get_head_node_pos(player)
    local light = core.get_node_light(pos, nil)
    local text = format_light_text(light)

    if hud_id == nil then
        hud_id = player:hud_add({
            type = "text",
            position = {x = 0.5, y = 0.15},
            text = text,
            number = 0xFFFFFF
        })
    else
        player:hud_change(hud_id, "text", text)
    end
end)