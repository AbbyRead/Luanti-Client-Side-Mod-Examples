local DEFAULT_RADIUS = 8
local MAX_RADIUS = 12
local MAX_DISPLAY = 5

local function round_pos(pos)
    return {
        x = math.floor(pos.x + 0.5),
        y = math.floor(pos.y + 0.5),
        z = math.floor(pos.z + 0.5),
    }
end

local function distance_sq(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

local function parse_args(param)
    local trimmed = string.trim(param or "")
    if trimmed == "" then return nil, "Usage: .find <node_name> [radius]" end

    local parts = string.split(trimmed, " ", false, 1, false)
    local node_name = parts[1]
    local radius = DEFAULT_RADIUS

    if parts[2] and string.trim(parts[2]) ~= "" then
        local parsed = tonumber(string.trim(parts[2]))
        if not parsed or core.is_nan(parsed) or parsed <= 0 then return nil, "Radius must be a positive number." end
        radius = math.min(math.floor(parsed), MAX_RADIUS)
    end

    return {
        node_name = node_name,
        radius = radius,
    }
end

core.register_chatcommand("find", {
    params = "<node_name> [radius]",
    description = "Find nearby matching nodes within a limited radius (default 8, max 12)",
    func = function(param)
        local restrictions = core.get_csm_restrictions()
        if restrictions.load_client_mods then return false, "Client-side mods are restricted by the server." end
        if restrictions.lookup_nodes then return false, "Node lookup is restricted by the server." end

        local args, err = parse_args(param)
        if not args then return false, err end

        if not restrictions.read_nodedefs and args.node_name ~= "ignore" then
            if not core.get_node_def(args.node_name) then return false, "Unknown node name: " .. args.node_name end
        end

        if not core.localplayer then return false, "Player is not available yet." end

        local player_pos = core.localplayer:get_pos()
        if not player_pos then return false, "Player position is unavailable." end

        local center = round_pos(player_pos)
        local r = args.radius
        local pos1 = { x = center.x - r, y = center.y - r, z = center.z - r }
        local pos2 = { x = center.x + r, y = center.y + r, z = center.z + r }

        local matches = core.find_nodes_in_area(pos1, pos2, args.node_name)
        if not matches or #matches == 0 then
            return true,
                string.format(
                    "No '%s' nodes found within radius %d of %s (loaded/permitted area only).",
                    args.node_name,
                    r,
                    core.pos_to_string(center)
                )
        end

        local entries = {}
        for i = 1, #matches do
            local p = matches[i]
            entries[i] = {
                pos = p,
                d2 = distance_sq(player_pos, p),
            }
        end

        table.sort(entries, function(a, b)
            return a.d2 < b.d2
        end)

        local shown = math.min(#entries, MAX_DISPLAY)
        local lines = {
            string.format(
                "Found %d '%s' node(s) within radius %d (showing nearest %d):",
                #entries,
                args.node_name,
                r,
                shown
            ),
        }

        for i = 1, shown do
            local item = entries[i]
            local dist = math.sqrt(item.d2)
            lines[#lines + 1] = string.format("- %s (distance: %.2f)", core.pos_to_string(item.pos), dist)
        end

        return true, table.concat(lines, "\n")
    end,
})
