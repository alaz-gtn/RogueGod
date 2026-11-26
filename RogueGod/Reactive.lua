local _, ns = ...
local L = ns.L

-- Riposte (Combat talent): after you parry, its icon pops up big in the middle and (unless you say
-- otherwise) stays while you can use it; grey while you lack the energy. It leaves no buff, so an
-- aura container can't show it, but whether a spell can be cast (C_Spell.IsSpellUsable) isn't hidden
-- in combat according to Forever's documentation (WarriorGod does Overpower this way). Its own
-- cooldown is told apart from the global one as Blink's is in MageGod. WarriorGod's Reactive.lua,
-- for the rogue
local ABILITIES = {
	{ key = "riposte", ids = { 14251 }, cooldown = 6 },
}
ns.REACTIVE = ABILITIES
local byKey = {}
for _, a in ipairs(ABILITIES) do byKey[a.key] = a end
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 120 }
local GAP = 12
local POLL = 0.1
-- It pops in, holds, and (when it doesn't stay) fades while it grows; when you can't use it any
-- more it goes quickly
local POP, HOLD, FADE, OUT = 0.12, 0.3, 0.55, 0.15
local SHINE = 0.5
local STAR = "Interface\\Cooldown\\star4"
local TEST_SECONDS = 3

local db
local place
local testUntil = 0

local function Learn()
	for _, a in ipairs(ABILITIES) do
		a.name = ns.SpellName(a.ids[1])
		a.known = ns.Knows(a.ids)
	end
end

-- Can you cast it now? true, "power" when only the energy is missing, false, or nil when the game
-- won't say
local function Usable(a)
	if not (a.name and C_Spell and C_Spell.IsSpellUsable) then return nil end
	local ok, usable, noPower = pcall(C_Spell.IsSpellUsable, a.name)
	if not ok or ns.IsSecret(usable) or ns.IsSecret(noPower) or usable == nil then return nil end
	if usable then return true end
	return noPower and "power" or false
end

-- Is it cooling down after you used it? The global cooldown doesn't count. When the game won't say
-- which it is, it's its own if you cast it lately
local function OwnCooldown(a)
	local info = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(a.name)
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active, duration = info.isActive, info.duration
	if active == nil or ns.IsSecret(active) then
		if duration == nil or ns.IsSecret(duration) then return nil end
		active = duration > 0
	end
	if not active then return false end
	if duration ~= nil and not ns.IsSecret(duration) then return duration > 1.6 end
	local gcd = info.isOnGCD
	if gcd ~= nil and not ns.IsSecret(gcd) then return not gcd end
	return a.castAt ~= nil and GetTime() - a.castAt < a.cooldown
end

local function Enemy()
	if not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	return hostile and not dead
end

local function Wanted(a)
	return db.enabled and db[a.key] and a.known and ns.IsRogue()
end

-- Ready: true, "power" (ready but for the energy), or false
local function Ready(a)
	if not Wanted(a) or not Enemy() then return false end
	local usable = Usable(a)
	if not usable then return false end
	if OwnCooldown(a) == true then return false end
	return usable
end

local function Draw(a)
	local art = {}
	art.box = CreateFrame("Frame", nil, place)
	art.box:SetPoint("CENTER")
	art.shine = art.box:CreateTexture(nil, "BACKGROUND")
	art.shine:SetPoint("CENTER")
	art.shine:SetTexture(STAR)
	art.shine:SetBlendMode("ADD")
	art.shine:SetAlpha(0)
	art.edge = art.box:CreateTexture(nil, "BORDER")
	art.edge:SetColorTexture(0, 0, 0, 1)
	art.icon = art.box:CreateTexture(nil, "ARTWORK")
	art.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	art.box:Hide()
	a.art = art
end

-- How it looks t seconds after it came: its alpha, its size, the shine and the shine's size; nil
-- once it has faded
local function Pop(t, stays)
	local alpha, scale
	if t < POP then
		alpha, scale = t / POP, 0.6 + 0.4 * t / POP
	elseif stays or t < POP + HOLD then
		alpha, scale = 1, 1
	else
		local f = (t - POP - HOLD) / FADE
		if f >= 1 then return end
		alpha, scale = 1 - f, 1 + 0.3 * f
	end
	local shine = t < SHINE and (1 - t / SHINE) * 0.9 or 0
	return alpha, scale, shine, 0.8 + 1.2 * min(t / SHINE, 1)
end

-- How it looks now; nil when it's gone
local function Look(a, now)
	if a.readyAt then
		return Pop(now - a.readyAt, a.stays)
	elseif a.goneAt then
		local t = now - a.goneAt
		if t >= OUT then
			a.goneAt = nil
			return
		end
		return a.goneAlpha * (1 - t / OUT), 1, 0, 1
	end
end

local function Paint(a, x, alpha, scale, shine, shineScale)
	local art, size = a.art, db.size
	art.box:ClearAllPoints()
	art.box:SetPoint("CENTER", place, "CENTER", x, 0)
	art.box:SetSize(size * scale, size * scale)
	art.box:SetAlpha(alpha * db.alpha / 100)
	local px = ns.OnePixel(place)
	art.edge:ClearAllPoints()
	art.edge:SetPoint("TOPLEFT", art.box, "TOPLEFT", -px, px)
	art.edge:SetPoint("BOTTOMRIGHT", art.box, "BOTTOMRIGHT", px, -px)
	art.icon:SetAllPoints(art.box)
	art.icon:SetTexture(ns.SpellIcon(a.ids[1]))
	-- Grey while only the energy is missing
	art.icon:SetDesaturated(a.ready == "power")
	art.shine:SetVertexColor(db.color.r, db.color.g, db.color.b)
	art.shine:SetAlpha(shine * db.alpha / 100)
	art.shine:SetSize(size * 1.6 * shineScale, size * 1.6 * shineScale)
	art.box:Show()
end

-- Draws what's up, side by side and centred
local function Redraw()
	local now = GetTime()
	local sample = ns.unlocked or now < testUntil
	local shown = {}
	for _, a in ipairs(ABILITIES) do
		local look
		if sample then
			if not (db.enabled and db[a.key] and ns.IsRogue()) then
				look = nil
			elseif ns.unlocked then
				look = { 1, 1, 0, 1 }
			else
				-- Trying it: it pops as it would in a fight
				local alpha, scale, shine, shineScale = Pop(now - (testUntil - TEST_SECONDS), db.stay)
				look = alpha and { alpha, scale, shine, shineScale }
			end
		else
			local alpha, scale, shine, shineScale = Look(a, now)
			look = alpha and { alpha, scale, shine, shineScale }
		end
		if look then
			shown[#shown + 1] = { a = a, look = look }
		else
			a.art.box:Hide()
		end
	end
	local size = db.size
	local total = #shown * size + max(#shown - 1, 0) * GAP
	local x = (size - total) / 2
	for _, s in ipairs(shown) do
		Paint(s.a, x, unpack(s.look))
		x = x + size + GAP
	end
	place:SetSize(max(total, size), size)
	place:SetShown(#shown > 0 or ns.unlocked)
	return #shown > 0
end

-- Checks each one, and starts or ends its pop
local function Check()
	if not place then return end
	local now = GetTime()
	for _, a in ipairs(ABILITIES) do
		local ready = Ready(a)
		if ready and not a.ready then
			a.readyAt, a.goneAt, a.stays = now, nil, db.stay
		elseif not ready and a.ready then
			local alpha = Look(a, now)
			a.readyAt = nil
			if alpha then a.goneAt, a.goneAlpha = now, alpha end
		end
		a.ready = ready
	end
	Redraw()
end
ns.CheckReactive = Check

function ns.StyleReactive()
	if not place then return end
	for _, a in ipairs(ABILITIES) do a.stays = db.stay end
	Check()
end

-- /roguegod riposte: it pops as in a fight, and what the game says of it
local function Test(quiet)
	if not ns.IsRogue() then return end
	Learn()
	testUntil = GetTime() + TEST_SECONDS
	Redraw()
	C_Timer.After(TEST_SECONDS + 0.1, Check)
	if quiet == true then return end -- the options try it as you change it: no chat for that
	local function Say(v)
		if v == nil then return "?" end
		if v == "power" then return L.REACTIVE_POWER end
		return v and L.YES or L.NO
	end
	for _, a in ipairs(ABILITIES) do
		local name = a.name or a.key
		if not a.known then
			ns.Print(format(L.REACTIVE_NOT_KNOWN, name))
		else
			ns.Print(format(L.REACTIVE_REPORT, name, Say(Usable(a)), Say(OwnCooldown(a))))
		end
	end
end
ns.TestReactive = Test
ns.commands.riposte = function() Test() end

-- For the tests
function ns.ReactiveState(key)
	local a = byKey[key]
	return { place = place, art = a.art, ready = a.ready, readyAt = a.readyAt, goneAt = a.goneAt, known = a.known }
end

local events = CreateFrame("Frame")
-- Events this client may not have: registering one it doesn't know would stop the file here
local function Listen(event, unit)
	if unit then
		pcall(events.RegisterUnitEvent, events, event, unit)
	else
		pcall(events.RegisterEvent, events, event)
	end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN") -- built once
		db = ns.db.reactive
		place = CreateFrame("Frame", "RogueGodReactive", UIParent)
		place:SetFrameStrata("HIGH")
		place:SetSize(db.size, db.size)
		place:Hide()
		for _, a in ipairs(ABILITIES) do Draw(a) end
		-- Every frame while something is up or fading; a check every tenth of a second while you
		-- have an enemy targeted, in case the game says nothing
		local waited = 0
		place:SetScript("OnUpdate", function(_, elapsed)
			waited = waited + elapsed
			if waited >= POLL then
				waited = 0
				Check()
			else
				Redraw()
			end
		end)
		local poller = CreateFrame("Frame")
		local since = 0
		poller:SetScript("OnUpdate", function(_, elapsed)
			since = since + elapsed
			if since < POLL then return end
			since = 0
			if not place:IsShown() and db.enabled and UnitExists("target") then Check() end
		end)
		ns.Movable(place, "reactive", DEFAULT_POINT, L.REACTIVE_NAME)
		table.insert(ns.refreshers, ns.StyleReactive)
		Learn()
		Listen("SPELL_UPDATE_USABLE")
		Listen("SPELL_UPDATE_COOLDOWN")
		Listen("ACTIONBAR_UPDATE_USABLE")
		Listen("PLAYER_TARGET_CHANGED")
		Listen("SPELLS_CHANGED")
		Listen("UNIT_HEALTH", "target")
		Listen("UNIT_POWER_FREQUENT", "player")
		Listen("UNIT_SPELLCAST_SUCCEEDED", "player")
		Check()
		return
	elseif event == "SPELLS_CHANGED" then
		Learn()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		local name = ns.SpellName(spellID)
		for _, a in ipairs(ABILITIES) do
			if name and name == a.name then a.castAt = GetTime() end
		end
	end
	Check()
end)
