-- Quest Loot Sparkles: the sparkle on lootable quest objects, on or off.
-- The game draws that sparkle only while outline mode is off and
-- outlineModeShowLootEffectWhenDisabled is on, so "on" sets all five values
-- below. "Off" turns the sparkle setting off and puts outline mode back the way
-- it was before this addon changed it.

local ADDON = ...
local PREFIX = "|cffffd100Quest Loot Sparkles:|r "

-- { console variable, its value while the sparkles are on }
local SPARKLE = "outlineModeShowLootEffectWhenDisabled"
local CVARS = {
	{ SPARKLE, "1" },
	{ "graphicsOutlineMode", "0" },
	{ "OutlineEngineMode", "0" },
	{ "raidGraphicsOutlineMode", "0" },
	{ "RAIDOutlineEngineMode", "0" },
}

local GetCVar = C_CVar and C_CVar.GetCVar or GetCVar
local SetCVar = C_CVar and C_CVar.SetCVar or SetCVar

local CHECK_EVERY = 2 -- seconds between looks at the settings while the sparkles are on
local FIGHT_MOST, FIGHT_TIME = 5, 60 -- this many fixes within this many seconds: something else keeps changing them

local db
local fixes, gaveUp, told = {}, false, false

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

-- Sparkles off: the sparkle setting always goes to 0 (it may have been on before this
-- addon, from another addon or a console command), and outline mode goes back as it was.
local function TurnOff()
	for name, value in pairs(db.before or {}) do
		if name ~= SPARKLE then Set(name, value) end
	end
	Set(SPARKLE, "0")
	db.before = nil
end

-- A graphics preset (or another addon) can change the settings while you play: put them
-- back. An outline mode it picked is kept for when the sparkles are turned off. Gives up
-- when something keeps changing them back, so the two don't fight all session.
local function KeepOn()
	if not db.enabled or gaveUp or InCombatLockdown() then return end
	local changed = false
	for _, c in ipairs(CVARS) do
		local ok, now = pcall(GetCVar, c[1])
		if ok and now ~= nil and tostring(now) ~= c[2] then
			changed = true
			if c[1] ~= SPARKLE then db.before[c[1]] = tostring(now) end
			Set(c[1], c[2])
		end
	end
	if not changed then return end
	local at = GetTime()
	table.insert(fixes, at)
	if #fixes > FIGHT_MOST then table.remove(fixes, 1) end
	if #fixes == FIGHT_MOST and at - fixes[1] <= FIGHT_TIME then
		gaveUp = true
		print(PREFIX .. "something keeps changing the sparkle settings, so I've stopped putting them back. "
			.. "Check for another addon with a sparkle or outline switch, then type /qls on.")
	elseif not told then
		told = true
		print(PREFIX .. "a graphics change turned the sparkles off, so I turned them back on. "
			.. "Type /qls off if you don't want them.")
	end
end

-- (the game stops drawing the sparkles only once it's restarted; /reload isn't enough)
local function SetEnabled(on)
	db.enabled = on
	fixes, gaveUp = {}, false
	if on then TurnOn() else TurnOff() end
	print(PREFIX .. (on and "on." or "off. Restart the game to clear the sparkles (/reload isn't enough)."))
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
		"Sparkles on quest objects you can loot, and on quest givers. Turns the game's outline mode off, since the "
		.. "two can't show together. After turning this off, restart the game to clear the sparkles.")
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
		if db.enabled then TurnOn() end
		C_Timer.NewTicker(CHECK_EVERY, KeepOn)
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
