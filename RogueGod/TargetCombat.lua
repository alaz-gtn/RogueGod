local _, ns = ...
local L = ns.L

-- Is your enemy in combat? Small crossed swords at the top right of your target's nameplate while it
-- is: out of combat, Vanish and Stealth can take you to a Sap. An idea from a guild player for PvP,
-- so by default only for enemy players. Forever's documentation doesn't mark UnitAffectingCombat as
-- hidden, but if the game ever keeps it from the addon, the game itself shows or hides the swords
-- (SetAlphaFromBoolean on the frame they sit in), as Kick's warning does
local DEFAULT_POINT = { "CENTER", "CENTER", 90, 170 }
local SWORDS = "Interface\\CharacterFrame\\UI-StateIcon" -- the game's own combat swords
local SWORDS_COORDS = { 0.5, 1, 0, 0.484375 }
local POLL = 0.25
local TEST_SECONDS = 4

local db
local frame, spot
local sampleUntil = 0

local function Plate()
	if db.anchor ~= "plate" or ns.unlocked or GetTime() < sampleUntil then return end
	return C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit("target")
end

local function PlateBar(p)
	local unitFrame = p.UnitFrame
	local bar = unitFrame and (unitFrame.healthBar
		or unitFrame.HealthBarsContainer and unitFrame.HealthBarsContainer.healthBar)
	return bar or p
end

local function Place()
	local plate = Plate()
	if frame.plate == (plate or false) then return end
	frame:ClearAllPoints()
	if plate then
		frame:SetPoint("BOTTOM", PlateBar(plate), "TOPRIGHT", 0, 2)
	else
		frame:SetPoint("CENTER", spot)
	end
	frame.plate = plate or false
end

-- A living enemy, and a player unless you want every enemy
local function Wanted()
	if not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	if not hostile or dead then return false end
	if db.playersOnly then
		local player = UnitIsPlayer and UnitIsPlayer("target")
		if ns.IsSecret(player) then return true end
		return player and true or false
	end
	return true
end

function ns.StyleTargetCombat()
	if not frame then return end
	frame:SetSize(db.size, db.size)
	frame.plate = nil
	ns.UpdateTargetCombat()
end

function ns.UpdateTargetCombat()
	if not frame then return end
	-- Every ...God addon loads for every character: only a rogue sees it
	local show, fighting = false, true
	if db.enabled and ns.IsRogue() then
		if ns.unlocked or GetTime() < sampleUntil then
			show = true
		elseif Wanted() then
			fighting = UnitAffectingCombat("target")
			-- A hidden answer is never compared: it goes to the game
			show = ns.IsSecret(fighting) or fighting == true
		end
	end
	if not show then
		frame:Hide()
		return
	end
	Place()
	frame.inner:SetAlpha(1)
	if ns.IsSecret(fighting) then pcall(frame.inner.SetAlphaFromBoolean, frame.inner, fighting, 1, 0) end
	frame:Show()
end

-- /roguegod combat, and the options' button: the swords a moment
function ns.TestTargetCombat()
	sampleUntil = GetTime() + TEST_SECONDS
	frame.plate = nil
	ns.UpdateTargetCombat()
	C_Timer.After(TEST_SECONDS + 0.1, function()
		frame.plate = nil
		ns.UpdateTargetCombat()
	end)
end
ns.commands.combat = ns.TestTargetCombat
ns.commands.combate = ns.TestTargetCombat

-- For the tests
function ns.TargetCombatState()
	return { frame = frame, spot = spot }
end

local events = CreateFrame("Frame")
local function Listen(event, unit)
	if unit then
		pcall(events.RegisterUnitEvent, events, event, unit)
	else
		pcall(events.RegisterEvent, events, event)
	end
end
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.targetCombat
		spot = CreateFrame("Frame", "RogueGodTargetCombatSpot", UIParent)
		spot:SetSize(40, 40)
		ns.Movable(spot, "targetCombat", DEFAULT_POINT, L.TARGET_COMBAT_NAME)
		frame = CreateFrame("Frame", "RogueGodTargetCombat", UIParent)
		frame:SetFrameStrata("HIGH")
		frame:Hide()
		-- The swords in a frame inside, whose alpha the game may set from a hidden answer
		frame.inner = CreateFrame("Frame", nil, frame)
		frame.inner:SetAllPoints()
		frame.icon = frame.inner:CreateTexture(nil, "ARTWORK")
		frame.icon:SetAllPoints()
		frame.icon:SetTexture(SWORDS)
		frame.icon:SetTexCoord(unpack(SWORDS_COORDS))
		table.insert(ns.refreshers, ns.StyleTargetCombat)
		Listen("PLAYER_TARGET_CHANGED")
		Listen("UNIT_FLAGS", "target")
		Listen("UNIT_HEALTH", "target")
		Listen("NAME_PLATE_UNIT_ADDED")
		Listen("NAME_PLATE_UNIT_REMOVED")
		-- Going in and out of combat may come with no event the addon hears: a look now and then
		-- while you have a target
		local waited = 0
		self:SetScript("OnUpdate", function(_, elapsed)
			waited = waited + elapsed
			if waited < POLL then return end
			waited = 0
			if UnitExists("target") or frame:IsShown() then ns.UpdateTargetCombat() end
		end)
		ns.StyleTargetCombat()
		return
	elseif event == "PLAYER_TARGET_CHANGED" or event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		frame.plate = nil
	end
	ns.UpdateTargetCombat()
end)
