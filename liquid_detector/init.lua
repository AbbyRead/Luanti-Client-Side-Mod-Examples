local update_interval = 0.2
local elapsed = 0
local hud_id
local hud_attempted = false

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    if elapsed < update_interval then
        return
    end
    elapsed = 0

    -- Respect the server's client-mod loading restriction.
    if core.get_csm_restrictions().load_client_mods then
        return
    end

    local player = core.localplayer
    if not player then
        return
    end

    local text = player:is_in_liquid_stable()
        and "In liquid"
        or "Not in liquid"

    if not hud_attempted then
        hud_attempted = true
        hud_id = player:hud_add({
            type = "text",
            position = {x = 0, y = 0},
            alignment = {x = 1, y = 1},
            offset = {x = 8, y = 8},
            text = text,
            number = 0xFFFFFF,
        })
    elseif hud_id then
        player:hud_change(hud_id, "text", text)
    end
end)