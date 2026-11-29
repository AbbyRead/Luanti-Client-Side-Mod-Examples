local storage = core.get_mod_storage()

local stats = {
    total = 0,
    nodes = {},
}

local function load_stats()
    local raw = storage:get_string("stats")
    if raw and raw ~= "" then
        local decoded = core.deserialize(raw)
        if type(decoded) == "table" then
            stats.total = tonumber(decoded.total) or 0
            if type(decoded.nodes) == "table" then stats.nodes = decoded.nodes end
        end
    end
end

local function save_stats()
    storage:set_string("stats", core.serialize(stats))
end

local dirty_count = 0

local function record_dig(pos, node)
    if not node or not node.name then return end
    stats.total = stats.total + 1
    stats.nodes[node.name] = (stats.nodes[node.name] or 0) + 1
    dirty_count = dirty_count + 1
    -- Batch writes to avoid serializing and writing storage on every single dig.
    if dirty_count >= 25 then
        dirty_count = 0
        save_stats()
    end
end

local function format_mined_report()
    local entries = {}
    for name, count in pairs(stats.nodes) do
        table.insert(entries, { name = name, count = count })
    end

    table.sort(entries, function(a, b)
        if a.count == b.count then return a.name < b.name end
        return a.count > b.count
    end)

    local lines = { "Total nodes dug: " .. tostring(stats.total) }
    local limit = math.min(5, #entries)
    if limit == 0 then
        table.insert(lines, "No nodes recorded yet.")
    else
        table.insert(lines, "Top dug nodes:")
        for i = 1, limit do
            table.insert(lines, "  " .. entries[i].name .. ": " .. tostring(entries[i].count))
        end
    end

    return table.concat(lines, "\n")
end

load_stats()

core.register_on_dignode(function(pos, node)
    record_dig(pos, node)
end)

core.register_on_shutdown(function()
    if dirty_count > 0 then
        dirty_count = 0
        save_stats()
    end
end)

core.register_chatcommand("mined", {
    params = "",
    description = "Display total nodes dug and top 5 most dug node types",
    func = function()
        return true, format_mined_report()
    end,
})
