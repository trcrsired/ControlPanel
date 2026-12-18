local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")

local GetCVar = GetCVar
local GetCVarBool = GetCVarBool
local SetCVar = SetCVar

local function cvar_getter()
	if C_CVar and C_CVar.GetCVar then
		return C_CVar.GetCVar
	end
	return GetCVar
end

local function cvar_bool_getter()
	if C_CVar and C_CVar.GetCVarBool then
		return C_CVar.GetCVarBool
	end
	return GetCVarBool
end

local function cvar_setter()
	if C_CVar and C_CVar.SetCVar then
		return C_CVar.SetCVar
	end
	return SetCVar
end

function ControlPanel_Options.cvar_info(name)
	if type(name) ~= "string" then
		return nil
	end
	local fn = (C_CVar and C_CVar.GetCVarInfo) or GetCVarInfo
	if not fn then
		return nil
	end
	local ok, value, default, account, character, locked, secure, readonly = pcall(fn, name)
	if not ok or value == nil then
		return nil
	end
	return {
		value = value,
		default = default,
		isStoredServerAccount = account,
		isStoredServerCharacter = character,
		isLockedFromUser = locked,
		isSecure = secure,
		isReadOnly = readonly,
	}
end

function ControlPanel_Options.cvar_exists(name)
	return ControlPanel_Options.cvar_info(name) ~= nil
end

function ControlPanel_Options.get_cvar(name, default)
	local fn = cvar_getter()
	if not fn then
		return default
	end
	local ok, value = pcall(fn, name)
	if ok and value ~= nil then
		return value
	end
	return default
end

function ControlPanel_Options.get_cvar_bool(name)
	local fn = cvar_bool_getter()
	if not fn then
		return false
	end
	local ok, value = pcall(fn, name)
	if ok then
		return not not value
	end
	return false
end

function ControlPanel_Options.get_cvar_number(name, default)
	local value = ControlPanel_Options.get_cvar(name)
	local number = tonumber(value)
	if number == nil then
		return default or 0
	end
	return number
end

function ControlPanel_Options.get_cvar_default(name, default)
	local info = ControlPanel_Options.cvar_info(name)
	if info and info.default ~= nil then
		return info.default
	end
	local fn = (C_CVar and C_CVar.GetCVarDefault) or GetCVarDefault
	if fn then
		local ok, value = pcall(fn, name)
		if ok and value ~= nil then
			return value
		end
	end
	return default
end

function ControlPanel_Options.set_cvar(name, value)
	local fn = cvar_setter()
	if not fn then
		return false
	end
	if type(value) == "boolean" then
		value = value and "1" or "0"
	elseif type(value) == "number" then
		value = tostring(value)
	elseif value == nil then
		value = ""
	end
	local ok, result = pcall(fn, name, value)
	return ok and result ~= false
end

function ControlPanel_Options.v2_cvar(name)
	if ControlPanel_Options.cvar_exists(name .. "_v2") then
		return name .. "_v2"
	end
	return name
end

function ControlPanel_Options.trim(input)
	if type(input) ~= "string" then
		return ""
	end
	return input:gsub("^%s+", ""):gsub("%s+$", "")
end

function ControlPanel_Options.notify_change()
	local AceConfigRegistry = LibStub("AceConfigRegistry-3.0", true)
	if AceConfigRegistry then
		AceConfigRegistry:NotifyChange("ControlPanel")
	end
end

function ControlPanel_Options.get_all_commands()
	local fn = ConsoleGetAllCommands or (C_Console and C_Console.GetAllCommands)
	if not fn then
		return {}
	end
	local ok, commands = pcall(fn)
	if ok and type(commands) == "table" then
		return commands
	end
	return {}
end

function ControlPanel_Options.resolve_cvar_setup(name)
	-- Some 12.x combat-text settings moved to *_v2 CVars.
	if not ControlPanel_Options.cvar_exists(name) and ControlPanel_Options.cvar_exists(name .. "_v2") then
		return name .. "_v2"
	end
	return name
end
