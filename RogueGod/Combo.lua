local _, ns = ...
local L = ns.L

-- Your combo points, big, under your character: five squares that fill as you build them, all
-- of them turning to the "finish" colour with five, with a glow breathing behind. Forever may hide
-- the points from addons in a fight: then each square's fill is lit by the game itself, through a
-- curve on your points (ns.ComboAlpha). What breathes goes in a frame of its own, as the alpha of a
-- frame that takes a hidden value can't also be animated
local DEFAULT_POINT = { "CENTER", "CENTER", 0, -125 }
local SAMPLE_POINTS = 3
local TEST_STEP = 0.6 -- s between points while you try it: one to five, then five a moment
local TEST_SECONDS = 5

local db, holder
local testStart, testUntil = 0, 0
local pips = {}
local glowFrame, glowBreath

local function Pip(i)
	local p = CreateFrame("Frame", nil, holder)
	p.edge = p:CreateTexture(nil, "BACKGROUND", nil, -1)
	p.edge:SetColorTexture(0, 0, 0, 1)
	p.back = p:CreateTexture(nil, "BACKGROUND")
	p.back:SetColorTexture(0.08, 0.075, 0.05, 0.85)
	-- The fill and its colour at five, each in a frame whose alpha may be a hidden value
	p.fillFrame = CreateFrame("Frame", nil, p)
	p.fillFrame:SetAllPoints(p.back)
	p.fill = p.fillFrame:CreateTexture(nil, "ARTWORK")
	p.fill:SetAllPoints()
	p.shine = p.fillFrame:CreateTexture(nil, "OVERLAY")
	p.shine:SetColorTexture(1, 1, 1, 0.22)
	p.shine:SetPoint("TOPLEFT")
	p.shine:SetPoint("TOPRIGHT")
	p.fullFrame = CreateFrame("Frame", nil, p)
	p.fullFrame:SetAllPoints(p.back)
	p.fullFrame:SetFrameLevel(p.fillFrame:GetFrameLevel() + 1)
	p.full = p.fullFrame:CreateTexture(nil, "ARTWORK")
	p.full:SetAllPoints()
	pips[i] = p
	return p
end

function ns.StyleCombo()
	if not holder then return end
	local size, gap = db.size, db.gap
	local px = ns.OnePixel(holder)
	holder:SetSize(ns.MAX_COMBO * size + (ns.MAX_COMBO - 1) * gap, size)
	for i, p in ipairs(pips) do
		p:SetSize(size, size)
		p:ClearAllPoints()
		p:SetPoint("LEFT", holder, "LEFT", (i - 1) * (size + gap), 0)
		p.back:ClearAllPoints()
		p.back:SetPoint("TOPLEFT", px, -px)
		p.back:SetPoint("BOTTOMRIGHT", -px, px)
		p.edge:SetAllPoints()
		p.fill:SetColorTexture(db.color.r, db.color.g, db.color.b, 1)
		p.full:SetColorTexture(db.full.r, db.full.g, db.full.b, 1)
		p.shine:SetHeight(max(size * 0.15, px))
	end
	glowFrame.glow:SetVertexColor(db.full.r, db.full.g, db.full.b)
	glowFrame.glow:SetSize(holder:GetWidth() + size * 3, size * 3.2)
	ns.UpdateCombo()
end

local function Wanted()
	return db.enabled and ns.IsRogue()
end

local function Testing()
	return GetTime() < testUntil
end

-- The sample's points: three while you move it, building up to five while you try it
local function SamplePoints()
	if Testing() then return min(ns.MAX_COMBO, 1 + floor((GetTime() - testStart) / TEST_STEP)) end
	if ns.unlocked then return SAMPLE_POINTS end
end

-- Shown with a living enemy as your target, in a fight or with points on it
local function Showing()
	if ns.unlocked or Testing() then return Wanted() end
	if not Wanted() or not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	if not hostile or dead then return false end
	if UnitAffectingCombat("player") then return true end
	local points = ns.ComboPoints()
	return points == nil or points > 0
end

function ns.UpdateCombo()
	if not holder then return end
	if not Showing() then
		holder:Hide()
		glowBreath:Stop()
		return
	end
	local known = SamplePoints() or ns.ComboPoints()
	for i, p in ipairs(pips) do
		if known then
			p.fillFrame:SetAlpha(known >= i and 1 or 0)
			p.fullFrame:SetAlpha(known >= ns.MAX_COMBO and 1 or 0)
		else
			p.fillFrame:SetAlpha(ns.ComboAlpha(i))
			p.fullFrame:SetAlpha(ns.ComboAlpha(ns.MAX_COMBO))
		end
	end
	-- The glow at five: its alpha from the points, its breath in the frame inside
	if db.glow and glowFrame.ready then
		glowFrame:Show()
		if known then glowFrame:SetAlpha(known >= ns.MAX_COMBO and 1 or 0) else glowFrame:SetAlpha(ns.ComboAlpha(ns.MAX_COMBO)) end
		if not glowBreath:IsPlaying() then glowBreath:Play() end
	else
		glowFrame:Hide()
		glowBreath:Stop()
	end
	holder:Show()
end

-- /roguegod combo, and the options' button
function ns.TestCombo()
	testStart, testUntil = GetTime(), GetTime() + TEST_SECONDS
	ns.UpdateCombo()
	C_Timer.After(TEST_SECONDS + 0.1, ns.UpdateCombo)
end
ns.commands.combo = ns.TestCombo

-- For the tests
function ns.ComboState()
	return { holder = holder, pips = pips, glow = glowFrame }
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
		db = ns.db.combo
		holder = CreateFrame("Frame", "RogueGodCombo", UIParent)
		holder:SetFrameStrata("MEDIUM")
		holder:Hide()
		glowFrame = CreateFrame("Frame", nil, holder)
		glowFrame:SetAllPoints()
		glowFrame:SetFrameLevel(max(holder:GetFrameLevel() - 1, 0))
		local breath = CreateFrame("Frame", nil, glowFrame)
		breath:SetAllPoints()
		glowFrame.glow = breath:CreateTexture(nil, "BACKGROUND")
		-- A new file needs the game restarted: until then there's no glow rather than a box
		glowFrame.ready = glowFrame.glow:SetTexture(ns.GLOW) ~= false
		glowFrame.glow:SetBlendMode("ADD")
		glowFrame.glow:SetPoint("CENTER")
		glowBreath = breath:CreateAnimationGroup()
		glowBreath:SetLooping("BOUNCE")
		local fade = glowBreath:CreateAnimation("Alpha")
		fade:SetFromAlpha(0.35)
		fade:SetToAlpha(0.9)
		fade:SetDuration(0.6)
		for i = 1, ns.MAX_COMBO do Pip(i) end
		-- While you try it, the points build up
		holder:SetScript("OnUpdate", function()
			if Testing() then ns.UpdateCombo() end
		end)
		ns.Movable(holder, "combo", DEFAULT_POINT, L.COMBO_NAME)
		table.insert(ns.refreshers, ns.StyleCombo)
		Listen("UNIT_POWER_FREQUENT", "player")
		Listen("UNIT_POWER_UPDATE", "player")
		Listen("UNIT_MAXPOWER", "player")
		Listen("PLAYER_TARGET_CHANGED")
		Listen("COMBO_TARGET_CHANGED")
		Listen("UNIT_HEALTH", "target")
		Listen("PLAYER_REGEN_DISABLED")
		Listen("PLAYER_REGEN_ENABLED")
		ns.StyleCombo()
	else
		ns.UpdateCombo()
	end
end)
