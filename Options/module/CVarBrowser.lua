local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local U = ControlPanel_Options

local state = {
	search = "",
	modifiedOnly = false,
	page = 1,
	pageSize = 50,
	all = {},
	pageCount = 1,
	matchCount = 0,
	loaded = false,
}

local function load_cvars()
	local commands = U.get_all_commands()
	local list = {}
	local seen = {}
	local cvarType = (Enum and Enum.ConsoleCommandType and Enum.ConsoleCommandType.Cvar) or 0
	for _, info in ipairs(commands) do
		local command = info.command
		if command and (info.commandType == cvarType or info.commandType == 0 or info.commandType == nil) then
			local lower = string.lower(command)
			if not seen[lower] then
				local cvInfo = U.cvar_info(command)
				if cvInfo then
					seen[lower] = true
					list[#list + 1] = {
						name = command,
						lower = lower,
						help = info.help or "",
						category = info.category,
						info = cvInfo,
					}
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.lower < b.lower
	end)
	state.all = list
	state.loaded = true
end

local function matches_search(entry, needle)
	if needle == "" then
		return true
	end
	if entry.lower:find(needle, 1, true) then
		return true
	end
	if entry.help and string.lower(entry.help):find(needle, 1, true) then
		return true
	end
	local meta = U.CVarMetaMap and U.CVarMetaMap[entry.lower]
	if meta then
		if meta.name and string.lower(meta.name):find(needle, 1, true) then
			return true
		end
		if meta.desc and string.lower(meta.desc):find(needle, 1, true) then
			return true
		end
	end
	return false
end

local function is_modified(info)
	if not info or info.default == nil or info.value == nil then
		return false
	end
	local valueNumber = tonumber(info.value)
	local defaultNumber = tonumber(info.default)
	if valueNumber ~= nil and defaultNumber ~= nil then
		return math.abs(valueNumber - defaultNumber) > 1e-9
	end
	return info.value ~= info.default
end

