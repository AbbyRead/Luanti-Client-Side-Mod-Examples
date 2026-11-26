local FALL_THRESHOLD = tonumber(core.settings:get("fall_detector_threshold")) or -8
local hud_id = nil

local function set_warning(player, text)
    if text then
        if not hud_id then
            hud_id = player:hud_add({
                hud_elem_type = "text",
                position = {x = 0.5, y = 0.35},
                text = text,
                number = 0xFF3333
            })
        else
            player:hud_change(hud_id, "text", text)
        end
    elseif hud_id then
        player:hud_change(hud_id, "text", "")
    end
end

core.register_globalstep(function(dtime)
    local restrictions = core.get_csm_restrictions()
    if restrictions and restrictions.load_client_mods then
        return
    end

    local player = core.localplayer
    if not player then
        return
    end

    local vel = player:get_velocity()
    if vel and vel.y < FALL_THRESHOLD then
        set_warning(player, string.format("Fall warning: %.1f nodes/s", vel.y))
    else
        set_warning(player, nil)
    end
end)