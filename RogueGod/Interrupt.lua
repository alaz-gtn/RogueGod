local _, ns = ...
local L = ns.L

-- Kick when it counts: while your target is casting or channelling something Kick can cut, Kick is
-- ready and it's in melee reach, Kick's icon glows at the right of its nameplate (or on your spot
-- without one). Forever may hide what the target casts in a fight (UnitCastingInfo is secret then),
-- but not that it is casting: a hidden name is still a name, and the cast bar's number is never
-- hidden. Whether it can be cut is hidden in a fight too: then the game itself shows or hides the
-- icon (SetAlphaFromBoolean on the frame it sits in), as MageGod's Counterspell and ShamanGod do.
-- Kick's cooldown running (isActive) isn't hidden; its energy cost (IsSpellUsable) isn't either,
-- according to Forever's documentation
local KICK = { 1766 }
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 170 }
local POLL = 0.1
local TEST_SECONDS = 4

local db
local frame, spot
local spell, spellName -- the Kick you know
local sampleUntil = 0

local function Resolve()
	spell = ns.KnownSpell(KICK)
	spellName = spell and ns.SpellName(spell)
end

-- Is the target casting (or channelling)? And can it be cut: true or false when the game says, or
-- its hidden "can't be cut" as it comes, for the game itself to use (never compared here)
local function Casting()
	if not UnitExists("target") then return false end
	for _, read in ipairs({ UnitCastingInfo, UnitChannelInfo }) do
		if read then
			-- notInterruptible and the cast bar's number (never hidden) sit in different places for
			-- a cast (8th, 10th) and a channel (7th, 11th)
			local ok, name, _, _, _, _, _, a7, a8, _, a10, a11 = pcall(read, "target")
			if ok then
				local locked, castBar
				if read == UnitCastingInfo then locked, castBar = a8, a10 else locked, castBar = a7, a11 end
				-- A hidden name is never compared: only its being there counts
				if ns.IsSecret(name) or name ~= nil or (not ns.IsSecret(castBar) and castBar ~= nil) then
					if ns.IsSecret(locked) then return true, locked end
					return true, locked ~= true
				end
			end
		end
	end
	return false
end

-- Kick ready: learnt, off cooldown, energy enough
local function Ready()
	if not spellName then return false end
	local info = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(spellName)
	if type(info) == "table" and not ns.IsSecret(info) then
		local active = info.isActive
		if active ~= nil and not ns.IsSecret(active) and active then
			-- Its own cooldown, not the global one (a second): the global one doesn't count
			local duration = info.duration
			if duration == nil or ns.IsSecret(duration) or duration > 1.6 then return false end
		end
	end
	if C_Spell.IsSpellUsable then
		local ok, usable = pcall(C_Spell.IsSpellUsable, spellName)
		if ok and usable == false and not ns.IsSecret(usable) then return false end
	end
	return true
end

local function Enemy()
	if not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	return hostile and not dead
end

local function Plate()
	if ns.unlocked or GetTime() < sampleUntil then return end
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
		frame:SetPoint("LEFT", PlateBar(plate), "RIGHT", 8, 0)
	else
		frame:SetPoint("CENTER", spot)
	end
	frame.plate = plate or false
end

function ns.StyleInterrupt()
	if not frame then return end
	local size = db.size
	frame:SetSize(size, size)
	local px = ns.OnePixel(frame)
	frame.edge:ClearAllPoints()
	frame.edge:SetPoint("TOPLEFT", -px, px)
	frame.edge:SetPoint("BOTTOMRIGHT", px, -px)
	frame.glow:SetSize(size * 2.2, size * 2.2)
	frame.glow:SetVertexColor(1, 0.957, 0.408)
	frame.icon:SetTexture(ns.SpellIcon(spell or KICK[1], "Interface\\Icons\\Ability_Kick"))
	frame.plate = nil
	ns.UpdateInterrupt()
end

