local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local ControlPanel = AceAddon:GetAddon("ControlPanel")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local L = LibStub("AceLocale-3.0"):GetLocale("ControlPanel_Options")

local function deep_copy(t)
	local tb = {}
	for k,v in pairs(t) do
		if type(v) == "table" then
			tb[k] = deep_copy(v)
		else
			tb[k] = v
		end
	end
	return tb
end

local temp_settings = {
	Script = ControlPanel_Options:CreateScript(0),
	Custom = ControlPanel_Options:CreateCustom(5),
}

-- Mirror all current Blizzard Settings categories inside every instance profile.
-- Options use ControlPanel's per-instance CVar/proxy storage so Display, Action
-- Bars, Combat, Controls, Graphics, Audio, Accessibility, etc. can be configured
-- per profile (NONE, WORLD, ARENA, DUNGEONS, ...).
local blizzard_categories = ControlPanel_Options:BuildBlizzardProfileCategories(10) or {}
for key, group in pairs(blizzard_categories) do
	temp_settings[key] = group
end

local settings = deep_copy(temp_settings)
settings.Custom = ControlPanel_Options:CreateCustom(5)

local function generate_enable()
	local tb = deep_copy(settings)
	tb.enable =
	{
		name = ENABLE,
		order = 1,
		type = "toggle",
		set = function(info,val)
			local f = info[1]
			ControlPanel.db.profile["enable_"..f] = val or nil
			if f == ControlPanel:GetInstanceType() then
				if val == true then
					ControlPanel:UpdateWorld(f)
				else
					ControlPanel:UpdateWorld("none")
				end
			end
		end,
		get = function(info)
			return ControlPanel.db.profile["enable_"..info[1]]
		end,
	}
	return tb
end

local instance_settings = generate_enable()

ControlPanel_Options:push("temp",
{
	name = NONE,
	type = "group",
	args = temp_settings,
})

ControlPanel_Options:push("none",
{
	name = WORLD,
	type = "group",
	args = settings
})

ControlPanel_Options:push("arena",
{
	name = ARENA,
	type = "group",
	args = instance_settings
})

ControlPanel_Options:push("party",
{
	name = DUNGEONS,
	type = "group",
	args = instance_settings
})

ControlPanel_Options:push("pvp",
{
	name = BATTLEGROUND,
	type = "group",
	args = instance_settings
})

ControlPanel_Options:push("raid",
{
	name = RAID,
	type = "group",
	args = instance_settings
})

ControlPanel_Options:push("rest",
{
	name = XP,
	desc = L["Inns and major cities"],
	type = "group",
	args = instance_settings
})

ControlPanel_Options:push("scenario",
{
	name = SCENARIOS,
	type = "group",
	args = instance_settings,
})
