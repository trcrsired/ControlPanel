local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local U = ControlPanel_Options

local function text(key, fallback)
	local value = key and _G[key]
	if type(value) == "string" and value ~= "" then
		return value
	end
	return fallback or key or ""
end

local function add_toggle(args, key, cvar, label, desc, optional)
	if optional and not U.cvar_exists(cvar) and not U.cvar_exists(cvar .. "_v2") then
		return
	end
	local cvar_name = U.resolve_cvar_setup(cvar)
	args[key] = {
		name = label,
		desc = desc,
		type = "toggle",
		width = "full",
		get = function()
			return U.get_cvar_bool(cvar_name)
		end,
		set = function(_, value)
			U.set_cvar(cvar_name, value)
		end,
	}
end

local function add_range(args, key, cvar, label, desc, minval, maxval, step, optional)
	if optional and not U.cvar_exists(cvar) and not U.cvar_exists(cvar .. "_v2") then
		return
	end
	local cvar_name = U.resolve_cvar_setup(cvar)
	args[key] = {
		name = label,
		desc = desc,
		type = "range",
		min = minval,
		max = maxval,
		step = step or 1,
		bigStep = (step or 1) * 10,
		width = "full",
		get = function()
			return U.get_cvar_number(cvar_name, minval)
		end,
		set = function(_, value)
			U.set_cvar(cvar_name, value)
		end,
	}
end

local function get_action_cam_mode()
	if not U.cvar_exists("test_cameraDynamicPitch") then
		return "default"
	end
	local dynamicPitch = U.get_cvar_bool("test_cameraDynamicPitch")
	local headMovement = U.get_cvar_bool("test_cameraHeadMovementStrength")
	local overShoulder = U.get_cvar_bool("test_cameraOverShoulder")
	local focusInteract = U.get_cvar_bool("test_cameraTargetFocusInteractEnable")
	local focusEnemy = U.get_cvar_bool("test_cameraTargetFocusEnemyEnable")
	if dynamicPitch and headMovement and overShoulder and focusInteract and focusEnemy then
		return "full"
	elseif dynamicPitch and headMovement and overShoulder and focusInteract and not focusEnemy then
		return "on"
	elseif dynamicPitch and not headMovement and not overShoulder and not focusInteract and not focusEnemy then
		return "basic"
	end
	return "default"
end

local Advanced = {
	name = "Hidden / Removed Options",
	desc = "Options restored from older clients and hidden CVars (similar to AdvancedInterfaceOptions).",
	type = "group",
	childGroups = "tree",
	args = {
		intro = {
			type = "description",
			name = "Restores removed interface options and exposes hidden CVars. Use the CVar Browser tab to inspect and edit every CVar the client knows about, and Blizzard Settings for all current Blizzard game settings.",
			fontSize = "medium",
			order = 1,
		},
	},
}

local args = Advanced.args