function ns.UpdateInterrupt()
	if not frame then return end
	local show, cuttable = false, true
	if (ns.unlocked or GetTime() < sampleUntil) and db.enabled and ns.IsRogue() then
		show = true
	elseif db.enabled and ns.IsRogue() and spell and Enemy() then
		local casting
		casting, cuttable = Casting()
		-- A secret can't be compared: only a plain "can't be cut" hides it here
		show = casting and (ns.IsSecret(cuttable) or cuttable) and Ready() and ns.RangeState
			and ns.RangeState("target") == "melee" and true or false
	end
	if show then
		Place()
		-- Whether it can be cut, as the game says even when it keeps it from the addon: the game shows
		-- or hides the icon itself (the secret is "can't be cut": true hides it)
		frame.inner:SetAlpha(1)
		if ns.IsSecret(cuttable) then pcall(frame.inner.SetAlphaFromBoolean, frame.inner, cuttable, 0, 1) end
		frame:Show()
		if not frame.breath:IsPlaying() then frame.breath:Play() end
	else
		frame.breath:Stop()
		frame:Hide()
	end
end

function ns.TestInterrupt()
	sampleUntil = GetTime() + TEST_SECONDS
	frame.plate = nil
	ns.UpdateInterrupt()
	C_Timer.After(TEST_SECONDS + 0.1, function()
		frame.plate = nil
		ns.UpdateInterrupt()
	end)
end
ns.commands.interrupt = ns.TestInterrupt
ns.commands.interrumpir = ns.TestInterrupt

-- For the tests
function ns.InterruptState()
	return { frame = frame, spot = spot, spell = spell }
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
		db = ns.db.interrupt
		spot = CreateFrame("Frame", "RogueGodInterruptSpot", UIParent)
		spot:SetSize(60, 60)
		ns.Movable(spot, "interrupt", DEFAULT_POINT, L.INTERRUPT_NAME)
		frame = CreateFrame("Frame", "RogueGodInterrupt", UIParent)
		frame:SetFrameStrata("HIGH")
		frame:Hide()
		-- Everything in a frame inside, whose alpha the game may set from a hidden "can't be cut"
		frame.inner = CreateFrame("Frame", nil, frame)
		frame.inner:SetAllPoints()
		-- A glow breathing behind the icon, in a frame of its own: the breath can't share the frame
		-- that takes the hidden alpha
		local glowFrame = CreateFrame("Frame", nil, frame.inner)
		glowFrame:SetAllPoints()
		frame.glow = glowFrame:CreateTexture(nil, "BACKGROUND")
		frame.glow:SetTexture("Interface\\Cooldown\\star4")
		frame.glow:SetBlendMode("ADD")
		frame.glow:SetPoint("CENTER")
		frame.breath = glowFrame:CreateAnimationGroup()
		frame.breath:SetLooping("BOUNCE")
		local fade = frame.breath:CreateAnimation("Alpha")
		fade:SetFromAlpha(0.4)
		fade:SetToAlpha(1)
		fade:SetDuration(0.35)
		frame.edge = frame.inner:CreateTexture(nil, "BORDER")
		frame.edge:SetColorTexture(0, 0, 0, 1)
		frame.icon = frame.inner:CreateTexture(nil, "ARTWORK")
		frame.icon:SetAllPoints()
		frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		Resolve()
		table.insert(ns.refreshers, ns.StyleInterrupt)
		Listen("PLAYER_TARGET_CHANGED")
		Listen("SPELLS_CHANGED")
		Listen("SPELL_UPDATE_COOLDOWN")
		Listen("NAME_PLATE_UNIT_ADDED")
		Listen("NAME_PLATE_UNIT_REMOVED")
		for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
			"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
			"UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
			Listen(e, "target")
		end
		-- Moving in and out of reach and the energy coming back say nothing: a look every tenth of a
		-- second while you have an enemy targeted
		local waited = 0
		self:SetScript("OnUpdate", function(_, elapsed)
			waited = waited + elapsed
			if waited < POLL then return end
			waited = 0
			if UnitExists("target") or frame:IsShown() then ns.UpdateInterrupt() end
		end)
		ns.StyleInterrupt()
		return
	elseif event == "SPELLS_CHANGED" then
		Resolve()
		ns.StyleInterrupt()
		return
	elseif event == "PLAYER_TARGET_CHANGED" or event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		frame.plate = nil
	end
	ns.UpdateInterrupt()
end)
