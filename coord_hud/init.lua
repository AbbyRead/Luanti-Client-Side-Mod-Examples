local hud_id
local hud_player
local timer = 0

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 0.2 then return end
    timer = 0

    local player = core.localplayer
    if not player then return end

    -- Recreate the HUD if the local player changes.
    if player ~= hud_player then
        hud_player = player
        hud_id = nil
    end

    local pos = player:get_pos()
    if not pos then return end

    local text = ("X: %d  Y: %d  Z: %d"):format(
        math.floor(pos.x + 0.5),
        math.floor(pos.y + 0.5),
        math.floor(pos.z + 0.5)
    )

    if hud_id then
        player:hud_change(hud_id, "text", text)
    else
        hud_id = player:hud_add({
            type = "text",
            position = { x = 0.8, y = 0 },
            offset = { x = 0, y = 8 },
            alignment = { x = 0.8, y = 1 },
            text = text,
            number = 0xFFFFFF,
        })
    end
end)
