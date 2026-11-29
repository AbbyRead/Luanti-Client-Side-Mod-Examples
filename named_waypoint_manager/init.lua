local storage = core.get_mod_storage()
local waypoints = {}

local function load_waypoints()
    local raw = storage and storage:get_string("waypoints") or ""
    if raw == "" then
        waypoints = {}
        return
    end
    local data = core.deserialize(raw)
    if type(data) == "table" then
        waypoints = data
    else
        waypoints = {}
    end
end

local function save_waypoints()
    if not storage then return false end
    storage:set_string("waypoints", core.serialize(waypoints))
    return true
end

local function get_player_pos()
    local player = core.localplayer
    if not player then return nil, "Player is not available yet." end
    local pos = player:get_pos()
    if not pos then return nil, "Current player position is unavailable." end
    return pos, nil
end

local function parse_subcommand(param)
    local trimmed = param:match("^%s*(.-)%s*$")
    if trimmed == "" then return nil, nil end
    local sub, rest = trimmed:match("^(%S+)%s*(.-)$")
    if rest == "" then rest = nil end
    return sub:lower(), rest
end

local function clean_name(raw_name)
    if type(raw_name) ~= "string" then return nil end
    local name = raw_name:match("^%s*(.-)%s*$")
    if not name or name == "" then return nil end
    return name
end

local function format_pos(pos)
    return string.format("(%.1f, %.1f, %.1f)", pos.x, pos.y, pos.z)
end

local restrictions = core.get_csm_restrictions()
if restrictions and restrictions.load_client_mods then
    core.log("warning", "Waypoint mod: load_client_mods restriction is active; features may be limited.")
end

load_waypoints()

core.register_chatcommand("wp", {
    params = "<set|list|delete|goto> [name]",
    description = "Manage persistent client-side waypoints",
    func = function(param)
        if restrictions and restrictions.load_client_mods then
            return false, "Client-side mods are restricted by the server."
        end

        local sub, rest = parse_subcommand(param or "")
        if not sub then return false, "Usage: .wp <set|list|delete|goto> [name]" end

        if sub == "set" then
            local name = clean_name(rest)
            if not name then return false, "Please provide a valid waypoint name." end
            local pos, err = get_player_pos()
            if not pos then return false, err end
            waypoints[name] = { x = pos.x, y = pos.y, z = pos.z }
            if not save_waypoints() then return false, "Failed to save waypoint to mod storage." end
            return true, string.format("Saved waypoint '%s' at %s.", name, format_pos(waypoints[name]))
        end

        if sub == "list" then
            local names = {}
            for name in pairs(waypoints) do
                table.insert(names, name)
            end
            table.sort(names)
            if #names == 0 then return true, "No waypoints saved." end
            local lines = { "Saved waypoints:" }
            for _, name in ipairs(names) do
                local pos = waypoints[name]
                table.insert(lines, string.format("- %s: %s", name, format_pos(pos)))
            end
            return true, table.concat(lines, "\n")
        end

        if sub == "delete" then
            local name = clean_name(rest)
            if not name then return false, "Please provide a waypoint name to delete." end
            if not waypoints[name] then return false, string.format("Waypoint '%s' not found.", name) end
            waypoints[name] = nil
            if not save_waypoints() then return false, "Failed to update mod storage." end
            return true, string.format("Deleted waypoint '%s'.", name)
        end

        if sub == "goto" then
            local name = clean_name(rest)
            if not name then return false, "Please provide a waypoint name." end
            local target = waypoints[name]
            if not target then return false, string.format("Waypoint '%s' not found.", name) end
            local pos, err = get_player_pos()
            if not pos then return false, err end
            local dx = target.x - pos.x
            local dy = target.y - pos.y
            local dz = target.z - pos.z
            local horiz = math.hypot(dx, dz)
            local dist = math.hypot(horiz, dy)
            return true,
                string.format("Waypoint '%s' is %.1f away (dX: %+.1f, dY: %+.1f, dZ: %+.1f).", name, dist, dx, dy, dz)
        end

        return false, "Unknown subcommand. Use: set, list, delete, or goto."
    end,
})
