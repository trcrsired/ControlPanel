local ControlPanel = LibStub("AceAddon-3.0"):GetAddon("ControlPanel")
--------------------------------------------------------------------------------------

local function equal(cvar,val)
	local tp = type(val)
	if tp == "boolean" then
		return GetCVarBool(cvar)==val
	elseif tp == "number" then
		return GetCVar(cvar)==tostring(val)
	else
		return GetCVar(cvar)==val
	end
end

function ControlPanel:UpdateWorld(t)
	local tb = self.db.profile[t]
	if tb then
		for k,v in pairs(tb) do
			if not equal(k,v) then
				SetCVar(k,v)
			end
		end
	end
	local overrides = self.db.profile.proxy_overrides
	local tOverrides = overrides and overrides[t]
	if tOverrides then
		local keys = {}
		for variable in pairs(tOverrides) do
			keys[#keys + 1] = variable
		end
		table.sort(keys)
		for _, variable in ipairs(keys) do
			self:ApplyProxy(variable, tOverrides[variable])
		end
	end
end

function ControlPanel:ApplyProxy(variable, value)
	local setting = self.proxySettings and self.proxySettings[variable]
	if not setting then
		return false
	end
	local ok = pcall(function()
		setting:SetValue(value, true)
	end)
	return ok
end

function ControlPanel:GetProxyInstance(t, variable)
	if t ~= "temp" then
		local overrides = self.db.profile.proxy_overrides
		local tOverrides = overrides and overrides[t]
		if tOverrides and tOverrides[variable] ~= nil then
			return tOverrides[variable]
		end
	end
	local setting = self.proxySettings and self.proxySettings[variable]
	if setting then
		local ok, value = pcall(function()
			return setting:GetValue()
		end)
		if ok then
			return value
		end
	end
	return nil
end

function ControlPanel:SetProxyInstance(t, variable, value)
	local profile = self.db.profile
	local overrides = profile.proxy_overrides
	if not overrides then
		overrides = {}
		profile.proxy_overrides = overrides
	end
	local tOverrides = overrides[t]
	if not tOverrides then
		tOverrides = {}
		overrides[t] = tOverrides
	end
	tOverrides[variable] = value
	if t == "temp" or self:GetProfileType() == t then
		self:ApplyProxy(variable, value)
	end
end

function ControlPanel:OnEnable()
	self:UpdateWorld("none")
	local sm = self.db.profile.shared_media
	if sm then
		local tb = LibStub("LibSharedMedia-3.0",true)
		if tb then
			for k,v in pairs(sm) do
				for kk,vv in pairs(v) do
					tb:Register(k,kk,vv)
				end
			end
		end
	end
end

function ControlPanel:GetInstanceType()
	if IsResting() then
		return "rest"
	end
	local _,v = GetInstanceInfo()
	return v;
end

function ControlPanel:GetProfileType()
	local profile = self.db.profile
	local instance = self:GetInstanceType()
	if profile[instance] then
		if instance ~= "none" and profile["enable_"..instance] then
			return instance;
		end
	end
	return "none"
end

function ControlPanel:SetCVarInstance(t,key,value)
	local sdpt = self.db.profile[t]
	if sdpt == nil then
		sdpt = {}
		self.db.profile[t] = sdpt
	end
	if t == "temp" or self:GetProfileType() == t then
		SetCVar(key,value)
	end
	sdpt[key] = value
	if next(sdpt) == nil then
		self.db.profile[t] = nil
	end
end

function ControlPanel:GetCVarNumberInstance(t,key)
	local v = self.db.profile[t]
	if t=="temp" or v ==nil or v[key] == nil then
		return tonumber(GetCVar(key))
	end
	return v[key]
end

function ControlPanel:GetCVarBoolInstance(t,key)
	local v = self.db.profile[t]
	if t=="temp" or v ==nil or v[key] == nil then
		return GetCVarBool(key)
	end
	return v[key]
end

function ControlPanel:GetCVarInstance(t,key)
	local v = self.db.profile[t]
	if t=="temp" or v ==nil or v[key] == nil then
		return GetCVar(key)
	end
	return v[key]
end

function ControlPanel:FireCVarInstance(t,key)
	local v = self.db.profile[t]
	if v then
		v[key] = nil
		if next(v) == nil then
			self.db.profile[t] = nil
		end
	end
end

function ControlPanel:PLAYER_ENTERING_WORLD()
	self:UpdateWorld(self:GetProfileType())
end