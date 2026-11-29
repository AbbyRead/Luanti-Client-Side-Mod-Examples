local restrictions = core.get_csm_restrictions()
if restrictions and restrictions.load_client_mods then return end

local jump_count = 0
local prev_jump = false
local hud_id = nil

local function format_hud_text()
    return "Jumps: " .. tostring(jump_count)
end

local function update_hud(player)
    if not player then return end
    if not hud_id then
        hud_id = player:hud_add({
            hud_elem_type = "text",
            position = { x = 0.85, y = 0.85 },
            text = format_hud_text(),
            number = 0xFFFFFF,
            alignment = { x = 1, y = 0 },
        })
    else
        player:hud_change(hud_id, "text", format_hud_text())
    end
end

core.register_globalstep(function(_dtime)
    local player = core.localplayer
    if not player then
        prev_jump = false
        return
    end

    update_hud(player)

    local control = player:get_control()
    if not control then return end

    -- Edge trigger so holding jump does not increment on every client step.
    local jump_down = control.jump == true
    if jump_down and not prev_jump then
        jump_count = jump_count + 1
        update_hud(player)
    end
    prev_jump = jump_down
end)

core.register_chatcommand("jumps", {
    params = "reset",
    description = "Reset the current session jump counter",
    func = function(param)
        if param == "reset" then
            jump_count = 0
            update_hud(core.localplayer)
            return true, "Jump counter reset."
        end
        return false, "Usage: .jumps reset"
    end,
})