-- General / names ------------------------------------------------------------
local general = { type = "group", name = "General", order = 10, args = {} }
args.general = general
add_toggle(general.args, "UnitNamePlayerPVPTitle", "UnitNamePlayerPVPTitle", text("UNIT_NAME_PLAYER_TITLE", "Player PvP Titles"), text("OPTION_TOOLTIP_UNIT_NAME_PLAYER_TITLE", "Show player PvP titles in names."), true)
add_toggle(general.args, "UnitNamePlayerGuild", "UnitNamePlayerGuild", text("UNIT_NAME_GUILD", "Player Guilds"), text("OPTION_TOOLTIP_UNIT_NAME_GUILD", "Show player guild names in names."), true)
add_toggle(general.args, "UnitNameGuildTitle", "UnitNameGuildTitle", text("UNIT_NAME_GUILD_TITLE", "Guild Titles"), text("OPTION_TOOLTIP_UNIT_NAME_GUILD_TITLE", "Show guild titles in player names."), true)
add_toggle(general.args, "mapFade", "mapFade", text("MAP_FADE_TEXT", "Fade Map When Moving"), text("OPTION_TOOLTIP_MAP_FADE", "Fade the world map while moving."))
add_toggle(general.args, "secureAbilityToggle", "secureAbilityToggle", text("SECURE_ABILITY_TOGGLE", "Secure Ability Toggle"), text("OPTION_TOOLTIP_SECURE_ABILITY_TOGGLE", "Requires an additional key press to toggle abilities off."))
add_toggle(general.args, "scriptErrors", "scriptErrors", text("SHOW_LUA_ERRORS", "Display Lua Errors"), text("OPTION_TOOLTIP_SHOW_LUA_ERRORS", "Show Lua errors in-game."))
add_toggle(general.args, "noBuffDebuffFilterOnTarget", "noBuffDebuffFilterOnTarget", "No Debuff Filter on Target", "Do not filter buffs or debuffs on targets.", true)
add_toggle(general.args, "enableWoWMouse", "enableWoWMouse", text("WOW_MOUSE", "Enable WoW Mouse"), text("OPTION_TOOLTIP_WOW_MOUSE", "Enable WoW Mouse support."), true)
add_toggle(general.args, "ActionButtonUseKeyDown", "ActionButtonUseKeyDown", text("ACTION_BUTTON_USE_KEY_DOWN", "Cast Action Keybinds on Key Down"), text("OPTION_TOOLTIP_ACTION_BUTTON_USE_KEY_DOWN", "Cast action bar spells when the key is pressed down instead of released."), true)
add_toggle(general.args, "stopAutoAttackOnTargetChange", "stopAutoAttackOnTargetChange", text("STOP_AUTO_ATTACK", "Stop Auto Attack"), text("OPTION_TOOLTIP_STOP_AUTO_ATTACK", "Stop auto attacking when changing targets."), true)
add_toggle(general.args, "assistAttack", "assistAttack", text("ASSIST_ATTACK", "Attack on Assist"), text("OPTION_TOOLTIP_ASSIST_ATTACK", "Start auto attacking when assisting another unit."), true)
if C_Container and C_Container.GetSortBagsRightToLeft then
	general.args.reverseCleanupBags = {
		name = text("REVERSE_CLEAN_UP_BAGS_TEXT", "Reverse Cleanup Bags"),
		desc = text("OPTION_TOOLTIP_REVERSE_CLEAN_UP_BAGS", "Sort bags right-to-left."),
		type = "toggle",
		width = "full",
		get = function()
			return not not C_Container.GetSortBagsRightToLeft()
		end,
		set = function(_, value)
			if C_Container.SetSortBagsRightToLeft then
				C_Container.SetSortBagsRightToLeft(value)
			end
		end,
	}
end
if C_Container and C_Container.GetInsertItemsLeftToRight then
	general.args.lootLeftmostBag = {
		name = text("REVERSE_NEW_LOOT_TEXT", "Reverse New Loot"),
		desc = text("OPTION_TOOLTIP_REVERSE_NEW_LOOT", "Insert newly looted items into the leftmost bag."),
		type = "toggle",
		width = "full",
		get = function()
			return not not C_Container.GetInsertItemsLeftToRight()
		end,
		set = function(_, value)
			if C_Container.SetInsertItemsLeftToRight then
				C_Container.SetInsertItemsLeftToRight(value)
			end
		end,
	}
end
if U.cvar_exists("trackQuestSorting") then
	general.args.trackQuestSorting = {
		name = "Quest Sorting",
		desc = "Select how quests are sorted in the quest log.",
		type = "select",
		width = "normal",
		values = { top = "Top", proximity = "Proximity" },
		sorting = { "top", "proximity" },
		get = function()
			return U.get_cvar("trackQuestSorting", "proximity")
		end,
		set = function(_, value)
			U.set_cvar("trackQuestSorting", value)
		end,
	}
end
if next(general.args) == nil then
	general.args.none = { type = "description", name = "No hidden general options are available on this client." }
end

