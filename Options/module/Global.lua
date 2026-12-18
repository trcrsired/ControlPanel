local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local AceLocale = LibStub("AceLocale-3.0")
local AceDBOptions = LibStub("AceDBOptions-3.0")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local ControlPanel = AceAddon:GetAddon("ControlPanel")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local L = AceLocale:GetLocale("ControlPanel_Options")
local string_format = string.format
local pairs = pairs
local get_cvar_number = ControlPanel_Options.get_cvar_number

local function tablefind(array,key)
	local i = 1
	for i = 1,#array do
		if key == array[i] then
			return i
		end
	end
	return i
end

local string_upper = string.upper
local RestartGx = RestartGx
local languages = {deDE="deDE",enUS="enUS",esES="esES",esMX="esMX",frFR="frFR",itIT="itIT",koKR="koKR",ptBR="ptBR",ruRU="ruRU",zhCN="zhCN",zhTW="zhTW"}
local graphicsAPIs = {}
do
	local ok, apis = pcall(GetGraphicsAPIs)
	if ok and type(apis) == "table" then
		for _, api in ipairs(apis) do
			if type(api) == "string" then
				graphicsAPIs[string.lower(api)] = api
			end
		end
	end
end

local function get_screen_resolutions()
	local tb = {}
	if type(GetScreenResolutions) == "function" then
		local ok, list = pcall(function() return { GetScreenResolutions() } end)
		if ok then
			for _, r in ipairs(list) do
				if type(r) == "string" and r ~= "" then
					tb[r] = r
				end
			end
		end
	end
	if next(tb) == nil and C_VideoOptions and C_VideoOptions.GetGameWindowSizes then
		local ok, list = pcall(C_VideoOptions.GetGameWindowSizes, 1, true)
		if ok and type(list) == "table" then
			for _, reti in ipairs(list) do
				if type(reti) == "table" and reti.x and reti.y then
					local r = string_format("%.0fx%.0f", reti.x, reti.y)
					tb[r] = r
				end
			end
		end
	end
	local current = GetCVar("gxFullscreenResolution")
	if current and current ~= "" then
		tb[current] = current
	end
	if next(tb) == nil then
		tb["0x0"] = "0x0"
	end
	return tb
end

local resolutions = get_screen_resolutions()

--[[local function get_refresh_rates()
	local refs = { GetRefreshRates() }
	local ret = {}
	local i
	local n = #refs
	for i=1,n,2 do
		ret[string_format("%d/%d",refs[i],refs[i+1])]=string_format("%.0fHz",refs[i]/refs[i+1])
	end
	return ret
end

local refresh_rates = get_refresh_rates()]]

local sets = {}

local order = 0
local function get_order()
	local temp = order
	order = order +1
	return temp
end

local function execute_shared_media_func(self)
	local tp = self[3]
	local name = sets.name
	if name then
		local path = sets.path
		local cp = ControlPanel.db.profile.shared_media
		if cp == nil then
			cp = {[tp]= {}}
		end
		local sett = cp[tp]
		LibStub("LibSharedMedia-3.0"):Register(tp,name,path)
		sett[name] = path
		if next(sett) == nil then
			cp[tp] = nil
			if next(cp) == nil then
				cp = nil
			end
		end
		ControlPanel.db.profile.shared_media = cp
	end
end

