local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local ControlPanel = AceAddon:GetAddon("ControlPanel")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local U = ControlPanel_Options

U.CVarMeta = U.CVarMeta or {}
U.CVarMetaMap = U.CVarMetaMap or {}
ControlPanel.proxySettings = ControlPanel.proxySettings or {}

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

local function resolve_label(label, setting, variable)
	if label == nil and setting then
		local ok, value = pcall(function()
			return setting:GetName()
		end)
		if ok then
			label = value
		end
	end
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
	local okTransform, transformer = pcall(function()
		return setting.valueTransformer
	end)
	local isProxy = (not cvarInfo) or (okTransform and transformer ~= nil)

	if isProxy then
		ControlPanel.proxySettings[variable] = setting
	else
		local metaEntry = {
			cvar = variable,
			name = resolve_label(label, setting, variable),
			desc = nil,
			slider = nil,
			choices = nil,
		}
		U.CVarMeta[#U.CVarMeta + 1] = metaEntry
		U.CVarMetaMap[string.lower(variable)] = metaEntry
	end

	local cleanLabel = resolve_label(label, setting, variable)
	local tooltipText = resolve_tooltip(tooltip)
	local defaultValue
	local okDefault, valueDefault = pcall(function()
		return setting:GetDefaultValue()
	end)
	if okDefault then
		defaultValue = valueDefault
	elseif cvarInfo then
		defaultValue = cvarInfo.default
	end

	local function getValue(info)
		local t = info and info[1] or "temp"
		if isProxy then
			return ControlPanel:GetProxyInstance(t, variable)
		end
		if variableType == "boolean" then
			return ControlPanel:GetCVarBoolInstance(t, variable)
		elseif variableType == "number" then
			return tonumber(ControlPanel:GetCVarNumberInstance(t, variable))
		end
		return ControlPanel:GetCVarInstance(t, variable)
	end

	local function setValue(info, value)
		local t = info and info[1] or "temp"
		if isProxy then
			ControlPanel:SetProxyInstance(t, variable, value)
			return true
		end
		ControlPanel:SetCVarInstance(t, variable, value)
		return true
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

	if not isProxy then
		local lastMeta = U.CVarMeta[#U.CVarMeta]
		if lastMeta and lastMeta.cvar == variable then
			lastMeta.desc = tooltipText
			lastMeta.slider = sliderOptions
			lastMeta.choices = choices
		end
	end

	if variableType == "boolean" then
		option.type = "toggle"
		option.get = function(info)
			return not not getValue(info)
		end
		option.set = function(info, value)
			setValue(info, not not value)
		end
	elseif sliderOptions and (variableType == "number" or type(getValue({ [1] = "temp" })) == "number") then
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
		option.get = function(info)
			local value = tonumber(getValue(info))
			if value == nil then
				value = minValue
			end
			return value
		end
		option.set = function(info, value)
			setValue(info, tonumber(value) or minValue)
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
		option.get = function(info)
			local current = getValue(info)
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
		option.set = function(info, key)
			if valueForKey[key] ~= nil then
				setValue(info, valueForKey[key])
			end
		end
	else
		option.type = "input"
		option.get = function(info)
			local value = getValue(info)
			if value == nil then
				return ""
			end
			return tostring(value)
		end
		option.set = function(info, value)
			if variableType == "number" then
				local number = tonumber(value)
				if number ~= nil then
					setValue(info, number)
				end
			else
				setValue(info, value)
			end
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

local function build_category(category, parentArgs, baseOrder, meta, depth)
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
	local categoryOrder = get_category_order(category) or 0
	local groupKey = "blizzcat_" .. tostring(categoryID or categoryOrder)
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
		order = baseOrder + categoryOrder,
		args = {},
	}

	meta.categoryIndex = (meta.categoryIndex or 0) + 1
	local categoryIndex = meta.categoryIndex
	group.order = baseOrder + categoryIndex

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
							pcall(function()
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
						for cvarName, setting in pairs(data.settings) do
							addSetting(setting, nil, nil, nil)
						end
					end
					if type(data.raidSettings) == "table" then
						for cvarName, setting in pairs(data.raidSettings) do
							addSetting(setting, nil, nil, nil)
						end
					end

					if not data.setting and not data.cbSetting and not data.sliderSetting and not data.dropdownSetting
						and type(frameTemplate) == "string" and frameTemplate:find("SectionHeader", 1, true) then
						local headerLabel = resolve_label(data.name, nil, nil)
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
	for _, subcategory in ipairs(subcategories) do
		build_category(subcategory, group.args, baseOrder, meta, depth + 1)
	end

	if next(group.args) == nil then
		return 0
	end
	parentArgs[groupKey] = group
	return 1
end

function ControlPanel_Options:BuildBlizzardProfileCategories(baseOrder)
	baseOrder = baseOrder or 10
	U.CVarMeta = {}
	U.CVarMetaMap = {}
	ControlPanel_Options.CVarMeta = U.CVarMeta
	ControlPanel_Options.CVarMetaMap = U.CVarMetaMap
	local result = {}
	local categories = get_categories()
	if not categories or #categories == 0 then
		return result
	end
	local meta = {
		seen = {},
		seenCategory = {},
		categoryIndex = 0,
	}
	for _, category in ipairs(categories) do
		build_category(category, result, baseOrder, meta, 0)
	end
	return result
end

function ControlPanel_Options:EnsureBlizzardSettings(force)
	if force or not U.CVarMeta or #U.CVarMeta == 0 then
		self:BuildBlizzardProfileCategories(10)
	end
end
