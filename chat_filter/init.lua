local BLOCKED_SUBSTRINGS = {
    "‼ reminder: If you fall off, use /core to teleport back to the core.",
    "‼ reminder: If lose your Quest Book, use /qb to get it back.",
    "!! If you have any suggestions/bug reports to Skyblock Zero, see /community",
}

local enabled = true

-- Pre-lowercase once at load time so incoming messages only call lower once.
local lower_substrings = {}
for _, sub in ipairs(BLOCKED_SUBSTRINGS) do
    table.insert(lower_substrings, string.lower(sub))
end

core.register_on_receiving_chat_message(function(message)
    if not enabled then return end

    local lower_msg = string.lower(message)
    for _, sub in ipairs(lower_substrings) do
        if string.find(lower_msg, sub, 1, true) then return true end
    end
end)

core.register_chatcommand("chatfilter", {
    params = "[on|off]",
    description = "Enable or disable incoming chat filtering",
    func = function(param)
        if param == "on" then
            enabled = true
            return true, "Chat filter enabled."
        elseif param == "off" then
            enabled = false
            return true, "Chat filter disabled."
        elseif param == "" then
            enabled = not enabled
            if enabled then return true, "Chat filter enabled." end
            return true, "Chat filter disabled."
        end

        return false, "Usage: .chatfilter [on|off]"
    end,
})
