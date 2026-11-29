local function get_minimap()
    local restrictions = core.get_csm_restrictions()
    if restrictions and restrictions.load_client_mods then return nil, "Client mods are restricted by the server." end

    local minimap = core.ui and core.ui.minimap
    if not minimap then return nil, "Minimap is unavailable (disabled in client settings)." end

    return minimap, nil
end

local function parse_int_in_range(raw, min_val, max_val)
    if not raw or not raw:match("^%-?%d+$") then return nil end
    local num = tonumber(raw)
    if not num or num < min_val or num > max_val then return nil end
    return num
end

core.register_chatcommand("map", {
    params = "show | hide | toggle | mode <0-6> | shape <0|1> | info",
    description = "Manage local minimap display",
    func = function(param)
        local args = (param or ""):match("^%s*(.-)%s*$"):split(" ", false, -1, false)
        local subcmd = args[1]

        if subcmd == "" then return false, "Usage: .map <show|hide|toggle|mode <0-6>|shape <0|1>|info>" end

        local minimap, err = get_minimap()
        if not minimap then return false, err end

        if subcmd == "show" then
            -- Server policy may still keep the minimap hidden even when show() is called.
            minimap:show()
            return true, "Minimap shown (if permitted by server)."
        elseif subcmd == "hide" then
            minimap:hide()
            return true, "Minimap hidden."
        elseif subcmd == "toggle" then
            -- Current visibility state is not exposed by the Minimap API; toggling via mode/state is unsupported.
            return false, "Toggle is not supported by the minimap API; use .map show or .map hide."
        elseif subcmd == "mode" then
            local mode = parse_int_in_range(args[2], 0, 6)
            if not mode then return false, "Invalid mode. Expected an integer from 0 to 6." end
            minimap:set_mode(mode)
            return true, "Minimap mode set to " .. tostring(mode) .. " (if permitted by server)."
        elseif subcmd == "shape" then
            local shape = parse_int_in_range(args[2], 0, 1)
            if not shape then return false, "Invalid shape. Expected 0 (square) or 1 (round)." end
            minimap:set_shape(shape)
            return true, "Minimap shape set to " .. tostring(shape) .. " (if permitted by server)."
        elseif subcmd == "info" then
            local mode = minimap:get_mode()
            local shape = minimap:get_shape()
            return true, "Mode: " .. tostring(mode) .. ", Shape: " .. tostring(shape)
        end

        return false, "Unknown subcommand '" .. subcmd .. "'."
    end,
})
