local restrictions = core.get_csm_restrictions()

-- Do not run when the server restricts client-side mods.
if restrictions.load_client_mods then return end

local UPDATE_INTERVAL = 3
local elapsed = UPDATE_INTERVAL
local hud_id

local function get_server_info_text()
    local info = core.get_server_info()
    local address = info.address

    -- An empty address can mean a local server or information not yet available.
    if not address or address == "" then address = "local / pending" end

    local parts = {
        "Server: " .. address,
    }

    if info.ip and info.ip ~= "" then parts[#parts + 1] = "IP: " .. info.ip end

    if info.port and info.port > 0 then
        parts[#parts + 1] = "Port: " .. tostring(info.port)
    else
        parts[#parts + 1] = "Port: pending"
    end

    if info.protocol_version and info.protocol_version > 0 then
        parts[#parts + 1] = "Protocol: " .. tostring(info.protocol_version)
    else
        parts[#parts + 1] = "Protocol: pending"
    end

    return table.concat(parts, " | ")
end

local function update_hud()
    local player = core.localplayer
    if not player then return end

    local text = get_server_info_text()

    if hud_id then
        player:hud_change(hud_id, "text", text)
    else
        hud_id = player:hud_add({
            hud_elem_type = "text",
            position = { x = 0.5, y = 0.1 },
            offset = { x = -80, y = 0 },
            alignment = { x = 0.5, y = -1 },
            scale = { x = 100, y = 100 },
            number = 0xFFFFFF,
            text = text,
        })
    end
end

core.register_globalstep(function(dtime)
    elapsed = elapsed + dtime

    if elapsed < UPDATE_INTERVAL then return end

    elapsed = 0
    update_hud()
end)

core.register_chatcommand("serverinfo", {
    description = "Display server connection information",
    func = function(_param)
        return true, get_server_info_text()
    end,
})
