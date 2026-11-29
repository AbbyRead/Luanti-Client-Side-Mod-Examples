local MIN_DISTANCE = 32
local MAX_WAYPOINTS = 20
local CHECK_INTERVAL = 1.0
local STORAGE_KEY = "waypoint_trail"

local restrictions = core.get_csm_restrictions()
if restrictions.load_client_mods then return end

local storage = core.get_mod_storage()
local min_distance = tonumber(core.settings:get("waypoint_trail_min_distance")) or MIN_DISTANCE
local trail = {}

local function load_trail()
    local raw = storage:get_string(STORAGE_KEY)
    if raw and raw ~= "" then
        local data = core.deserialize(raw)
        if type(data) == "table" then trail = data end
    end
end

local function save_trail()
    storage:set_string(STORAGE_KEY, core.serialize(trail))
end

local function distance_sq(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

local function record_waypoint(pos)
    local rounded = {
        x = math.floor(pos.x + 0.5),
        y = math.floor(pos.y + 0.5),
        z = math.floor(pos.z + 0.5),
    }
    trail[#trail + 1] = rounded
    -- Drop oldest entries to keep only the most recent 20 positions.
    while #trail > MAX_WAYPOINTS do
        table.remove(trail, 1)
    end
    save_trail()
end

local function sample_player()
    local player = core.localplayer
    if player and player:is_touching_ground() then
        local pos = player:get_pos()
        if pos then
            local last = trail[#trail]
            if not last or distance_sq(pos, last) >= (min_distance * min_distance) then record_waypoint(pos) end
        end
    end
    core.after(CHECK_INTERVAL, sample_player)
end

load_trail()
core.after(CHECK_INTERVAL, sample_player)

core.register_on_shutdown(function()
    save_trail()
end)

core.register_chatcommand("trail", {
    params = "list | clear",
    description = "List or clear saved automatic waypoints",
    func = function(param)
        if param == "list" then
            if #trail == 0 then return true, "No waypoints recorded." end
            local lines = {}
            for i, pos in ipairs(trail) do
                lines[#lines + 1] = i .. ": " .. core.pos_to_string(pos)
            end
            return true, table.concat(lines, "\n")
        elseif param == "clear" then
            trail = {}
            save_trail()
            return true, "Waypoint trail cleared."
        end
        return false, "Usage: .trail <list|clear>"
    end,
})
