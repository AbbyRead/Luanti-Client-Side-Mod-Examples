local KEYWORDS = {
    "alert",
    "help",
    "admin",
    "fell",
    "rune",
    "rare",
    "found"
}

local NOTIFICATION_DURATION = 5.0

local hud_id = nil
local remaining_time = 0

local function has_keyword(message)
    local lower_msg = string.lower(message)
    for _, keyword in ipairs(KEYWORDS) do
        if string.find(lower_msg, string.lower(keyword), 1, true) then
            return true
        end
    end
    return false
end

local function set_hud_text(text)
    if not core.localplayer then
        return
    end
    if not hud_id then
        hud_id = core.localplayer:hud_add({
            type = "text",
            position = {x = 0.5, y = 0.15},
            text = text,
            number = 0xFFFFFF
        })
    else
        core.localplayer:hud_change(hud_id, "text", text)
    end
end

core.register_on_receiving_chat_message(function(message)
    if has_keyword(message) then
        remaining_time = NOTIFICATION_DURATION
        set_hud_text("Chat Alert: " .. message)
    end
end)

core.register_globalstep(function(dtime)
    if remaining_time > 0 then
        remaining_time = remaining_time - dtime
        if remaining_time <= 0 then
            remaining_time = 0
            set_hud_text("")
        end
    end
end)