local hud_id = nil
local last_sig = nil

local function format_wield_text(stack)
    local player = core.localplayer
    if not player then return "" end

    if not stack or stack:is_empty() then return "Hand (x1)" end

    local name = stack:get_name()
    local count = stack:get_count()
    local def = core.get_item_def(name)
    local label = name

    if type(def) == "table" and type(def.description) == "string" and def.description ~= "" then
        -- Use only the first line of the item description if multiline.
        label = def.description:match("^[^\r\n]+") or name
    end

    return string.format("%s [%s] (x%d)", label, name, count)
end

local function update_hud()
    local player = core.localplayer
    if not player then return end

    local stack = player:get_wielded_item()
    local name = (stack and not stack:is_empty()) and stack:get_name() or ""
    local count = (stack and not stack:is_empty()) and stack:get_count() or 0
    local text = format_wield_text(stack)
    local sig = name .. "\0" .. tostring(count) .. "\0" .. text

    if sig == last_sig and hud_id ~= nil then return end

    last_sig = sig

    if hud_id == nil then
        hud_id = player:hud_add({
            type = "text",
            position = { x = 0.5, y = 0.75 },
            offset = { x = 0, y = 0 },
            text = text,
            alignment = { x = 0, y = 0 },
            scale = { x = 100, y = 100 },
            number = 0xFFFFFF,
        })
    else
        player:hud_change(hud_id, "text", text)
    end
end

core.register_globalstep(function(_dtime)
    update_hud()
end)
