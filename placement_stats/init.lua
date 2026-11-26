local storage = core.get_mod_storage()
local state = {
    total = 0,
    by_node = {},
}

local function load_stats()
    local raw = storage:get_string("placement_stats")
    if raw == "" then
        return
    end
    local decoded = core.deserialize(raw)
    if type(decoded) == "table" then
        if type(decoded.total) == "number" then
            state.total = decoded.total
        end
        if type(decoded.by_node) == "table" then
            state.by_node = decoded.by_node
        end
    end
end

local function save_stats()
    storage:set_string("placement_stats", core.serialize(state))
end

load_stats()

core.register_on_placenode(function(pointed_thing, node)
    if not node or not node.name then
        return
    end
    state.total = state.total + 1
    state.by_node[node.name] = (state.by_node[node.name] or 0) + 1
    -- Save every 10 placements and on shutdown to balance persistence and storage writes.
    if state.total % 10 == 0 then
        save_stats()
    end
end)

core.register_on_shutdown(function()
    save_stats()
end)

core.register_chatcommand("placed", {
    params = "",
    description = "Display node placement statistics",
    func = function()
        local entries = {}
        for name, count in pairs(state.by_node) do
            table.insert(entries, { name = name, count = count })
        end
        table.sort(entries, function(a, b)
            if a.count == b.count then
                return a.name < b.name
            end
            return a.count > b.count
        end)

        local lines = { "Total nodes placed: " .. tostring(state.total) }
        local limit = math.min(5, #entries)
        for i = 1, limit do
            table.insert(lines, tostring(i) .. ". " .. entries[i].name .. ": " .. tostring(entries[i].count))
        end
        return true, table.concat(lines, "\n")
    end,
})