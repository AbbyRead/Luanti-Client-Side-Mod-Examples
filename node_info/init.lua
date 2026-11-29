local RAY_DISTANCE = 8.0
local UPDATE_INTERVAL = 0.1
local NO_NODE_TEXT = "No node targeted"

local elapsed = 0.0
local hud_id = nil

local function format_hud_text(node_name, pos)
    if not node_name or not pos then return NO_NODE_TEXT end
    return node_name .. " (" .. pos.x .. ", " .. pos.y .. ", " .. pos.z .. ")"
end

local function ensure_hud(player)
    if hud_id ~= nil then return true end
    hud_id = player:hud_add({
        type = "text",
        position = { x = 0.5, y = 0.65 },
        text = NO_NODE_TEXT,
        number = 0xFFFFFF,
        alignment = { x = 0, y = 0 },
    })
    return hud_id ~= nil
end

local function update_hud(player, text)
    if not ensure_hud(player) then return end
    player:hud_change(hud_id, "text", text)
end

local function get_pointed_node()
    local camera = core.camera
    if not camera then return nil, nil end

    local start_pos = camera:get_pos()
    local look_dir = camera:get_look_dir()
    local end_pos = {
        x = start_pos.x + look_dir.x * RAY_DISTANCE,
        y = start_pos.y + look_dir.y * RAY_DISTANCE,
        z = start_pos.z + look_dir.z * RAY_DISTANCE,
    }

    local ray = core.raycast(start_pos, end_pos, false, true)
    for pointed in ray do
        if pointed.type == "node" and pointed.under then
            local pos = {
                x = math.floor(pointed.under.x + 0.5),
                y = math.floor(pointed.under.y + 0.5),
                z = math.floor(pointed.under.z + 0.5),
            }
            local node = core.get_node_or_nil(pos)
            if node then return node.name, pos end
            return nil, nil
        end
    end

    return nil, nil
end

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    if elapsed < UPDATE_INTERVAL then return end
    elapsed = elapsed % UPDATE_INTERVAL

    local player = core.localplayer
    if not player then return end

    local node_name, pos = get_pointed_node()
    update_hud(player, format_hud_text(node_name, pos))
end)
