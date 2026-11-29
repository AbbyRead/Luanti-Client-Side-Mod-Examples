-- Luanti 5.18.0 CSM
-- Suppress repeated digging for nodes that neither the selected
-- item nor the standard default hand can dig.
--
-- Allow the first punch on an undiggable node, but suppress
-- subsequent punches while the dig button remains held.

local DEBUG = true
local LOG_EVERY = 60

local warned_node_restriction = false
local warned_item_restriction = false

local last_report_key = nil
local report_count = 0

local blocked_click_handled_this_hold = false

-- Server communication
local CHANNEL_NAME = "undiggable_csm:core_punch"
local punch_channel = core.mod_channel_join(CHANNEL_NAME)

local channel_ready = false
local pending_punches = {}

-- Send queued punch requests when the channel is ready.
local function flush_pending_punches()
    if not channel_ready or not punch_channel:is_writeable() then return end

    for _, pos in ipairs(pending_punches) do
        punch_channel:send_all(string.format("%d,%d,%d", pos.x, pos.y, pos.z))
    end

    pending_punches = {}
end

-- Detect successful channel connection.
core.register_on_modchannel_signal(function(name, signal)
    if name == CHANNEL_NAME and signal == 0 then
        channel_ready = true
        flush_pending_punches()
        log("Server punch channel connected.")
    end
end)

-- Logging

local function log(message)
    if DEBUG then core.log("action", "[UndiggableCSM] " .. message) end
end

-- Safely retrieve a node group value.

local function group_value(groups, name)
    local value = groups[name]

    if type(value) ~= "number" then return 0 end

    return value
end

-- Determine whether a node can be dug with the supplied capabilities.
--
-- Returns:
--   true  = at least one matching digging capability exists
--   false = no matching digging capability exists
--   nil   = capability information unavailable

local function can_dig_with_caps(groups, caps)
    if type(groups) ~= "table" or type(caps) ~= "table" then return nil end

    local groupcaps = caps.groupcaps

    if type(groupcaps) ~= "table" then return nil end

    -- Match Luanti's special dig_immediate handling.
    if groupcaps.dig_immediate == nil then
        local immediate = group_value(groups, "dig_immediate")

        if immediate == 2 or immediate == 3 then return true end
    end

    local node_level = group_value(groups, "level")

    for group_name, cap in pairs(groupcaps) do
        if type(cap) == "table" then
            -- Engine default for ToolGroupCap.maxlevel is 1.
            local max_level = tonumber(cap.maxlevel) or 1

            if max_level >= node_level then
                local rating = group_value(groups, group_name)
                local times = cap.times

                -- The times table is indexed by the exact group rating.
                if type(times) == "table" and times[rating] ~= nil then return true end
            end
        end
    end

    return false
end

-- Report callback decisions and repeated invocations.

local function report_decision(pos, node_name, item_name, held_result, hand_result, ignore, reason)
    if not DEBUG then return end

    local key = string.format("%s@%d,%d,%d/%s", node_name, pos.x, pos.y, pos.z, item_name)

    if key ~= last_report_key then
        last_report_key = key
        report_count = 0
    end

    report_count = report_count + 1

    -- Log the first callback and periodically report repeated calls
    -- when the punch is being suppressed.
    if report_count == 1 or (ignore and report_count % LOG_EVERY == 0) then
        log(
            string.format(
                "on_punchnode #%d: node=%s pos=%d,%d,%d item=%s " .. "held=%s hand(default)=%s -> return %s (%s)",
                report_count,
                node_name,
                pos.x,
                pos.y,
                pos.z,
                item_name,
                tostring(held_result),
                tostring(hand_result),
                tostring(ignore),
                reason
            )
        )
    end
end

-- Initialization diagnostic.

core.register_on_mods_loaded(function()
    local restrictions = core.get_csm_restrictions() or {}

    log(
        "Loaded. read_nodedefs="
            .. tostring(restrictions.read_nodedefs)
            .. ", read_itemdefs="
            .. tostring(restrictions.read_itemdefs)
    )
end)

-- Detect button release and reset the click latch.

core.register_globalstep(function()
    local player = core.localplayer

    if not player then
        blocked_click_handled_this_hold = false
    else
        local controls = player:get_control()

        if not controls or not controls.dig then blocked_click_handled_this_hold = false end
    end

    flush_pending_punches()
end)

-- Main interception callback.

core.register_on_punchnode(function(pos, node)
    -- Validate the callback arguments.
    if not node or type(node.name) ~= "string" then return false end

    -- Check server restrictions.
    local restrictions = core.get_csm_restrictions() or {}

    -- Node definitions are essential for our calculation.
    if restrictions.read_nodedefs then
        if not warned_node_restriction then
            warned_node_restriction = true

            log("Cannot inspect nodes: read_nodedefs is restricted. " .. "Passing punches through.")
        end

        return false
    end

    -- read_itemdefs does not block ItemStack:get_tool_capabilities().
    -- We deliberately do not call core.get_item_def().
    if restrictions.read_itemdefs and not warned_item_restriction then
        warned_item_restriction = true

        log("read_itemdefs is restricted; continuing without " .. "calling core.get_item_def().")
    end

    -- Retrieve the node definition.
    local node_def = core.get_node_def(node.name)

    if not node_def then return false end

    -- Retrieve the local player.
    local player = core.localplayer

    if not player then return false end

    -- Retrieve the selected hotbar item.
    local wielded = player:get_wielded_item()

    if not wielded then return false end

    -- Retrieve the node groups.
    local groups = node_def.groups

    if type(groups) ~= "table" then groups = {} end

    -- Check the selected item's digging capabilities.
    local held_caps = wielded:get_tool_capabilities()

    local held_result = can_dig_with_caps(groups, held_caps)

    -- Check the standard default hand.
    -- Note: this does not retrieve a custom server-side "hand" list.
    local hand = ItemStack("")

    local hand_caps = hand:get_tool_capabilities()

    local hand_result = can_dig_with_caps(groups, hand_caps)

    -- Default behavior: allow the punch.
    local ignore = false

    local reason = "at least one capability matched or data unavailable"

    -- Explicitly non-diggable node definitions.
    if node_def.diggable == false then
        ignore = true
        reason = "node definition has diggable=false"

    -- Neither the selected item nor default hand can dig this node.
    elseif held_result == false and hand_result == false then
        ignore = true
        reason = "neither selected item nor default hand can dig"
    end

    -- Handle undiggable nodes.
    -- Perform the custom action only once per button hold.

    -- Send exactly one server punch request per click.

    if ignore and not blocked_click_handled_this_hold then
        blocked_click_handled_this_hold = true

        -- Only forward the specific Core node.
        if node.name == "sbz_resources:the_core" then
            pending_punches[#pending_punches + 1] = {
                x = pos.x,
                y = pos.y,
                z = pos.z,
            }

            flush_pending_punches()
        end
    end

    -- Report the decision.
    report_decision(pos, node.name, wielded:get_name(), held_result, hand_result, ignore, reason)

    return ignore
end)
