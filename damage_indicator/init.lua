local DISPLAY_DURATION = 1.5
local MESSAGE = "Damage taken!"

local remaining = 0
local hud_id = nil

local function set_hud_text(text)
    local player = core.localplayer
    if not player then return end

    -- Create the HUD element once, then update its text in place
    if not hud_id then
        hud_id = player:hud_add({
            type = "text",
            position = { x = 0.5, y = 0.35 },
            offset = { x = 0, y = 0 },
            text = text,
            number = 0xFF3333,
            alignment = { x = 0, y = 0 },
        })
    else
        player:hud_change(hud_id, "text", text)
    end
end

core.register_on_damage_taken(function(hp)
    remaining = DISPLAY_DURATION
    set_hud_text(MESSAGE)
end)

core.register_globalstep(function(dtime)
    if remaining <= 0 then return end

    remaining = remaining - dtime
    if remaining <= 0 then
        remaining = 0
        set_hud_text("")
    end
end)