-- Chat ----------------------------------------------------------------------
local chat = { type = "group", name = "Chat", order = 20, args = {} }
args.chat = chat
add_toggle(chat.args, "chatMouseScroll", "chatMouseScroll", text("CHAT_MOUSE_WHEEL_SCROLL", "Mouse Wheel Scroll Chat"), text("OPTION_TOOLTIP_CHAT_MOUSE_WHEEL_SCROLL", "Scroll chat frames with the mouse wheel."), true)
add_toggle(chat.args, "removeChatDelay", "removeChatDelay", text("REMOVE_CHAT_DELAY_TEXT", "Remove Chat Hover Delay"), text("OPTION_TOOLTIP_REMOVE_CHAT_DELAY_TEXT", "Remove the delay before chat text fades in."), true)
if next(chat.args) == nil then
	chat.args.none = { type = "description", name = "No hidden chat options are available on this client." }
end

-- Combat --------------------------------------------------------------------
local combat = { type = "group", name = "Combat", order = 30, args = {} }
args.combat = combat
add_toggle(combat.args, "stopAutoAttackOnTargetChange", "stopAutoAttackOnTargetChange", text("STOP_AUTO_ATTACK", "Stop Auto Attack"), text("OPTION_TOOLTIP_STOP_AUTO_ATTACK", "Stop auto attacking when changing targets."), true)
add_toggle(combat.args, "assistAttack", "assistAttack", text("ASSIST_ATTACK", "Attack on Assist"), text("OPTION_TOOLTIP_ASSIST_ATTACK", "Start auto attacking when assisting another unit."), true)
add_toggle(combat.args, "ActionButtonUseKeyDown", "ActionButtonUseKeyDown", text("ACTION_BUTTON_USE_KEY_DOWN", "Cast Action Keybinds on Key Down"), text("OPTION_TOOLTIP_ACTION_BUTTON_USE_KEY_DOWN", "Cast action bar spells when the key is pressed down instead of released."), true)
add_range(combat.args, "SpellQueueWindow", "spellqueuewindow", text("LAG_TOLERANCE", "Spell Queue Window"), "Determines how far ahead of the end of a spell the spell queue accepts the next spell (in milliseconds).", 0, 400, 5, true)
if next(combat.args) == nil then
	combat.args.none = { type = "description", name = "No hidden combat options are available on this client." }
end

-- Camera --------------------------------------------------------------------
local camera = { type = "group", name = "Camera", order = 40, args = {} }
args.camera = camera
add_range(camera.args, "cameraDistanceMaxZoomFactor", "cameraDistanceMaxZoomFactor", text("MAX_FOLLOW_DIST", "Max Camera Distance"), text("OPTION_TOOLTIP_MAX_FOLLOW_DIST", "Maximum camera zoom distance."), 1, (WOW_PROJECT_ID == WOW_PROJECT_MAINLINE) and 2.6 or 3.4, 0.1, true)
add_toggle(camera.args, "cameraIndirectVisibility", "cameraIndirectVisibility", "Camera Indirect Visibility", "Allow the player character to be more obstructed by the environment before colliding and pushing the camera forward.", true)
add_range(camera.args, "cameraIndirectOffset", "cameraIndirectOffset", "Camera Indirect Offset", "Sensitivity threshold for camera collision when Camera Indirect Visibility is enabled. [0] most sensitive, [10] least sensitive.", 0, 10, 0.1, true)
if U.cvar_exists("test_cameraDynamicPitch") then
	camera.args.actionCam = {
		name = "Action Cam Mode",
		desc = "Select the Action Cam mode.",
		type = "select",
		width = "normal",
		values = { ["default"] = "Default", ["on"] = "On", ["basic"] = "Basic", ["full"] = "Full" },
		sorting = { "default", "on", "basic", "full" },
		get = function()
			return get_action_cam_mode()
		end,
		set = function(_, value)
			if ConsoleExec then
				pcall(ConsoleExec, "actioncam " .. value)
			end
		end,
	}
end
if next(camera.args) == nil then
	camera.args.none = { type = "description", name = "No hidden camera options are available on this client." }
end

