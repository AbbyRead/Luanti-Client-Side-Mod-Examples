local storage = core.get_mod_storage()
local KEY_POS = "saved_pos"

local DEBUG = false

local function debug_log(msg)
    if DEBUG then core.log("action", "[pos_bookmark debug] " .. msg) end
end

local function load_pos()
    local raw = storage:get_string(KEY_POS)
    if raw == "" then return nil end
    return core.string_to_pos(raw)
end

local function save_pos(pos)
    storage:set_string(KEY_POS, core.pos_to_string(pos))
end

local function clear_pos()
    storage:set_string(KEY_POS, "")
end

local function distance_3d(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    local horiz = math.hypot(dx, dz)
    return math.hypot(horiz, dy)
end

local function format_restrictions(tbl)
    if type(tbl) ~= "table" then return "none" end
    local parts = {}
    for k, v in pairs(tbl) do
        parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
    end
    table.sort(parts)
    return #parts > 0 and table.concat(parts, ", ") or "none"
end

debug_log(
    "mod="
        .. tostring(core.get_current_modname())
        .. " restrictions={"
        .. format_restrictions(core.get_csm_restrictions())
        .. "}"
)

core.register_chatcommand("pos", {
    params = "save | show | clear",
    description = "Manage a persistent position bookmark",
    func = function(param)
        debug_log(".pos invoked with param=" .. tostring(param))
        local subcmd = param:match("^%s*(%S*)%s*$")

        if subcmd == "save" then
            local player = core.localplayer
            if not player then
                debug_log("save failed: core.localplayer is nil")
                return false, "Player is not available."
            end
            local pos = player:get_pos()
            if not pos then
                debug_log("save failed: player:get_pos() is nil")
                return false, "Player position is not available."
            end
            save_pos(pos)
            debug_log("saved pos=" .. core.pos_to_string(pos))
            return true, "Saved position: " .. core.pos_to_string(pos, 1)
        end

        if subcmd == "show" then
            local saved = load_pos()
            if not saved then
                debug_log("show: no saved position")
                return true, "No saved position."
            end
            local player = core.localplayer
            if not player then
                debug_log("show: core.localplayer is nil")
                return true, "Saved position: " .. core.pos_to_string(saved, 1) .. " (current position unavailable)"
            end
            local cur = player:get_pos()
            if not cur then
                debug_log("show: player:get_pos() is nil")
                return true, "Saved position: " .. core.pos_to_string(saved, 1) .. " (current position unavailable)"
            end
            local dist = distance_3d(saved, cur)
            debug_log(
                "show: saved="
                    .. core.pos_to_string(saved)
                    .. " cur="
                    .. core.pos_to_string(cur)
                    .. " dist="
                    .. tostring(dist)
            )
            return true, string.format("Saved position: %s | Distance: %.1f", core.pos_to_string(saved, 1), dist)
        end

        if subcmd == "clear" then
            clear_pos()
            debug_log("cleared saved position")
            return true, "Cleared saved position."
        end

        debug_log("invalid subcmd=" .. tostring(subcmd))
        return false, "Usage: .pos <save|show|clear>"
    end,
})

core.register_on_mods_loaded(function()
    local cmd_def = core.registered_chatcommands and core.registered_chatcommands["pos"]
    debug_log("on_mods_loaded: pos registered=" .. tostring(cmd_def ~= nil))
end)

core.register_on_chatcommand(function(command, params)
    if command == "pos" then debug_log("on_chatcommand caught command=pos params=" .. tostring(params)) end
    return false
end)