local Global =
{
	name = L["Global"],
	desc = L["Requires a client restart."].."\n\n"..L["ControlPanel won't manage these options."],
	type = "group",
	args =
	{
		Display =
		{
			order = get_order(),
			name = DISPLAY,
			desc = L["Requires a restart of the game's graphic subsystem"],
			type = "group",
			args =
			{
				gxFullscreenResolution =
				{
					order = get_order(),
					name = RESOLUTION,
					desc = OPTION_TOOLTIP_RESOLUTION,
					type = "select",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					values = resolutions,
					set = function(info,val)
						SetCVar("gxFullscreenResolution", resolutions[val] or val)
					end,
					get = function(info)
						return GetCVar("gxFullscreenResolution")
					end,
					confirm = true,
				},
--[[				gxRefresh =
				{
					order = get_order(),
					name = REFRESH_RATE,
					desc = OPTION_TOOLTIP_REFRESH_RATE,
					type = "select",
					values = refresh_rates,
					set = function(info,val)
						SetCVar("gxRefresh",val)
					end,
					get = function(info)
						return GetCVar("gxRefresh")
					end,
					confirm = true,
				},]]
				gxWindow =
				{
					order = get_order(),
					name = VIDEO_OPTIONS_WINDOWED,
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("gxWindow",val)
					end,
					get = function(info)
						return GetCVarBool("gxWindow")
					end,
					confirm = true,
				},
				gxMaximize =
				{
					order = get_order(),
					name = VIDEO_OPTIONS_FULLSCREEN,
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("gxMaximize",val)
					end,
					get = function(info)
						return GetCVarBool("gxMaximize")
					end,
					confirm = true,
				},
				gxVSync =
				{
					order = get_order(),
					name = VERTICAL_SYNC,
					desc = OPTION_TOOLTIP_VERTICAL_SYNC,
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("gxVSync",val)
					end,
					get = function(info)
						return GetCVarBool("gxVSync")
					end,
					confirm = true,
				},

				gxTripleBuffer =
				{
					order = get_order(),
					name = TRIPLE_BUFFER,
					desc = OPTION_TOOLTIP_TRIPLE_BUFFER,
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("gxTripleBuffer",val)
					end,
					get = function(info)
						return GetCVarBool("gxTripleBuffer")
					end,
					confirm = true,
				},
				gxFixLag =
				{
					order = get_order(),
					name = FIX_LAG,
					desc = OPTION_TOOLTIP_FIX_LAG,
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("gxFixLag",val)
					end,
					get = function(info)
						return GetCVarBool("gxFixLag")
					end,
					confirm = true,
				},
				gxCursor = 
				{
					order = get_order(),
					name = HARDWARE_CURSOR,
					desc = OPTION_TOOLTIP_HARDWARE_CURSOR,
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("gxCursor",val)
					end,
					get = function(info)
						return GetCVarBool("gxCursor")
					end,
					confirm = true,
				},
				gxApi =
				{
					order = get_order(),
					name = GXAPI,
					desc = OPTION_TOOLTIP_GXAPI,
					type = "select",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					values = graphicsAPIs,
					set = function(info,val)
						SetCVar("gxApi", graphicsAPIs[val] or val)
					end,
					get = function(info)
						local current = string.lower(GetCVar("gxApi") or "")
						if graphicsAPIs[current] then
							return current
						end
						for key in pairs(graphicsAPIs) do
							return key
						end
						return current
					end,
					confirm = true,
				},
				violenceLevel =
				{
					order = get_order(),
					name = L["Violence Level"],
					type = "range",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					min = 0,
					max = 5,
					step = 1,
					set = function(info,val)
						SetCVar("violenceLevel",val)
					end,
					get = function(info)
						return get_cvar_number("violenceLevel")
					end,
					confirm = true,
				},
				restart_graphic_subsystem =
				{
					order = get_order(),
					name = L["Restart graphics subsystem"],
					type = "execute",
					func = RestartGx,
					width = "full"
				}
			}
		},
		Langauges =
		{
			order = get_order(),
			name = LANGUAGES_LABEL,
			desc = L["Warning : Langauges features always require a client restart and update. You need open your battle.net to download extra data."],
			type = "group",
			args =
			{
				portal = 
				{
					order = get_order(),
					name = string_format(L["Portal : %s"],string_upper(GetCVar("portal") or "")),
					type = "description",
					fontSize = "large",
					width = "full",
				},
				textLocale =
				{
					order = get_order(),
					name = LOCALE_TEXT_LABEL,
					type = "select",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					values = languages,
					set = function(info,val)
						SetCVar("textLocale",val)
					end,
					get = function(info)
						return GetCVar("textLocale")
					end,
					confirm = true,
				},
				audioLocale =
				{
					order = get_order(),
					name = LOCALE_AUDIO_LABEL,
					desc = OPTION_TOOLTIP_AUDIO_LOCALE,
					type = "select",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					values = languages,
					set = function(info,val)
						SetCVar("audioLocale",val)
					end,
					get = function(info)
						return GetCVar("audioLocale")
					end,
					confirm = true,
				},
				overrideArchive =
				{
					order = get_order(),
					name = L["Show the Censorship Models in China"],
					desc = L["Mainly for Undead models with no bones sticking out."],
					type = "toggle",
					hidden = function(info) return not ControlPanel_Options.cvar_exists(info[#info]) end,
					set = function(info,val)
						SetCVar("overrideArchive",val)
					end,
					get = function(info)
						return GetCVarBool("overrideArchive")
					end,
					width = "full",
					confirm = true,
				},
			},
		},
		lsm = LibStub("LibSharedMedia-3.0",true) and
		{
			order = get_order(),
			name = "LibSharedMedia-3.0",
			type = "group",
			args =
			{
				name =
				{
					type = "input",
					name = NAME,
					order = 1,
					set = function(self,key)
						if key == "" then
							sets.name = nil
						else
							sets.name = key
						end
					end,
					get = function(self)
						return sets.name
					end,
				},
				path =
				{
					type = 'input',
					name = 'Path',
					order = 2,
					set = function(self,key)
						if key == "" then
							sets.path = nil
						else
							sets.path = key
						end
					end,
					get = function(self)
						return sets.path
					end,
				},
				font =
				{
					type = "execute",
					name = "font",
					func = execute_shared_media_func
				},
				border =
				{
					type = "execute",
					name = "border",
					func = execute_shared_media_func
				},
				background =
				{
					type = "execute",
					name = "background",
					func = execute_shared_media_func
				},
				sound =
				{
					type = "execute",
					name = "sound",
					func = execute_shared_media_func
				},
				statusbar=
				{
					type = "execute",
					name = "statusbar",
					func = execute_shared_media_func
				}
			}
		} or nil
	}
}

ControlPanel_Options:push("Global",Global)
