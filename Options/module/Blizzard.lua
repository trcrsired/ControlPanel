local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local U = ControlPanel_Options

U.CVarMeta = U.CVarMeta or {}
local blizzardBuilt = false

local function resolve_tooltip(tooltip)
	if type(tooltip) == "function" then
		local ok, value = pcall(tooltip)
		if ok then
			tooltip = value
		else
			return nil
		end
	end
	if type(tooltip) == "string" and tooltip ~= "" then
		return tooltip
	end
	return nil
end

local function resolve_label(label, variable)
	if type(label) == "function" then
		local ok, value = pcall(label)
		if ok then
			label = value
		end
	end
	if type(label) == "string" and label ~= "" then
		return label
	end
	return tostring(variable or "Setting")
end

local function resolve_choices(options)
	if type(options) == "function" then
		local ok, result = pcall(options)
		if ok then
			options = result
		else
			return nil
		end
	end
	if type(options) ~= "table" then
		return nil
	end
	if #options > 0 and type(options[1]) == "table" then
		local list = {}
		for index, data in ipairs(options) do
			if type(data) == "table" and data.value ~= nil then
				list[#list + 1] = {
					value = data.value,
					text = data.text or tostring(data.value),
					tooltip = data.tooltip,
					disabled = data.disabled,
				}
			end
		end
		if #list > 0 then
			return list
		end
	end
	return nil
end

local function is_slider_options(options)
	return type(options) == "table"
		and tonumber(options.minValue) ~= nil
		and tonumber(options.maxValue) ~= nil
end

local function safe_pairs_iterator(layout)
	if not layout then
		return nil
	end
	local ok, iter, state, index = pcall(function()
		return layout:EnumerateInitializers()
	end)
	if ok and iter then
		return iter, state, index
	end
	return nil
end

