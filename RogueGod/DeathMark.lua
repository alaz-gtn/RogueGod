local _, ns = ...
local L = ns.L

-- Death Mark (Forever's Subtlety finisher, level 40): it marks your target, stores part of the
-- damage you deal and lets it go after 6 seconds. While your mark is on your target: its icon, the
-- seconds until it goes off, big, and a glow breathing faster as it nears. The debuff is secret in
-- combat, so the game shows it itself: an aura container on your target's debuffs, only yours
-- (HARMFUL|PLAYER, as ForeverAuras's Own Only), with the drawing inside its button
local SPELLS = { 1316709, 1325756, 1325757, 1325758 } -- its four ranks (Wowhead's Forever data)
ns.DEATH_MARK_SPELLS = SPELLS
local DEFAULT_POINT = { "CENTER", "CENTER", 150, 20 } -- at your right, clear of Riposte and the pulse
local SECONDS = 6
local TEST_SECONDS = 6

local db
local place, holder, container, dressed
local sample, sampleUntil, sampleStart = nil, 0, 0
local pending

-- The drawing: a glow, the icon with a thin black edge, the seconds over it
local function Draw(parent)
	local a = {}
	a.glowFrame = CreateFrame("Frame", nil, parent)
	a.glowFrame:SetAllPoints()
	a.glow = a.glowFrame:CreateTexture(nil, "BACKGROUND")
	a.glow:SetTexture(ns.GLOW)
	a.glow:SetBlendMode("ADD")
	a.glow:SetPoint("CENTER")
	a.glow:SetAlpha(0)
	a.edge = parent:CreateTexture(nil, "BORDER")
	a.edge:SetColorTexture(0, 0, 0, 1)
	a.icon = parent:CreateTexture(nil, "ARTWORK")
	a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	a.icon:SetTexture(ns.SpellIcon(SPELLS[1], "Interface\\Icons\\Ability_Rogue_FeignDeath"))
	a.timer = parent:CreateFontString(nil, "OVERLAY")
	a.timer:SetPoint("CENTER", a.icon, "CENTER", 0, 0)
	-- A font from the start: the game may write the seconds before the addon styles it
	ns.UseFont(a.timer, nil, 20, "THICKOUTLINE")
	-- Breathing while the mark is on. The group hangs from the button itself, as the game wants
	a.breath = parent:CreateAnimationGroup()
	a.breath:SetLooping("REPEAT")
	local up = a.breath:CreateAnimation("Alpha")
	up:SetTarget(a.glow)
	up:SetFromAlpha(0.25)
	up:SetToAlpha(0.9)
	up:SetDuration(0.5)
	up:SetOrder(1)
	local down = a.breath:CreateAnimation("Alpha")
	down:SetTarget(a.glow)
	down:SetFromAlpha(0.9)
	down:SetToAlpha(0.25)
	down:SetDuration(0.5)
	down:SetOrder(2)
	return a
end

local function Fit(a, parent)
	local size = db.size
	local px = ns.OnePixel(parent)
	a.icon:ClearAllPoints()
	a.icon:SetPoint("CENTER", parent, "CENTER")
	a.icon:SetSize(size, size)
	a.edge:ClearAllPoints()
	a.edge:SetPoint("TOPLEFT", a.icon, -px, px)
	a.edge:SetPoint("BOTTOMRIGHT", a.icon, px, -px)
	a.glow:SetSize(size * 2.6, size * 2.6)
	a.glow:SetVertexColor(db.color.r, db.color.g, db.color.b)
	ns.UseFont(a.timer, ns.FONTS[ns.db.range.font], db.timerSize, "THICKOUTLINE")
	a.timer:SetTextColor(1, 1, 1)
end

-- The game's button: the drawing goes in, the breath to the game, and it writes the seconds
local function Dress(button)
	button:SetAllPoints(holder)
	button:EnableMouse(false)
	local a = Draw(button)
	a.button = button
	dressed = a
	Fit(a, button)
	a.ready = pcall(button.AddAuraShownAnimation, button, a.breath)
	if not ns.BindSeconds(button, a.timer) then a.timer:Hide() end
end

local function Box()
	return db.size * 2.6
end

-- Built out of combat once you know Death Mark
local function Build()
	if InCombatLockdown() then
		pending = true
		return
	end
	if container or not (ns.IsRogue() and place and ns.Knows(SPELLS)) then return end
	local spells = {}
	for _, id in ipairs(SPELLS) do spells[id] = true end
	local box = CreateFrame("Frame", nil, UIParent)
	box:SetFrameStrata("MEDIUM")
	box:SetSize(Box(), Box())
	box:SetPoint("CENTER", place, "CENTER")
	holder = box
	-- Only your own mark; a game that won't take that gets any rogue's
	container = ns.AuraContainer(box, "RogueGodDeathMark", "HARMFUL|PLAYER", spells, "target", Dress)
		or ns.AuraContainer(box, "RogueGodDeathMark", "HARMFUL", spells, "target", Dress)
	if not container then
		holder = nil
		box:Hide()
		return
	end
	ns.StyleDeathMark()
end

-- Samples only for a rogue: with another class nothing of this addon shows
local function Sampling()
	return ((ns.unlocked and db.enabled) or GetTime() < sampleUntil) and ns.IsRogue()
end

function ns.UpdateDeathMark()
	if not place then return end
	local sampling = Sampling()
	sample:SetShown(sampling and true or false)
	if sampling then
		local left = SECONDS - (GetTime() - sampleStart) % SECONDS
		sample.art.timer:SetText(format("%d", ceil(left)))
		sample.art.glow:SetAlpha(0.3 + 0.5 * (1 - left / SECONDS))
	end
end

function ns.StyleDeathMark()
	if not place then return end
	-- The place the game's box hangs from waits for the end of a fight too
	if InCombatLockdown() then
		pending = true
	else
		place:SetSize(Box(), Box())
		sample:SetAllPoints(place)
		Fit(sample.art, sample)
		if holder then
			holder:SetSize(Box(), Box())
			holder:SetShown(db.enabled and true or false)
			-- The game's button may refuse it once dressed: then it keeps how it looked
			if dressed then pcall(Fit, dressed, dressed.button) end
		end
	end
	ns.UpdateDeathMark()
end

function ns.TestDeathMark()
	sampleUntil, sampleStart = GetTime() + TEST_SECONDS, GetTime()
	ns.UpdateDeathMark()
	C_Timer.After(TEST_SECONDS + 0.1, ns.UpdateDeathMark)
end

local function Report()
	ns.TestDeathMark()
	local name = ns.SpellName(SPELLS[1]) or "Death Mark"
	if not ns.Knows(SPELLS) then
		ns.Print(format(L.DEATH_MARK_UNKNOWN, name))
	elseif not container then
		ns.Print(format(L.DEATH_MARK_NOT_READY, name))
	else
		ns.Print(format(L.DEATH_MARK_WATCHING, name))
	end
end
ns.commands.deathmark = Report
ns.commands.marca = Report

-- For the tests
function ns.DeathMarkState()
	return { place = place, holder = holder, container = container, dressed = dressed, sample = sample }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.deathMark
		place = CreateFrame("Frame", "RogueGodDeathMark", UIParent)
		place:SetSize(Box(), Box())
		ns.Movable(place, "deathMark", DEFAULT_POINT, L.DEATH_MARK_NAME)
		sample = CreateFrame("Frame", nil, place)
		sample:SetAllPoints(place)
		sample.art = Draw(sample)
		sample:Hide()
		sample:SetScript("OnUpdate", ns.UpdateDeathMark)
		table.insert(ns.refreshers, ns.StyleDeathMark)
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		pcall(self.RegisterEvent, self, "PLAYER_TARGET_CHANGED")
		Build()
		ns.StyleDeathMark()
	elseif event == "SPELLS_CHANGED" then
		Build()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then
			pending = false
			Build()
			ns.StyleDeathMark()
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		-- The game reads a unit's auras again only when they change: a new target is read now, as
		-- HunterGod's Freezing Trap does for its nameplates
		if container then pcall(container.UpdateAllAuras, container) end
	end
end)
