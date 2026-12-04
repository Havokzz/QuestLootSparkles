-- Quest Loot Sparkles: the sparkle on lootable quest objects, on or off.
-- The game draws that sparkle only while outline mode is off and
-- outlineModeShowLootEffectWhenDisabled is on, so "on" sets all five values
-- below. "Off" puts back what each one was before this addon changed it.

local ADDON = ...
local PREFIX = "|cffffd100Quest Loot Sparkles:|r "

-- { console variable, its value while the sparkles are on }
local CVARS = {
	{ "outlineModeShowLootEffectWhenDisabled", "1" },
	{ "graphicsOutlineMode", "0" },
	{ "OutlineEngineMode", "0" },
	{ "raidGraphicsOutlineMode", "0" },
	{ "RAIDOutlineEngineMode", "0" },
}

local GetCVar = C_CVar and C_CVar.GetCVar or GetCVar
local SetCVar = C_CVar and C_CVar.SetCVar or SetCVar
local GetCVarDefault = C_CVar and C_CVar.GetCVarDefault or GetCVarDefault

local db

local function Set(name, value)
	if value == nil then return end
	pcall(SetCVar, name, value)
end

-- Sparkles on. The values from before are kept once, for turning them off again.
local function TurnOn()
	if not db.before then
		db.before = {}
		for _, c in ipairs(CVARS) do
			local ok, was = pcall(GetCVar, c[1])
			if ok and was ~= nil then db.before[c[1]] = tostring(was) end
		end
	end
	for _, c in ipairs(CVARS) do Set(c[1], c[2]) end
end

-- Sparkles off: each value as it was before, else the game's default.
local function TurnOff()
	local before = db.before or {}
	for _, c in ipairs(CVARS) do
		local value = before[c[1]]
		if value == nil and GetCVarDefault then
			local ok, default = pcall(GetCVarDefault, c[1])
			if ok then value = default end
		end
		Set(c[1], value)
	end
	db.before = nil
end

local function SetEnabled(on, quiet)
	on = on and true or false
	local changed = db.enabled ~= on
	db.enabled = on
	if on then TurnOn() elseif changed then TurnOff() end
	if not quiet then
		print(PREFIX .. (on and "on." or "off.") .. (changed and " Type /reload if you see no change." or ""))
	end
end

-- Options > AddOns > Quest Loot Sparkles
local function BuildOptions()
	if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterProxySetting
			and Settings.CreateCheckbox and Settings.RegisterAddOnCategory) then
		return
	end
	local category = Settings.RegisterVerticalLayoutCategory("Quest Loot Sparkles")
	local setting = Settings.RegisterProxySetting(category, "QUESTLOOTSPARKLES_ENABLED", Settings.VarType.Boolean,
		"Show quest loot sparkles", true,
		function() return db.enabled end,
		function(value) if value ~= db.enabled then SetEnabled(value) end end)
	Settings.CreateCheckbox(category, setting,
		"Sparkles on quest objects you can loot. Turns the game's outline mode off, since the two can't show together.")
	Settings.RegisterAddOnCategory(category)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
	if event == "ADDON_LOADED" then
		if name ~= ADDON then return end
		QuestLootSparklesDB = QuestLootSparklesDB or {}
		db = QuestLootSparklesDB
		if db.enabled == nil then db.enabled = true end
	elseif event == "PLAYER_LOGIN" then
		-- (set again at each login: the graphics options can turn outline mode back on)
		if db.enabled then TurnOn() end
		pcall(BuildOptions)
	end
end)

SLASH_QUESTLOOTSPARKLES1 = "/qls"
SLASH_QUESTLOOTSPARKLES2 = "/questlootsparkles"
SlashCmdList["QUESTLOOTSPARKLES"] = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if msg == "on" then
		SetEnabled(true)
	elseif msg == "off" then
		SetEnabled(false)
	elseif msg == "" or msg == "toggle" then
		SetEnabled(not db.enabled)
	else
		print(PREFIX .. "currently " .. (db.enabled and "on" or "off") .. ". Use /qls, /qls on or /qls off.")
	end
end
