local LibStub = LibStub
local AceAddon = LibStub("AceAddon-3.0")
local AceLocale = LibStub("AceLocale-3.0")
local ControlPanel = AceAddon:GetAddon("ControlPanel")
local ControlPanel_Options = AceAddon:GetAddon("ControlPanel_Options")
local L = AceLocale:GetLocale("ControlPanel_Options")
local string_format = string.format

local function global_string(name, fallback)
	local value = rawget(_G, name)
	if type(value) == "string" and value ~= "" then
		return value
	end
	return fallback
end

local function has_cvar(name)
	if C_CVar and C_CVar.GetCVarInfo then
		local ok, value = pcall(C_CVar.GetCVarInfo, name)
		return ok and value ~= nil
	end
	return true
end

local VIDEO_OPTIONS_NONE_LABEL = global_string("VIDEO_OPTIONS_NONE", "Disabled")
local VIDEO_OPTIONS_DISABLED_LABEL = global_string("VIDEO_OPTIONS_DISABLED", "Disabled")
local VIDEO_OPTIONS_STANDARD_LABEL = global_string("VIDEO_OPTIONS_STANDARD", "Standard")
local VIDEO_OPTIONS_AGGRESSIVE_LABEL = global_string("VIDEO_OPTIONS_AGGRESSIVE", "Aggressive")
local post_process_anti_aliasings = {
	VIDEO_OPTIONS_NONE_LABEL,
	global_string("ANTIALIASING_FXAA_LOW", "FXAA Low"),
	global_string("ANTIALIASING_FXAA_HIGH", "FXAA High"),
	global_string("ANTIALIASING_CMAA", "CMAA"),
}
if type(AntiAliasingSupported) == "function" then
	local ok, fxaa, cmaa, cmaa2 = pcall(AntiAliasingSupported)
	if ok and cmaa2 then
		post_process_anti_aliasings[#post_process_anti_aliasings + 1] = global_string("ANTIALIASING_CMAA2", "CMAA 2")
	end
end
local render_scale_min, render_scale_max = 0.5, 1.0
if type(GetMinRenderScale) == "function" and type(GetMaxRenderScale) == "function" then
	local ok, minValue, maxValue = pcall(function()
		return GetMinRenderScale(), GetMaxRenderScale()
	end)
	if ok then
		render_scale_min = tonumber(minValue) or render_scale_min
		render_scale_max = tonumber(maxValue) or render_scale_max
	end
end
if render_scale_max < render_scale_min then
	render_scale_min, render_scale_max = render_scale_max, render_scale_min
end
local render_scale_step = (render_scale_max - render_scale_min) / 100
if render_scale_step <= 0 then
	render_scale_step = 0.01
end
local resample_qualities = {
	global_string("RESAMPLE_QUALITY_POINT", "Point"),
	global_string("RESAMPLE_QUALITY_BILINEAR", "Bilinear"),
	global_string("RESAMPLE_QUALITY_BICUBIC", "Bicubic"),
	global_string("RESAMPLE_QUALITY_FSR", "FSR"),
}
local screenshot_formats = { jpg = "jpg", jpeg = "jpeg", tga = "tga"}
local MSAA_format = global_string("ADVANCED_ANTIALIASING_MSAA_FORMAT", "%dx MSAA")
local MSAA_qualities = { ["0"] = VIDEO_OPTIONS_NONE_LABEL, 
				["1,0"]=string_format(MSAA_format,2,2),
				["2,0"]=string_format(MSAA_format,4,4),
				["2,1"]=string_format(MSAA_format,4,8),["2,2"]=string_format(MSAA_format,4,16),
				["3,0"]=string_format(MSAA_format,8,8)}

local create_range_config_instance = ControlPanel_Options.create_range_config_instance
local create_range_config_instance_width = ControlPanel_Options.create_range_config_instance_width
local create_bool_config_instance = ControlPanel_Options.create_bool_config_instance
local create_select_config_instance_width = ControlPanel_Options.create_select_config_instance_width
local create_select_config_instance_width_zero_start = ControlPanel_Options.create_select_config_instance_width_zero_start
local Graphics =
{
	name = GRAPHICS_LABEL,
	type = "group",
	order = o,
	args =
	{
		hdPlayerModels = create_bool_config_instance(SHOW_HD_MODELS_TEXT,OPTION_TOOLTIP_SHOW_HD_MODELS),
		useUiScale = create_bool_config_instance(USE_UISCALE,OPTION_TOOLTIP_USE_UISCALE),
		uiScale = create_range_config_instance(UI_SCALE,OPTION_TOOLTIP_UI_SCALE,0.65,1.15,0.01),
		physicsLevel = create_select_config_instance_width_zero_start(
			global_string("PHYSICS_INTERACTION", "Physics Interaction"),
			global_string("OPTION_PHYSICS_OPTIONS", "Controls how the player interacts with the environment physics."),
			{
				global_string("NO_ENVIRONMENT_INTERACTION", "No Environment Interaction"),
				global_string("PLAYER_ONLY_INTERACTION", "Player Only Interaction"),
				global_string("PLAYER_AND_NPC_INTERACTION", "Player and NPC Interaction"),
			},
			"full"),
		restartgx =
		{
			name = L.restartgx_name,
			desc = L.restartgx_desc,
			type = "execute",
			confirm = true,
			func = function()
				RestartGx()
			end,
			width = "full"
		},
		Anti_Aliasing =
		{
			name = ANTIALIASING,
			desc = OPTION_TOOLTIP_ANTIALIASING,
			type = "group",
			args =
			{
				ffxAntiAliasingMode =
				ControlPanel_Options.create_select_config_instance_width_zero_start(
					POSTPROCESS_ANTI_ALIASING,OPTION_TOOLTIP_ADVANCED_PPAA,post_process_anti_aliasings,"full"),
				MSAA =
				{
					name = "MSAA",
					desc = MULTISAMPLE_ANTIALIASING,
					type = "group",
					args =
					{
						MSAAQuality =
						ControlPanel_Options.create_select_config_instance(MULTISAMPLE_ANTIALIASING,OPTION_TOOLTIP_ADVANCED_MSAA,MSAA_qualities),
						MSAAAlphaTest =
						create_bool_config_instance(MULTISAMPLE_ALPHA_TEST,OPTION_TOOLTIP_MULTISAMPLE_ALPHA_TEST)
					}
				},
				SSAA =
				{
					name = "SSAA",
					desc = "Supersampling Anti-aliasing",
					type = "group",
					args =
					{
						RenderScale =
						create_range_config_instance(RENDER_SCALE,OPTION_TOOLTIP_RENDER_SCALE,render_scale_min,render_scale_max,render_scale_step),
						ResampleQuality =
						ControlPanel_Options.create_select_config_instance_width_zero_start(
						RESAMPLE_QUALITY,OPTION_TOOLTIP_RESAMPLE_QUALITY,resample_qualities,"full")
					}
				},
			}
		},

		Textures =
		{
			name = TEXTURES_SUBHEADER,
			type = "group",
			args =
			{
				graphicsTextureResolution =
				create_range_config_instance(TEXTURE_DETAIL,OPTION_TOOLTIP_TEXTURE_DETAIL,0,2,1),
				graphicsTextureFiltering = WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE and
				create_range_config_instance(ANISOTROPIC,OPTION_TOOLTIP_ANISOTROPIC,1,6,1) or nil,
				textureFilteringMode = WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and
				create_range_config_instance(ANISOTROPIC,OPTION_TOOLTIP_ANISOTROPIC,0,5,1) or nil,
				graphicsProjectedTextures = 
				{
					name = PROJECTED_TEXTURES,
					desc = OPTION_TOOLTIP_PROJECTED_TEXTURES,
					type = "toggle",
					set = function(info,val)
						if val == true then
							val = 2
						else
							val = 1
						end
						if WOW_PROJECT_ID == WOW_PROJECT_MAINLINE then
							val = val - 1
						end
						ControlPanel:SetCVarInstance(info[1],info[#info],val)
					end,
					get = function(info)
						local c = 2
						if WOW_PROJECT_ID == WOW_PROJECT_MAINLINE then
							c = 1
						end
						return ControlPanel:GetCVarNumberInstance(info[1],info[#info])==c
					end,
				}
			}
		},
		Environment =
		{
			name = ENVIRONMENT_SUBHEADER,
			type = "group",
			args = 
			{
				graphicsViewDistance = 
				create_range_config_instance_width(FARCLIP,OPTION_TOOLTIP_FARCLIP,
				WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and 0 or 1,
				WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and 9 or 10,
				1),
				graphicsEnvironmentDetail =
				create_range_config_instance_width(ENVIRONMENT_DETAIL,OPTION_TOOLTIP_ENVIRONMENT_DETAIL,0,9,1),
				graphicsGroundClutter =
				create_range_config_instance_width(GROUND_CLUTTER,OPTION_TOOLTIP_GROUND_CLUTTER,0,9,1),
			}
		},
		Effects =
		{
			name = EFFECTS_SUBHEADER,
			type = "group",
			args = 
			{
				Gamma =
				create_range_config_instance_width(GAMMA,OPTION_TOOLTIP_GAMMA,0.3,2.8,0.1),
				graphicsShadowQuality =
				create_range_config_instance_width(SHADOW_QUALITY,OPTION_TOOLTIP_SHADOW_QUALITY,0,5,1),
				graphicsLiquidDetail =
				create_range_config_instance_width(LIQUID_DETAIL,OPTION_TOOLTIP_LIQUID_DETAIL,0,3,1),
				graphicsSunshafts =
				create_range_config_instance_width(SUNSHAFTS,OPTION_TOOLTIP_SUNSHAFTS,1,3,1),
				graphicsParticleDensity =
				create_range_config_instance_width(PARTICLE_DENSITY,OPTION_TOOLTIP_PARTICLE_DENSITY,0,5,1),
				graphicsSSAO =
				create_range_config_instance_width(SSAO_LABEL,OPTION_TOOLTIP_SSAO,0,4,1),
				graphicsDepthEffects =
				create_range_config_instance_width(DEPTH_EFFECTS,OPTION_TOOLTIP_DEPTH_EFFECTS,0,3,1),
				graphicsLightingQuality =
				create_range_config_instance_width(LIGHTING_QUALITY,OPTION_TOOLTIP_LIGHTING_QUALITY,1,3,1),
				graphicsOutlineMode =
				create_range_config_instance_width(OUTLINE_MODE,OPTION_TOOLTIP_OUTLINE_MODE,0,2,1),
				weatherDensity =
				create_range_config_instance_width(WEATHER_DETAIL,OPTION_TOOLTIP_WEATHER_DETAIL,0,3,1),
				graphicsComputeEffects =
				create_range_config_instance_width(COMPUTE_EFFECTS,OPTION_TOOLTIP_COMPUTE_EFFECTS,0,4,1),
			}
		},
		FPS =
		{
			name = "FPS",
			type = "group",
			args =
			{
				maxFPS =
				create_range_config_instance_width(MAXFPS,OPTION_MAXFPS,8,200,1),
				maxFPSBk =
				create_range_config_instance_width(MAXFPSBK,OPTION_MAXFPSBK,8,200,1),
			}
		},
		Screenshot =
		{
			name = L["Screenshot"],
			type = "group",
			args = 
			{
				screenshotFormat =
				create_select_config_instance_width(L.Format,nil,screenshot_formats),
				screenshotQuality =
				create_range_config_instance(QUALITY,L["Note this option only affects JPEG screenshots (TGA screenshots always use lossless quality)."],1,10,1),
			}
		}
	}
}

-- Current Blizzard graphics options that are missing from the original addon.
do
	local args = Graphics.args

	-- FPS / frame limiting
	local fps = args.FPS and args.FPS.args
	if fps then
		if has_cvar("useMaxFPS") then
			fps.useMaxFPS = create_bool_config_instance(
				global_string("MAXFPS_CHECK", "Enable Max Foreground FPS"),
				global_string("OPTION_MAXFPS_CHECK", "Limit the game's foreground frame rate."))
		end
		if has_cvar("useMaxFPSBk") then
			fps.useMaxFPSBk = create_bool_config_instance(
				global_string("MAXFPSBK_CHECK", "Enable Max Background FPS"),
				global_string("OPTION_MAXFPSBK_CHECK", "Limit the game's background frame rate."))
		end
		if has_cvar("useTargetFPS") then
			fps.useTargetFPS = create_bool_config_instance(
				global_string("TARGETFPS", "Enable Target FPS"),
				global_string("OPTION_TARGETFPS_CHECK", "Limit the game to a target frame rate."))
		end
		if has_cvar("targetFPS") then
			fps.targetFPS = create_range_config_instance_width(
				global_string("TARGETFPS", "Target FPS"),
				global_string("OPTION_TARGETFPS_CHECK", "Target frame rate limit."),
				8, 200, 1)
		end
	end

	-- Textures / resampling / sharpening
	local textures = args.Textures and args.Textures.args
	if textures then
		if has_cvar("useHighResTextures") then
			textures.useHighResTextures = create_bool_config_instance(
				global_string("OPTION_HD_TEXTURES", "High-Resolution Textures"),
				global_string("OPTION_TOOLTIP_HD_TEXTURES", "Use high-resolution textures if installed."))
		end
	end
	local ssaa = args.Anti_Aliasing and args.Anti_Aliasing.args and args.Anti_Aliasing.args.SSAA
	if ssaa and ssaa.args then
		if has_cvar("ResampleSharpness") then
			ssaa.args.ResampleSharpness = create_range_config_instance_width(
				global_string("RESAMPLE_SHARPNESS", "Resample Sharpness"),
				global_string("OPTION_TOOLTIP_SHARPNESS", "Sharpening strength applied while resampling."),
				0, 2, 0.1)
		end
		if has_cvar("ResampleAlwaysSharpen") then
			ssaa.args.ResampleAlwaysSharpen = create_bool_config_instance(
				global_string("ALWAYS_SHARPEN", "Always Sharpen"),
				global_string("OPTION_TOOLTIP_ALWAYS_SHARPEN", "Always apply sharpening while resampling."))
		end
	end

	-- Effects / color / bloom / spell density
	local effects = args.Effects and args.Effects.args
	if effects then
		if has_cvar("Contrast") then
			effects.Contrast = create_range_config_instance_width(
				global_string("OPTION_CONTRAST", "Contrast"),
				global_string("OPTION_TOOLTIP_CONTRAST", "Adjusts the contrast of the scene."),
				0, 100, 1)
		end
		if has_cvar("Brightness") then
			effects.Brightness = create_range_config_instance_width(
				global_string("OPTIONS_BRIGHTNESS", "Brightness"),
				global_string("OPTION_TOOLTIP_BRIGHTNESS", "Adjusts the brightness of the scene."),
				0, 100, 1)
		end
		if has_cvar("bloomUserMult") then
			effects.bloomUserMult = create_range_config_instance_width(
				global_string("BLOOM_MULT", "Bloom"),
				global_string("OPTION_TOOLTIP_BLOOM_MULT", "Adjusts the bloom intensity."),
				0, 1, 0.2)
		end
		if has_cvar("graphicsSpellDensity") then
			effects.graphicsSpellDensity = create_range_config_instance_width(
				SPELL_DENSITY or global_string("SPELL_DENSITY", "Spell Density"),
				OPTION_TOOLTIP_SPELL_DENSITY,
				0, 2, 1)
		end
		if has_cvar("graphicsPBRLiquidDetail") then
			effects.graphicsPBRLiquidDetail = create_select_config_instance_width_zero_start(
				global_string("PBR_LIQUID_DETAIL", "PBR Liquid Detail"),
				nil,
				{
					global_string("VIDEO_OPTIONS_LOW", "Low"),
					global_string("VIDEO_OPTIONS_HIGH", "High"),
					global_string("VIDEO_OPTIONS_ULTRA", "Ultra"),
				},
				"full")
		end
		if has_cvar("graphicsLightMode") then
			effects.graphicsLightMode = create_select_config_instance_width_zero_start(
				global_string("LIGHTING_MODE", "Lighting Mode"),
				nil,
				{
					global_string("VIDEO_OPTIONS_FAIR", "Fair"),
					global_string("VIDEO_OPTIONS_MEDIUM", "Medium"),
					global_string("VIDEO_OPTIONS_HIGH", "High"),
					global_string("VIDEO_OPTIONS_ULTRA", "Ultra"),
				},
				"full")
		end
	end

	-- Advanced rendering / performance options
	local advanced_args = {}
	if has_cvar("LowLatencyMode") then
		advanced_args.LowLatencyMode = create_select_config_instance_width_zero_start(
			global_string("LOW_LATENCY_MODE", "Low Latency Mode"),
			global_string("OPTION_TOOLTIP_LOW_LATENCY_MODE", "Controls low-latency rendering mode."),
			{
				global_string("GX_ADAPTER_AUTO_DETECT", "Auto"),
				global_string("VIDEO_OPTIONS_DISABLED", "Disabled"),
				global_string("VIDEO_OPTIONS_BUILTIN", "Built-In"),
				global_string("VIDEO_OPTIONS_NVIDIA_REFLEX", "NVIDIA Reflex"),
				global_string("VIDEO_OPTIONS_NVIDIA_REFLEX_BOOST", "NVIDIA Reflex + Boost"),
				global_string("VIDEO_OPTIONS_INTEL_XELL", "Intel XeLL"),
			},
			"full")
	end
	if has_cvar("vrsValar") then
		advanced_args.vrsValar = create_select_config_instance_width_zero_start(
			global_string("VRS_MODE", "VRS Mode"),
			global_string("OPTION_TOOLTIP_VRS_MODE", "Variable Rate Shading mode."),
			{
				global_string("VIDEO_OPTIONS_DISABLED", "Disabled"),
				VIDEO_OPTIONS_STANDARD_LABEL,
				VIDEO_OPTIONS_AGGRESSIVE_LABEL,
			},
			"full")
	end
	if has_cvar("gxMaxFrameLatency") then
		advanced_args.gxMaxFrameLatency = {
			name = global_string("TRIPLE_BUFFER", "Triple Buffering"),
			desc = global_string("OPTION_TOOLTIP_TRIPLE_BUFFER", "Enable triple buffering."),
			type = "toggle",
			width = "full",
			get = function(info)
				return ControlPanel:GetCVarNumberInstance(info[1], "gxMaxFrameLatency") == 3
			end,
			set = function(info, value)
				ControlPanel:SetCVarInstance(info[1], "gxMaxFrameLatency", value and 3 or 2)
			end,
		}
	end
	if has_cvar("vsync") then
		advanced_args.vsync = create_bool_config_instance(
			global_string("VERTICAL_SYNC", "Vertical Sync"),
			global_string("OPTION_TOOLTIP_VERTICAL_SYNC", "Synchronize the game's frame rate with the display refresh rate."))
	end
	if has_cvar("cameraFov") then
		local fovMin, fovMax = 50, 110
		if type(GetCameraFOVDefaults) == "function" then
			local ok, _, minValue, maxValue = pcall(GetCameraFOVDefaults)
			if ok then
				fovMin = tonumber(minValue) or fovMin
				fovMax = tonumber(maxValue) or fovMax
			end
		end
		advanced_args.cameraFov = create_range_config_instance_width(
			global_string("CAMERA_FOV", "Camera FOV"),
			global_string("OPTION_TOOLTIP_CAMERA_FOV", "Adjusts the camera field of view."),
			fovMin, fovMax, 5)
	end
	if next(advanced_args) ~= nil then
		args.Advanced = {
			name = global_string("ADVANCED_LABEL", "Advanced"),
			type = "group",
			args = advanced_args,
		}
	end

	-- Compatibility / renderer feature toggles
	local compat_args = {}
	if has_cvar("GxCompatOptionalGpuFeatures") then
		compat_args.GxCompatOptionalGpuFeatures = create_bool_config_instance(
			global_string("COMPAT_SETTING_OPTIONAL_GPU_FEATURES", "Optional GPU Features"),
			global_string("OPTION_TOOLTIP_COMPAT_SETTING_OPTIONAL_GPU_FEATURES", "Enable optional GPU features. Requires a graphics restart."))
	end
	if has_cvar("GxCompatAsyncShaderCompilation") then
		compat_args.GxCompatAsyncShaderCompilation = create_bool_config_instance(
			global_string("COMPAT_SETTING_DEVICE_MULTITHREADING", "Async Resource Creation"),
			global_string("OPTION_TOOLTIP_COMPAT_SETTING_DEVICE_MULTITHREADING", "Create rendering resources asynchronously on worker threads. Requires a graphics restart."))
	end
	if has_cvar("GxCompatCommandListMultiThreading") then
		compat_args.GxCompatCommandListMultiThreading = create_bool_config_instance(
			global_string("COMPAT_SETTING_CMDLIST_MULTITHREADING", "Multithreaded Rendering"),
			global_string("OPTION_TOOLTIP_COMPAT_SETTING_CMDLIST_MULTITHREADING", "Build render command lists on worker threads. Requires a graphics restart."))
	end
	if has_cvar("GxCompatWorkSubmitOptimizations") then
		compat_args.GxCompatWorkSubmitOptimizations = create_bool_config_instance(
			global_string("COMPAT_SETTING_ADV_WORK_SUBMIT", "Advanced Work Submit"),
			global_string("OPTION_TOOLTIP_COMPAT_SETTING_ADV_WORK_SUBMIT", "Use advanced GPU work submission optimizations. Requires a graphics restart."))
	end
	if next(compat_args) ~= nil then
		args.Compatibility = {
			name = global_string("COMPATIBILITY_SETTINGS", "Compatibility"),
			desc = global_string("OPTION_TOOLTIP_COMPATIBILITY_SETTINGS", "Compatibility renderer settings. Changes require a graphics restart."),
			type = "group",
			args = compat_args,
		}
	end
end

ControlPanel_Options.Graphics = Graphics
function ControlPanel_Options:CreateGraphics(o)
	return Graphics
end
