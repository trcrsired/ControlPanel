local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local AceDBOptions = LibStub("AceDBOptions-3.0")
local AceConfig = LibStub("AceConfig-3.0")

local ControlPanel = AceAddon:GetAddon("ControlPanel")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")

function ControlPanel_Options:OnInitialize()
	local options = ControlPanel_Options : get_table()

	options.args.profile = AceDBOptions:GetOptionsTable(ControlPanel.db)
	options.args.profile.order = 1000000
	AceConfig:RegisterOptionsTable("ControlPanel", options, nil)
	ControlPanel.db.RegisterCallback(ControlPanel, "OnProfileChanged", "OnEnable")
	ControlPanel.db.RegisterCallback(ControlPanel, "OnProfileCopied", "OnEnable")
	ControlPanel.db.RegisterCallback(ControlPanel, "OnProfileReset", "OnEnable")
	self:RegisterMessage("CONTROL_PANEL_CHAT_COMMAND")
end

function ControlPanel_Options:OpenToGroup(groupKey)
	self:EnsureBlizzardSettings()
	if self.EnsureCVarBrowser then
		self:EnsureCVarBrowser(groupKey == "cvar")
	end
	local AceConfigDialog = LibStub("AceConfigDialog-3.0")
	if groupKey then
		pcall(AceConfigDialog.SelectGroup, AceConfigDialog, "ControlPanel", groupKey)
	end
	AceConfigDialog:Open("ControlPanel")
end

function ControlPanel_Options:CONTROL_PANEL_CHAT_COMMAND(message,input)
	input = self.trim(input)
	if input == "" then
		self:OpenToGroup(nil)
		return
	end
	local lower = string.lower(input)
	if lower == "cvar" or lower == "cvars" or lower == "browser" then
		self:OpenToGroup("cvar")
		return
	end
	if lower == "blizzard" or lower == "settings" then
		self:OpenToGroup("blizzard")
		return
	end
	if lower == "advanced" or lower == "hidden" or lower == "removed" then
		self:OpenToGroup("advanced")
		return
	end
	local cmd = LibStub("AceConfigCmd-3.0", true)
	if cmd then
		cmd:HandleCommand("ControlPanel", "ControlPanel", input)
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cff00ff98ControlPanel|r: /cp opens options, /cp cvar opens the CVar Browser, /cp blizzard opens Blizzard Settings, /cp advanced opens hidden options.")
	end
end
