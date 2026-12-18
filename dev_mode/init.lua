-- dev_mode: client-side dev helper (startup macros, shortcuts, inspectors).
-- Command prefix is "." (client chat commands). Start with ".dev help".
--
-- Startup runs two command sets, in this order:
--   once   - runs one time per server, then is skipped (".dev rearm" resets)
--   always - runs on every startup
--
-- Toggles are macro-based: the entry "@toggle <a> <b>" runs macro a, then
-- macro b, then a again, and so on (state is kept per server).

local VERSION = "1.2"
local storage = core.get_mod_storage()

local SET_ORDER = { "once", "always" }
local SET_USAGE = "once|always"

local DEFAULT_PROFILE = {
	auto = true,
	delay = 1, -- seconds after the player object appears
	gap = 0.2, -- seconds between queued entries
	once = {
		"/grantme server,give,fly,fast",
		"/dev_platform",
		"/set -n mig_playtest_after false",
		"/giveme mig_playtest:old_gem 3",
		"/giveme mig_playtest:tag_me 2",
		"/giveme mig_playtest:fragile",
		"/giveme sbz_resources:storinator"
	},
	always = {
	},
}

local DEFAULT_MACROS = {
}

local function copy(t)
	if type(t) ~= "table" then
		return t
	end
	local r = {}
	for k, v in pairs(t) do
		r[k] = copy(v)
	end
	return r
end

local function say(msg)
	core.display_chat_message(core.colorize("#9fd7ff", "[dev] ") .. msg)
end

local function trim(s)
	return (s:match("^%s*(.-)%s*$"))
end

local function fmt_pos(p)
	p = vector.round(p)
	return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function parse_num(s, lo, hi)
	local n = tonumber(s)
	if not n or n < lo or n > hi then
		return nil
	end
	return n
end

local function is_set(name)
	for _, s in ipairs(SET_ORDER) do
		if s == name then
			return true
		end
	end
	return false
end

-- Persistent data -----------------------------------------------------------

local data