local function filter_cvars()
	local needle = string.lower(state.search or "")
	local matches = {}
	for _, entry in ipairs(state.all) do
		if (not state.modifiedOnly or is_modified(entry.info)) and matches_search(entry, needle) then
			matches[#matches + 1] = entry
		end
	end
	state.matchCount = #matches
	state.pageCount = math.max(1, math.ceil(#matches / state.pageSize))
	if state.page > state.pageCount then
		state.page = state.pageCount
	end
	if state.page < 1 then
		state.page = 1
	end
	return matches
end

local function build_cvar_option(entry)
	local name = entry.name
	local info = U.cvar_info(name) or entry.info
	if not info then
		return nil
	end
	local current = info.value
	local default = info.default
	local meta = U.CVarMetaMap and U.CVarMetaMap[entry.lower]

	local descParts = {}
	if meta and meta.name and meta.name ~= name then
		descParts[#descParts + 1] = meta.name
	end
	if meta and meta.desc then
		descParts[#descParts + 1] = meta.desc
	end
	if entry.help and entry.help ~= "" then
		descParts[#descParts + 1] = entry.help
	end
	descParts[#descParts + 1] = "CVar: " .. name
	descParts[#descParts + 1] = "Current: " .. tostring(current) .. "    Default: " .. tostring(default)
	if info.isStoredServerAccount then
		descParts[#descParts + 1] = "Scope: Account"
	elseif info.isStoredServerCharacter then
		descParts[#descParts + 1] = "Scope: Character"
	end
	if info.isReadOnly or info.isSecure then
		descParts[#descParts + 1] = "This CVar is read-only or secure and cannot be changed."
	elseif info.isLockedFromUser then
		descParts[#descParts + 1] = "This CVar is locked by the client."
	end
	local desc = table.concat(descParts, "\n")
	local readonly = info.isReadOnly or info.isSecure or info.isLockedFromUser

	local option = {
		name = name,
		desc = desc,
		width = "full",
		disabled = function()
			return not not readonly
		end,
	}

	local choices = meta and meta.choices
	local slider = meta and meta.slider

	if slider and tonumber(slider.minValue) and tonumber(slider.maxValue) then
		local minValue = tonumber(slider.minValue)
		local maxValue = tonumber(slider.maxValue)
		if maxValue < minValue then
			minValue, maxValue = maxValue, minValue
		end
		local steps = tonumber(slider.steps) or 100
		local step = (maxValue - minValue) / (steps > 0 and steps or 1)
		if step <= 0 then
			step = 1
		end
		option.type = "range"
		option.min = minValue
		option.max = maxValue
		option.step = step
		option.bigStep = step * 10
		option.get = function()
			local value = tonumber(current)
			if value == nil then
				value = minValue
			end
			return value
		end
		option.set = function(_, value)
			if not readonly then
				current = tostring(value)
				U.set_cvar(name, current)
				load_cvars()
			end
		end
	elseif choices and #choices > 0 then
		local values = {}
		local sorting = {}
		local valueForKey = {}
		local keyForValue = {}
		for index, choice in ipairs(choices) do
			local key = tostring(choice.value)
			if values[key] ~= nil then
				key = key .. "_" .. tostring(index)
			end
			values[key] = choice.text or tostring(choice.value)
			sorting[#sorting + 1] = key
			valueForKey[key] = choice.value
			keyForValue[tostring(choice.value)] = key
		end
		option.type = "select"
		option.values = values
		option.sorting = sorting
		option.get = function()
			return keyForValue[tostring(current)] or sorting[1]
		end
		option.set = function(_, key)
			if not readonly and valueForKey[key] ~= nil then
				current = tostring(valueForKey[key])
				U.set_cvar(name, current)
				load_cvars()
			end
		end
	elseif (current == "0" or current == "1") and (default == nil or default == "0" or default == "1") then
		option.type = "toggle"
		option.get = function()
			return current == "1" or current == true
		end
		option.set = function(_, value)
			if not readonly then
				current = value and "1" or "0"
				U.set_cvar(name, current)
				load_cvars()
			end
		end
	else
		local isNumber = tonumber(current) ~= nil or tonumber(default) ~= nil
		option.type = "input"
		option.get = function()
			return tostring(current or "")
		end
		option.set = function(_, value)
			if readonly then
				return
			end
			if isNumber then
				if tonumber(value) == nil then
					return
				end
			end
			current = value
			U.set_cvar(name, current)
			load_cvars()
		end
	end

	return option
end

local browserGroup = {
	name = "CVar Browser",
	desc = "Search, inspect and edit every client CVar.",
	type = "group",
	args = {},
}
local args = browserGroup.args

local rebuild

args.search = {
	type = "input",
	name = "Search",
	desc = "Case-insensitive filter for CVar name, description or Blizzard setting name.",
	order = 1,
	width = "full",
	get = function()
		return state.search
	end,
	set = function(_, value)
		state.search = U.trim(value)
		state.page = 1
		rebuild()
		U.notify_change()
	end,
}

args.modifiedOnly = {
	type = "toggle",
	name = "Modified From Default Only",
	desc = "Show only CVars whose current value differs from the client default.",
	order = 2,
	width = "full",
	get = function()
		return state.modifiedOnly
	end,
	set = function(_, value)
		state.modifiedOnly = not not value
		state.page = 1
		rebuild()
		U.notify_change()
	end,
}

args.refresh = {
	type = "execute",
	name = "Refresh CVar List",
	order = 3,
	width = "normal",
	func = function()
		load_cvars()
		rebuild()
		U.notify_change()
	end,
}

args.pageInfo = {
	type = "description",
	name = function()
		return string.format("Page %d / %d - %d matching CVars", state.page, state.pageCount, state.matchCount)
	end,
	order = 4,
	width = "full",
}

args.prev = {
	type = "execute",
	name = "<< Previous Page",
	order = 5,
	width = "normal",
	disabled = function()
		return state.page <= 1
	end,
	func = function()
		if state.page > 1 then
			state.page = state.page - 1
			rebuild()
			U.notify_change()
		end
	end,
}

args.next = {
	type = "execute",
	name = "Next Page >>",
	order = 6,
	width = "normal",
	disabled = function()
		return state.page >= state.pageCount
	end,
	func = function()
		if state.page < state.pageCount then
			state.page = state.page + 1
			rebuild()
			U.notify_change()
		end
	end,
}

rebuild = function()
	if not state.loaded then
		load_cvars()
	end
	for key in pairs(args) do
		if type(key) == "string" and key:find("^cvar_entry_") then
			args[key] = nil
		end
	end
	local matches = filter_cvars()
	if #matches == 0 then
		args.no_results = {
			type = "description",
			name = "No CVars match the current filter.",
			order = 100,
			width = "full",
		}
		return
	end
	args.no_results = nil
	local first = (state.page - 1) * state.pageSize + 1
	local last = math.min(#matches, first + state.pageSize - 1)
	for index = first, last do
		local entry = matches[index]
		local option = build_cvar_option(entry)
		if option then
			option.order = 100 + (index - first)
			args["cvar_entry_" .. tostring(index)] = option
		end
	end
end

function ControlPanel_Options:EnsureCVarBrowser(force)
	if force or not state.loaded then
		self:EnsureBlizzardSettings()
		load_cvars()
	end
	rebuild()
end

ControlPanel_Options.CVarBrowserState = state
ControlPanel_Options:push("cvar", browserGroup)
rebuild()