local function build_setting_option(setting, label, tooltip, optionsData, order, meta)
	local ok, variable = pcall(function()
		return setting:GetVariable()
	end)
	if not ok or type(variable) ~= "string" or variable == "" then
		return nil, false
	end
	if meta.seen[variable] then
		return nil, true
	end
	meta.seen[variable] = true

	local okType, variableType = pcall(function()
		return setting:GetVariableType()
	end)
	if not okType then
		variableType = nil
	end

	local cvarInfo = U.cvar_info(variable)
	local isCvar = cvarInfo ~= nil
	local cleanLabel = resolve_label(label, variable)
	local tooltipText = resolve_tooltip(tooltip)
	local defaultValue
	local okDefault, valueDefault = pcall(function()
		return setting:GetDefaultValue()
	end)
	if okDefault then
		defaultValue = valueDefault
	elseif isCvar then
		defaultValue = cvarInfo.default
	end

	local function getValue()
		local okGet, value = pcall(function()
			return setting:GetValue()
		end)
		if okGet and value ~= nil then
			return value
		end
		if isCvar then
			if variableType == "boolean" then
				return U.get_cvar_bool(variable)
			elseif variableType == "number" then
				return U.get_cvar_number(variable)
			end
			return U.get_cvar(variable)
		end
		return nil
	end

	local function setValue(value)
		local okSet = pcall(function()
			return setting:SetValue(value, true)
		end)
		if okSet then
			return true
		end
		if isCvar then
			return U.set_cvar(variable, value)
		end
		return false
	end

	local descParts = {}
	if tooltipText then
		descParts[#descParts + 1] = tooltipText
	end
	descParts[#descParts + 1] = "Setting: " .. variable
	if defaultValue ~= nil then
		descParts[#descParts + 1] = "Default: " .. tostring(defaultValue)
	end
	local desc = table.concat(descParts, "\n")

	local option = {
		name = cleanLabel,
		desc = desc,
		order = order,
		width = "full",
	}

	local sliderOptions = is_slider_options(optionsData) and optionsData or nil
	local choices = resolve_choices(optionsData)

	if variableType == "boolean" then
		option.type = "toggle"
		option.get = function()
			return not not getValue()
		end
		option.set = function(_, value)
			setValue(not not value)
		end
	elseif sliderOptions and (variableType == "number" or type(getValue()) == "number") then
		local minValue = tonumber(sliderOptions.minValue) or 0
		local maxValue = tonumber(sliderOptions.maxValue) or 1
		if maxValue < minValue then
			minValue, maxValue = maxValue, minValue
		end
		local steps = tonumber(sliderOptions.steps) or 100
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
			local value = tonumber(getValue())
			if value == nil then
				value = minValue
			end
			return value
		end
		option.set = function(_, value)
			setValue(tonumber(value) or minValue)
		end
	elseif choices then
		local values = {}
		local sorting = {}
		local valueForKey = {}
		local keyForValue = {}
		for index, entry in ipairs(choices) do
			local key = tostring(entry.value)
			if values[key] ~= nil then
				key = key .. "_" .. tostring(index)
			end
			values[key] = entry.text or tostring(entry.value)
			sorting[#sorting + 1] = key
			valueForKey[key] = entry.value
			keyForValue[entry.value] = key
		end
		option.type = "select"
		option.values = values
		option.sorting = sorting
		option.get = function()
			local current = getValue()
			if current ~= nil then
				local key = keyForValue[current]
				if key then
					return key
				end
				local currentString = tostring(current)
				for rawValue, candidateKey in pairs(keyForValue) do
					if tostring(rawValue) == currentString then
						return candidateKey
					end
				end
			end
			return sorting[1]
		end
		option.set = function(_, key)
			if valueForKey[key] ~= nil then
				setValue(valueForKey[key])
			end
		end
	else
		option.type = "input"
		option.get = function()
			local value = getValue()
			if value == nil then
				return ""
			end
			return tostring(value)
		end
		option.set = function(_, value)
			if variableType == "number" then
				local number = tonumber(value)
				if number ~= nil then
					setValue(number)
				end
			else
				setValue(value)
			end
		end
	end

	if isCvar then
		local metaEntry = {
			cvar = variable,
			name = cleanLabel,
			desc = tooltipText,
			slider = sliderOptions,
			choices = choices,
		}
		U.CVarMeta[#U.CVarMeta + 1] = metaEntry
		if U.CVarMetaMap then
			U.CVarMetaMap[string.lower(variable)] = metaEntry
		end
	end

	return option, true
end

local function get_categories()
	if not SettingsPanel or not SettingsPanel.GetAllCategories then
		return nil
	end
	local ok, categories = pcall(function()
		return SettingsPanel:GetAllCategories()
	end)
	if ok and type(categories) == "table" then
		return categories
	end
	return nil
end

local function get_category_name(category)
	local ok, name = pcall(function()
		return category:GetName()
	end)
	if ok and type(name) == "string" and name ~= "" then
		return name
	end
	return "Settings"
end

local function get_category_order(category)
	local ok, order = pcall(function()
		return category:GetOrder()
	end)
	if ok then
		return tonumber(order)
	end
	return nil
end

local function get_category_id(category)
	local ok, id = pcall(function()
		return category:GetID()
	end)
	if ok then
		return id
	end
	return nil
end

local function get_category_set(category)
	local ok, set = pcall(function()
		return category:GetCategorySet()
	end)
	if ok then
		return set
	end
	return nil
end

local function get_subcategories(category)
	local ok, subcategories = pcall(function()
		return category:GetSubcategories()
	end)
	if ok and type(subcategories) == "table" then
		return subcategories
	end
	return {}
end

local function get_category_layout(category)
	if not SettingsPanel or not SettingsPanel.GetLayout then
		return nil
	end
	local ok, layout = pcall(function()
		return SettingsPanel:GetLayout(category)
	end)
	if ok then
		return layout
	end
	return nil
end

local function build_category(category, parentArgs, baseOrder, meta, seenCategory, depth)
	if depth > 8 or meta.seenCategory[category] then
		return 0
	end
	meta.seenCategory[category] = true

	local addonSet = Settings and Settings.CategorySet and Settings.CategorySet.AddOns
	local categorySet = get_category_set(category)
	if addonSet ~= nil and categorySet == addonSet then
		return 0
	end

	local categoryID = get_category_id(category)
	local groupKey = "cat_" .. tostring(categoryID or baseOrder)
	if parentArgs[groupKey] then
		local suffix = 1
		while parentArgs[groupKey .. "_" .. suffix] do
			suffix = suffix + 1
		end
		groupKey = groupKey .. "_" .. suffix
	end

	local group = {
		type = "group",
		name = get_category_name(category),
		order = get_category_order(category) or baseOrder,
		args = {},
	}
	parentArgs[groupKey] = group

	local optionCount = 0
	local layout = get_category_layout(category)
	if layout and layout.EnumerateInitializers and (not layout.IsVerticalLayout or layout:IsVerticalLayout()) then
		local iter, state, index = safe_pairs_iterator(layout)
		if iter then
			local current = index
			while true do
				local okNext, initializer = pcall(iter, state, current)
				if not okNext or initializer == nil then
					break
				end
				current = initializer

				local okData, data = pcall(function()
					return initializer:GetData()
				end)
				if okData and type(data) == "table" then
					local frameTemplate
					local okTemplate, template = pcall(function()
						return initializer.frameTemplate
					end)
					if okTemplate then
						frameTemplate = template
					end

					local function nextOrder()
						optionCount = optionCount + 1
						return optionCount
					end

					local function addSetting(setting, label, tooltip, options)
						if not setting then
							return
						end
						local okBuild, option, accepted = pcall(build_setting_option, setting, label, tooltip, options, nextOrder(), meta)
						if okBuild and option and accepted then
							local variable
							local okVar = pcall(function()
								variable = setting:GetVariable()
							end)
							local key = variable and ("s_" .. tostring(variable)) or ("s_opt_" .. optionCount)
							if group.args[key] then
								key = key .. "_" .. optionCount
							end
							group.args[key] = option
						end
					end

					if data.setting then
						local options = data.options
						if options == nil then
							local okOpts, initializerOptions = pcall(function()
								return initializer:GetOptions()
							end)
							if okOpts then
								options = initializerOptions
							end
						end
						addSetting(data.setting, data.name, data.tooltip, options)
					end
					if data.cbSetting then
						addSetting(data.cbSetting, data.cbLabel or data.name, data.cbTooltip or data.tooltip, nil)
					end
					if data.sliderSetting then
						addSetting(data.sliderSetting, data.sliderLabel or data.name, data.sliderTooltip or data.tooltip, data.sliderOptions)
					end
					if data.dropdownSetting then
						addSetting(data.dropdownSetting, data.dropDownLabel or data.name, data.dropDownTooltip or data.tooltip, data.dropdownOptions)
					end
					if type(data.settings) == "table" then
						for _, setting in pairs(data.settings) do
							addSetting(setting, nil, nil, nil)
						end
					end

					if not data.setting and not data.cbSetting and not data.sliderSetting and not data.dropdownSetting
						and type(frameTemplate) == "string" and frameTemplate:find("SectionHeader", 1, true) then
						local headerLabel = resolve_label(data.name, nil)
						optionCount = optionCount + 1
						local key = "header_" .. optionCount
						group.args[key] = {
							type = "header",
							name = headerLabel,
							order = optionCount,
						}
					end
				end
			end
		end
	end

	local subcategories = get_subcategories(category)
	local childOrder = 10000
	for _, subcategory in ipairs(subcategories) do
		childOrder = childOrder + build_category(subcategory, group.args, childOrder, meta, seenCategory, depth + 1)
	end

	if next(group.args) == nil then
		local categoryIDValue = categoryID
		group.args.open_blizzard = {
			type = "execute",
			name = "Open in Blizzard Settings",
			order = 1,
			width = "full",
			func = function()
				if Settings and Settings.OpenToCategory and categoryIDValue then
					pcall(Settings.OpenToCategory, categoryIDValue)
				end
			end,
		}
	end

	return 1
end

local function rebuild_blizzard_settings()
	local root = ControlPanel_Options.option_table.args.blizzard
	if not root then
		return false
	end
	local args = root.args
	for key in pairs(args) do
		args[key] = nil
	end
	U.CVarMeta = {}
	U.CVarMetaMap = {}
	ControlPanel_Options.CVarMeta = U.CVarMeta
	ControlPanel_Options.CVarMetaMap = U.CVarMetaMap

	local categories = get_categories()
	if not categories or #categories == 0 then
		args.unavailable = {
			type = "description",
			name = "Blizzard settings are not available yet. Try refreshing after entering the world.",
			fontSize = "medium",
			order = 1,
		}
		args.refresh = {
			type = "execute",
			name = "Refresh Blizzard Settings",
			order = 2,
			width = "full",
			func = function()
				rebuild_blizzard_settings()
				U.notify_change()
			end,
		}
		blizzardBuilt = false
		return false
	end

	args.info = {
		type = "description",
		name = "All Game settings registered by Blizzard are mirrored below by category. Changes apply immediately. Use CVar Browser for the raw full CVar list.",
		fontSize = "medium",
		order = 0,
	}

	local meta = {
		seen = {},
		seenCategory = {},
	}
	local order = 10
	for _, category in ipairs(categories) do
		local count = build_category(category, args, order, meta, meta.seenCategory, 0)
		order = order + 10 + count
	end

	args.refresh = {
		type = "execute",
		name = "Refresh Blizzard Settings",
		order = 999999,
		width = "full",
		func = function()
			rebuild_blizzard_settings()
			U.notify_change()
		end,
	}
	blizzardBuilt = true
	return true
end

function ControlPanel_Options:EnsureBlizzardSettings(force)
	local root = self.option_table.args.blizzard
	if not root then
		return
	end
	if force or not blizzardBuilt then
		rebuild_blizzard_settings()
	end
end

local Blizzard = {
	name = "Blizzard Settings",
	desc = "Mirror of all Blizzard's own Game settings categories and CVars.",
	type = "group",
	childGroups = "tree",
	args = {},
}
ControlPanel_Options:push("blizzard", Blizzard)
ControlPanel_Options.EnsureBlizzardSettings(ControlPanel_Options, false)