-- Convert a pre-1.2 on/off set pair into two macros plus a leading @toggle.
local function migrate_toggle(key, p)
	local on, off = p.on, p.off
	p.on, p.off = nil, nil
	if not ((on and #on > 0) or (off and #off > 0)) then
		return
	end
	local base = "toggle_" .. (key:gsub("[^%w_%-]", "_"))
	data.macros[base .. "_on"] = copy(on or {})
	data.macros[base .. "_off"] = copy(off or {})
	if p.always == nil then
		p.always = p.commands
		p.commands = nil
	end
	p.always = p.always or {}
	table.insert(p.always, 1, "@toggle " .. base .. "_on " .. base .. "_off")
end

local function load_data()
	local raw = storage:get_string("data")
	local t = raw ~= "" and core.deserialize(raw, true) or nil
	data = type(t) == "table" and t or {}
	data.profiles = type(data.profiles) == "table" and data.profiles or {}
	data.macros = type(data.macros) == "table" and data.macros or {}
	data.state = type(data.state) == "table" and data.state or {}
	if not data.profiles.default then
		data.profiles.default = copy(DEFAULT_PROFILE)
		for k, v in pairs(DEFAULT_MACROS) do
			if data.macros[k] == nil then
				data.macros[k] = copy(v)
			end
		end
	end
	if type(data.tpcmd) ~= "string" then
		data.tpcmd = "/teleport %s"
	end
	for key, p in pairs(data.profiles) do
		migrate_toggle(key, p)
	end
end

local function save_data()
	storage:set_string("data", core.serialize(data))
end

load_data()
save_data()

local function server_key()
	local ok, info = pcall(core.get_server_info)
	if ok and info and info.address and info.address ~= "" then
		return info.address .. ":" .. tostring(info.port)
	end
	return "singleplayer"
end

-- Per-server run state: once_done (bool), toggles ("a|b" -> true if b is next).
local function state()
	local k = server_key()
	if type(data.state[k]) ~= "table" then
		data.state[k] = {}
	end
	return data.state[k]
end

local function normalize(p)
	-- Migrate the pre-1.1 "commands" field.
	if p.commands ~= nil then
		if p.always == nil then
			p.always = p.commands
		end
		p.commands = nil
	end
	for k, v in pairs(DEFAULT_PROFILE) do
		if p[k] == nil then
			p[k] = copy(v)
		end
	end
	return p
end

-- Profile that runs on this server (server-specific, else default).
local function profile()
	return normalize(data.profiles[server_key()] or data.profiles.default)
end

-- ".dev scope" picks which profile edits apply to.
local scope = "server"

local function scope_label()
	if scope == "default" then
		return "default profile"
	end
	return "profile " .. server_key()
end

local function editable()
	local k = scope == "default" and "default" or server_key()
	if not data.profiles[k] then
		data.profiles[k] = copy(data.profiles.default)
	end
	return normalize(data.profiles[k])
end

-- Command queue -------------------------------------------------------------
-- Entry kinds: plain text (sent as chat), "@wait <s>", "@echo <text>",
-- "@do <macro>", "@toggle <macro a> <macro b>".

local queue, wait_left = {}, 0

-- Return the macro name a toggle runs now, and flip its state.
local function toggle_pick(a, b)
	if not (data.macros[a] and data.macros[b]) then
		say("toggle needs macros '" .. a .. "' and '" .. b .. "'")
		return nil
	end
	local st = state()
	st.toggles = st.toggles or {}
	local k = a .. "|" .. b
	local pick = st.toggles[k] and b or a
	st.toggles[k] = (not st.toggles[k]) or nil
	save_data()
	return pick
end

local function expand(list, depth, out)
	out = out or {}
	for _, c in ipairs(list) do
		local m = c:match("^@do%s+(%S+)$")
		local ta, tb = c:match("^@toggle%s+(%S+)%s+(%S+)$")
		if ta then
			m = toggle_pick(ta, tb)
		end
		if m then
			if depth < 5 and data.macros[m] then
				expand(data.macros[m], depth + 1, out)
			end
		elseif not ta then
			out[#out + 1] = c
		end
	end
	return out
end

local function enqueue(list)
	for _, c in ipairs(expand(list, 0)) do
		queue[#queue + 1] = c
	end
end

-- Queue once (if pending), then always. Return entry count.
local function run_startup()
	local p, st = profile(), state()
	local before = #queue
	if not st.once_done then
		st.once_done = true
		enqueue(p.once)
	end
	enqueue(p.always)
	save_data()
	return #queue - before
end

-- Return seconds to wait before the next entry, or nil for the default gap.
local function run_entry(entry)
	local w = entry:match("^@wait%s+([%d%.]+)$")
	if w then
		return tonumber(w)
	end
	local e = entry:match("^@echo%s+(.+)$")
	if e then
		say(e)
		return nil
	end
	core.send_chat_message(entry)
end

local function split_cmds(str)
	local out = {}
	for part in (str .. " ; "):gmatch("(.-)%s+;%s+") do
		part = trim(part)
		if part ~= "" then
			out[#out + 1] = part
		end
	end
	return out
end

local function list_lines(list)
	if #list == 0 then
		return "(empty)"
	end
	local t = {}
	for i, c in ipairs(list) do
		t[i] = i .. ". " .. c
	end
	return table.concat(t, "\n")
end

-- Session state -------------------------------------------------------------

local last_pos, last_death
local trace = false

-- Subcommands ---------------------------------------------------------------

local subs = {}

subs.help = {
	usage = "",
	help = "show this help",
	func = function()
		local names = {}
		for n in pairs(subs) do
			names[#names + 1] = n
		end
		table.sort(names)
		local lines = { "dev_mode " .. VERSION .. " (chain with ' ; ')" }
		for _, n in ipairs(names) do
			local s = subs[n]
			lines[#lines + 1] = string.format(".dev %s%s - %s", n, s.usage ~= "" and (" " .. s.usage) or "", s.help)
		end
		lines[#lines + 1] = "sets: once (one time), always (every startup)"
		lines[#lines + 1] = "entries: @wait <s>, @echo <text>, @do <macro>, @toggle <macro a> <macro b>"
		lines[#lines + 1] = "shortcuts: .pos .look .back .do <macro>"
		return true, table.concat(lines, "\n")
	end,
}

subs.status = {
	usage = "",
	help = "show profile, set and queue state",
	func = function()
		local p, st = profile(), state()
		local src = data.profiles[server_key()] and "server" or "default"
		local ntg = 0
		for _ in pairs(st.toggles or {}) do
			ntg = ntg + 1
		end
		return true,
			string.format(
				"server %s | profile: %s | edit scope: %s\n"
					.. "auto=%s delay=%ss gap=%ss queued=%d\n"
					.. "once: %s (%d) | always: %d | toggles flipped: %d",
				server_key(),
				src,
				scope,
				tostring(p.auto),
				p.delay,
				p.gap,
				#queue,
				st.once_done and "done" or "pending",
				#p.once,
				#p.always,
				ntg
			)
	end,
}

subs.info = {
	usage = "",
	help = "show server and player info",
	func = function()
		local lp = core.localplayer
		if not lp then
			return false, "no player yet"
		end
		local ok, si = pcall(core.get_server_info)
		si = ok and si or {}
		local p, v = lp:get_pos(), lp:get_velocity()
		return true,
			string.format(
				"server %s:%s proto=%s\nplayer %s hp=%s\npos %.1f,%.1f,%.1f vel %.1f,%.1f,%.1f",
				tostring(si.address),
				tostring(si.port),
				tostring(si.protocol_version),
				tostring(lp:get_name()),
				tostring(lp:get_hp()),
				p.x,
				p.y,
				p.z,
				v.x,
				v.y,
				v.z
			)
	end,
}

subs.list = {
	usage = "[" .. SET_USAGE .. "]",
	help = "list command sets of the active profile",
	func = function(arg)
		local p = profile()
		if arg ~= "" then
			if not is_set(arg) then
				return false, "usage: .dev list [" .. SET_USAGE .. "]"
			end
			return true, list_lines(p[arg])
		end
		local out = {}
		for _, s in ipairs(SET_ORDER) do
			out[#out + 1] = s .. ":\n" .. list_lines(p[s])
		end
		return true, table.concat(out, "\n")
	end,
}

subs.add = {
	usage = "<" .. SET_USAGE .. "> <cmd> [ ; <cmd> ...]",
	help = "append commands to a set",
	func = function(arg)
		local set, body = arg:match("^(%S+)%s+(.+)$")
		local list = set and is_set(set) and split_cmds(body) or {}
		if #list == 0 then
			return false, "usage: .dev add <" .. SET_USAGE .. "> <cmd> [ ; <cmd> ...]"
		end
		local p = editable()
		for _, c in ipairs(list) do
			p[set][#p[set] + 1] = c
		end
		save_data()
		return true, "added " .. #list .. " to " .. set .. " (" .. scope_label() .. ")"
	end,
}

subs.del = {
	usage = "<" .. SET_USAGE .. "> <n>",
	help = "remove command number n from a set",
	func = function(arg)
		local set, num = arg:match("^(%S+)%s+(%S+)$")
		if not set or not is_set(set) then
			return false, "usage: .dev del <" .. SET_USAGE .. "> <n>"
		end
		local p = editable()
		local n = parse_num(num, 1, #p[set])
		if not n then
			return false, "usage: .dev del " .. set .. " <1.." .. #p[set] .. ">"
		end
		local removed = table.remove(p[set], math.floor(n))
		save_data()
		return true, "removed: " .. removed
	end,
}

subs.clear = {
	usage = "<" .. SET_USAGE .. "|all>",
	help = "remove all commands of a set",
	func = function(arg)
		if arg ~= "all" and not is_set(arg) then
			return false, "usage: .dev clear <" .. SET_USAGE .. "|all>"
		end
		local p = editable()
		for _, s in ipairs(SET_ORDER) do
			if arg == "all" or arg == s then
				p[s] = {}
			end
		end
		save_data()
		return true, "cleared " .. arg .. " (" .. scope_label() .. ")"
	end,
}

subs.delay = {
	usage = "<seconds>",
	help = "set wait after join before startup (0-60)",
	func = function(arg)
		local n = parse_num(arg, 0, 60)
		if not n then
			return false, "usage: .dev delay <0..60>"
		end
		editable().delay = n
		save_data()
		return true, "delay = " .. n
	end,
}

subs.gap = {
	usage = "<seconds>",
	help = "set pause between queued entries (0-30)",
	func = function(arg)
		local n = parse_num(arg, 0, 30)
		if not n then
			return false, "usage: .dev gap <0..30>"
		end
		editable().gap = n
		save_data()
		return true, "gap = " .. n
	end,
}

subs.auto = {
	usage = "on|off",
	help = "toggle running startup sets on join",
	func = function(arg)
		if arg ~= "on" and arg ~= "off" then
			return false, "usage: .dev auto on|off"
		end
		editable().auto = (arg == "on")
		save_data()
		return true, "auto = " .. arg
	end,
}

subs.run = {
	usage = "[" .. SET_USAGE .. "]",
	help = "queue the startup sequence, or force one set",
	func = function(arg)
		if arg == "" then
			return true, "queued " .. run_startup() .. " entries (startup sequence)"
		end
		if not is_set(arg) then
			return false, "usage: .dev run [" .. SET_USAGE .. "]"
		end
		enqueue(profile()[arg])
		return true, "queued set " .. arg
	end,
}

subs.toggle = {
	usage = "<macro a> <macro b>",
	help = "run the next macro of a toggle pair now and flip",
	func = function(arg)
		local a, b = arg:match("^(%S+)%s+(%S+)$")
		if not a then
			return false, "usage: .dev toggle <macro a> <macro b>"
		end
		if not (data.macros[a] and data.macros[b]) then
			return false, "both macros must exist"
		end
		local pick = toggle_pick(a, b)
		enqueue({ "@do " .. pick })
		return true, "queued macro '" .. pick .. "'"
	end,
}

subs.rearm = {
	usage = "",
	help = "re-arm the once set and reset all toggles",
	func = function()
		local st = state()
		st.once_done = nil
		st.toggles = nil
		save_data()
		return true, "once re-armed, toggles reset"
	end,
}

subs.stop = {
	usage = "",
	help = "drop all queued entries",
	func = function()
		local n = #queue
		queue = {}
		return true, "dropped " .. n .. " queued entries"
	end,
}

subs.scope = {
	usage = "server|default",
	help = "choose which profile edits apply to",
	func = function(arg)
		if arg ~= "server" and arg ~= "default" then
			return false, "usage: .dev scope server|default (now: " .. scope .. ")"
		end
		scope = arg
		return true, "editing " .. scope_label()
	end,
}

subs.reset = {
	usage = "",
	help = "delete this server's profile (falls back to default)",
	func = function()
		data.profiles[server_key()] = nil
		save_data()
		return true, "removed profile " .. server_key()
	end,
}

subs.macro = {
	usage = "<name> <cmd> [ ; <cmd> ...]",
	help = "define or replace a macro",
	func = function(arg)
		local name, body = arg:match("^(%S+)%s+(.+)$")
		if not name or not name:match("^[%w_%-]+$") then
			return false, "usage: .dev macro <name> <cmd> [ ; <cmd> ...]"
		end
		data.macros[name] = split_cmds(body)
		save_data()
		return true, "macro '" .. name .. "' = " .. #data.macros[name] .. " entries"
	end,
}

subs.macros = {
	usage = "[name]",
	help = "list macros or show one",
	func = function(arg)
		if arg ~= "" then
			local m = data.macros[arg]
			if not m then
				return false, "no macro '" .. arg .. "'"
			end
			return true, list_lines(m)
		end
		local names = {}
		for n in pairs(data.macros) do
			names[#names + 1] = n
		end
		table.sort(names)
		return true, #names > 0 and table.concat(names, ", ") or "(none)"
	end,
}

subs.unmacro = {
	usage = "<name>",
	help = "delete a macro",
	func = function(arg)
		if not data.macros[arg] then
			return false, "no macro '" .. arg .. "'"
		end
		data.macros[arg] = nil
		save_data()
		return true, "deleted macro '" .. arg .. "'"
	end,
}

subs["do"] = {
	usage = "<name>",
	help = "run a macro",
	func = function(arg)
		local m = data.macros[arg]
		if not m then
			return false, "no macro '" .. arg .. "'"
		end
		enqueue(m)
		return true, "queued macro '" .. arg .. "'"
	end,
}

subs.pos = {
	usage = "",
	help = "show rounded position as x,y,z",
	func = function()
		local lp = core.localplayer
		if not lp then
			return false, "no player yet"
		end
		return true, "pos " .. fmt_pos(lp:get_pos())
	end,
}

subs.look = {
	usage = "",
	help = "show the node you are looking at (20 nodes)",
	func = function()
		if not (core.camera and core.raycast) then
			return false, "camera/raycast unavailable (restricted by server?)"
		end
		local from = core.camera:get_pos()
		local to = vector.add(from, vector.multiply(core.camera:get_look_dir(), 20))
		for pt in core.raycast(from, to, false, false) do
			if pt.type == "node" then
				local n = core.get_node_or_nil(pt.under)
				if not n then
					return true, "node at " .. fmt_pos(pt.under) .. " (unknown: outside lookup range?)"
				end
				return true,
					string.format("%s at %s (param1=%d param2=%d)", n.name, fmt_pos(pt.under), n.param1, n.param2)
			end
		end
		return true, "nothing in range"
	end,
}

subs.punch = {
	usage = "on|off",
	help = "print node info when you punch a node",
	func = function(arg)
		if arg ~= "on" and arg ~= "off" then
			return false, "usage: .dev punch on|off (now: " .. (trace and "on" or "off") .. ")"
		end
		trace = (arg == "on")
		return true, "punch trace " .. arg
	end,
}

subs.back = {
	usage = "",
	help = "teleport to last death position (needs teleport priv)",
	func = function()
		if not last_death then
			return false, "no death recorded this session"
		end
		core.send_chat_message(string.format(data.tpcmd, fmt_pos(last_death)))
		return true, "sent teleport to " .. fmt_pos(last_death)
	end,
}

subs.tpcmd = {
	usage = "<template with %s>",
	help = "set the teleport command used by .back",
	func = function(arg)
		if not arg:find("%%s") then
			return false, "template must contain %s (now: " .. data.tpcmd .. ")"
		end
		data.tpcmd = arg
		save_data()
		return true, "tpcmd = " .. arg
	end,
}

local function dispatch(param)
	local name, rest = param:match("^%s*(%S+)%s*(.-)%s*$")
	if not name then
		name, rest = "help", ""
	end
	local s = subs[name]
	if not s then
		return false, "unknown subcommand '" .. name .. "' (try .dev help)"
	end
	local ok, success, msg = pcall(s.func, rest)
	if not ok then
		return false, "error: " .. tostring(success)
	end
	return success, msg
end

-- Registration --------------------------------------------------------------

core.register_chatcommand("dev", {
	description = "dev_mode control (.dev help)",
	func = dispatch,
})

for _, alias in ipairs({ "pos", "look", "back", "do" }) do
	core.register_chatcommand(alias, {
		description = subs[alias].help,
		func = function(param)
			return dispatch(alias .. " " .. param)
		end,
	})
end

core.register_on_punchnode(function(pos, node)
	if trace then
		say(string.format("punch %s at %s", node.name, fmt_pos(pos)))
	end
end)

core.register_on_death(function()
	last_death = last_pos and vector.round(last_pos) or nil
	if last_death then
		say("died at " .. fmt_pos(last_death) .. " (.back to return)")
	end
end)

local boot_elapsed, booted, track_t = 0, false, 0

core.register_globalstep(function(dtime)
	local lp = core.localplayer
	if not lp then
		return
	end

	track_t = track_t + dtime
	if track_t >= 0.5 then
		track_t = 0
		local hp = lp:get_hp()
		if not hp or hp > 0 then
			last_pos = lp:get_pos()
		end
	end

	if not booted then
		boot_elapsed = boot_elapsed + dtime
		local p = profile()
		if boot_elapsed >= p.delay then
			booted = true
			if p.auto then
				local n = run_startup()
				if n > 0 then
					say("startup: " .. n .. " entries queued")
				end
			end
		end
	end

	if #queue == 0 then
		return
	end
	wait_left = wait_left - dtime
	if wait_left > 0 then
		return
	end
	local entry = table.remove(queue, 1)
	wait_left = run_entry(entry) or profile().gap
end)
