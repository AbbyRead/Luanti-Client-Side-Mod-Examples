-- Configurable low-health threshold (warning triggers when HP falls below this value).
local HP_THRESHOLD = 5
local WARNING_TEXT = "LOW HEALTH"
local WARNING_COLOR_PRIMARY = 0xFF3333
local WARNING_COLOR_SECONDARY = 0xFFAA00
local UPDATE_INTERVAL = 0.2

local armed = true
local warning_active = false
local elapsed = 0
local blink_toggle = false
local hud_id = nil

local function set_hud_visible(visible)
    local player = core.localplayer
    if not player then return end

    if visible then
        if not hud_id then
            hud_id = player:hud_add({
                type = "text",
                position = { x = 0.5, y = 0.25 },
                offset = { x = 0, y = 0 },
                text = WARNING_TEXT,
                number = WARNING_COLOR_PRIMARY,
                alignment = { x = 0, y = 0 },
            })
        else
            player:hud_change(hud_id, "text", WARNING_TEXT)
            player:hud_change(hud_id, "number", WARNING_COLOR_PRIMARY)
        end
    elseif hud_id then
        player:hud_change(hud_id, "text", "")
    end
end

core.register_on_hp_modification(function(hp)
    if type(hp) ~= "number" then return end

    -- Re-arm only once HP rises above the threshold.
    if hp > HP_THRESHOLD then
        armed = true
        if warning_active then
            warning_active = false
            set_hud_visible(false)
        end
        return
    end

    -- Trigger only when crossing from above the threshold to below it.
    if armed and hp < HP_THRESHOLD then
        armed = false
        warning_active = true
        blink_toggle = false
        set_hud_visible(true)
    end
end)

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime
    if elapsed < UPDATE_INTERVAL then return end
    elapsed = elapsed % UPDATE_INTERVAL

    if not warning_active then return end

    local player = core.localplayer
    if not player or not hud_id then return end

    blink_toggle = not blink_toggle
    local color = blink_toggle and WARNING_COLOR_SECONDARY or WARNING_COLOR_PRIMARY
    player:hud_change(hud_id, "number", color)
end)