-- Nameplates ----------------------------------------------------------------
local nameplates = { type = "group", name = "Nameplates", order = 50, args = {} }
args.nameplates = nameplates
add_toggle(nameplates.args, "nameplateShowFriends", "nameplateShowFriends", text("UNIT_NAMEPLATES_SHOW_FRIENDS", "Friendly Nameplates"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDS", "Show nameplates for friendly players."), true)
add_toggle(nameplates.args, "nameplateShowEnemies", "nameplateShowEnemies", text("UNIT_NAMEPLATES_SHOW_ENEMIES", "Enemy Nameplates"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMIES", "Show nameplates for enemies."), true)
add_toggle(nameplates.args, "nameplateShowFriendlyPets", "nameplateShowFriendlyPets", text("UNIT_NAMEPLATES_SHOW_FRIENDLY_PETS", "Friendly Pets"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDLY_PETS", "Show friendly pet nameplates."), true)
add_toggle(nameplates.args, "nameplateShowFriendlyGuardians", "nameplateShowFriendlyGuardians", text("UNIT_NAMEPLATES_SHOW_FRIENDLY_GUARDIANS", "Friendly Guardians"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDLY_GUARDIANS", "Show friendly guardian nameplates."), true)
add_toggle(nameplates.args, "nameplateShowFriendlyTotems", "nameplateShowFriendlyTotems", text("UNIT_NAMEPLATES_SHOW_FRIENDLY_TOTEMS", "Friendly Totems"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_FRIENDLY_TOTEMS", "Show friendly totem nameplates."), true)
add_toggle(nameplates.args, "nameplateShowEnemyPets", "nameplateShowEnemyPets", text("UNIT_NAMEPLATES_SHOW_ENEMY_PETS", "Enemy Pets"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_PETS", "Show enemy pet nameplates."), true)
add_toggle(nameplates.args, "nameplateShowEnemyGuardians", "nameplateShowEnemyGuardians", text("UNIT_NAMEPLATES_SHOW_ENEMY_GUARDIANS", "Enemy Guardians"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_GUARDIANS", "Show enemy guardian nameplates."), true)
add_toggle(nameplates.args, "nameplateShowEnemyTotems", "nameplateShowEnemyTotems", text("UNIT_NAMEPLATES_SHOW_ENEMY_TOTEMS", "Enemy Totems"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_TOTEMS", "Show enemy totem nameplates."), true)
add_toggle(nameplates.args, "nameplateShowEnemyMinus", "nameplateShowEnemyMinus", text("UNIT_NAMEPLATES_SHOW_ENEMY_MINUS", "Enemy Minus Nameplates"), text("OPTION_TOOLTIP_UNIT_NAMEPLATES_SHOW_ENEMY_MINUS", "Show nameplates for minus difficulty enemies."), true)
add_toggle(nameplates.args, "nameplateOtherAtBase", "nameplateOtherAtBase", "Nameplate at Base", "Position other nameplates at the base rather than overhead.", true)
add_toggle(nameplates.args, "nameplateShowFriendlyClassColor", "nameplateShowFriendlyClassColor", "Class Color Friendly Nameplates", "Class color friendly nameplates.", true)
add_toggle(nameplates.args, "ShowClassColorInNameplate", "ShowClassColorInNameplate", text("SHOW_CLASS_COLOR_IN_V_KEY", "Class Colors in Nameplates"), text("OPTION_TOOLTIP_SHOW_CLASS_COLOR_IN_V_KEY", "Color nameplates by class."), true)
add_range(nameplates.args, "nameplateMaxDistance", "nameplateMaxDistance", "Nameplate Distance", "The max distance to show nameplates.", 5, 100, 1, true)
add_range(nameplates.args, "nameplateOverlapH", "nameplateOverlapH", "Nameplate Overlap (Horizontal)", "Percentage amount for horizontal overlap of nameplates.", 0, 1, 0.01, true)
add_range(nameplates.args, "nameplateOverlapV", "nameplateOverlapV", "Nameplate Overlap (Vertical)", "Percentage amount for vertical overlap of nameplates.", 0, 1, 0.01, true)
if next(nameplates.args) == nil then
	nameplates.args.none = { type = "description", name = "No hidden nameplate options are available on this client." }
end

ControlPanel_Options.Advanced = Advanced
ControlPanel_Options:push("advanced", Advanced)
