local DEFAULT_THRESHOLD = 2

local function get_threshold()
    local raw = core.settings and core.settings:get("low_breath_threshold")
    local num = tonumber(raw)
    if num then return num end
    return DEFAULT_THRESHOLD
end

local restrictions = core.get_csm_restrictions()
if restrictions.load_client_mods then return end

local hud_id = nil
local warning_armed = true

local function set_warning_visible(player, visible, breath)
    if visible then
        local msg = "Low breath warning: " .. tostring(breath)
        if hud_id == nil then
            hud_id = player:hud_add({
                type = "text",
                position = { x = 0.5, y = 0.2 },
                text = msg,
                number = 0xFF4444,
            })
        else
            player:hud_change(hud_id, "text", msg)
        end
    elseif hud_id ~= nil then
        player:hud_change(hud_id, "text", "")
    end
end

core.register_globalstep(function(dtime)
    local player = core.localplayer
    if not player then
        hud_id = nil
        warning_armed = true
        return
    end

    local breath = player:get_breath()
    if type(breath) ~= "number" then return end

    local threshold = get_threshold()
    if breath <= threshold then
        if warning_armed then
            warning_armed = false
            set_warning_visible(player, true, breath)
        end
    else
        if not warning_armed then
            warning_armed = true
            set_warning_visible(player, false, breath)
        end
    end
end)
