local storage = core.get_mod_storage()
local RECORD_KEY = "highest_y"

local has_record = storage:get_string(RECORD_KEY) ~= ""
local highest_y = has_record and storage:get_float(RECORD_KEY) or nil

local hud_id = nil

local function format_hud_text(current_y, best_y)
    local cur_str = tostring(math.floor(current_y))
    local best_str = best_y and tostring(math.floor(best_y)) or "none"
    return "Altitude Y: " .. cur_str .. " | Best Y: " .. best_str
end

local function ensure_hud(player, initial_text)
    if hud_id then return end
    hud_id = player:hud_add({
        hud_elem_type = "text",
        position = { x = 0.10, y = 0.75 },
        offset = { x = 0, y = 0 },
        text = initial_text,
        number = 0xFFFFFF,
        alignment = { x = 1, y = 0 },
    })
end

core.register_globalstep(function(_dtime)
    local player = core.localplayer
    if not player then return end

    local pos = player:get_pos()
    if not pos then return end

    local current_y = pos.y

    if not highest_y or current_y > highest_y then
        highest_y = current_y
        storage:set_float(RECORD_KEY, highest_y)
    end

    local text = format_hud_text(current_y, highest_y)
    if not hud_id then
        ensure_hud(player, text)
    else
        player:hud_change(hud_id, "text", text)
    end
end)

core.register_chatcommand("alt", {
    params = "reset",
    description = "Reset personal altitude record",
    func = function(param)
        if param == "reset" then
            highest_y = nil
            storage:set_string(RECORD_KEY, "")
            return true, "Altitude record reset."
        end
        return false, "Usage: .alt reset"
    end,
})
