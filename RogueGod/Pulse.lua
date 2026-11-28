local _, ns = ...
local L = ns.L

-- When a big cooldown is back (Vanish, Evasion, Sprint, Blind, Cold Blood, Adrenaline Rush, Blade
-- Flurry, Preparation, Premeditation) and Kick: its icon big in the middle of the screen, fading
-- fast. Shank, every 10 seconds, only if you pick it. MageGod's pulse for Blink, for several
-- spells; only the ones you know. In combat Forever hides how long a cooldown
-- has left, but not whether it is running: the pulse comes when a spell goes from cooling down to
-- ready, if that was its own cooldown and not the global one, nor a silence's or a stun's.
-- Each one's state: spell (the one you know), since (first seen cooling down), own (known to be its
-- own cooldown), real (seen cooling down as its own), lockedAt (last seen while you couldn't cast),
-- castAt (when you last cast it), blind (since when the game won't say whether it is cooling down)
local WATCH = {
	{ key = "kick", ids = { 1766 } },
	{ key = "shank", ids = { 1329283, 1329549 } }, -- Forever's, level 24
	{ key = "vanish", ids = { 1856 } },
	{ key = "evasion", ids = { 5277 } },
	{ key = "sprint", ids = { 2983 } },
	{ key = "blind", ids = { 2094 } },
	{ key = "coldBlood", ids = { 14177 } },
	{ key = "adrenaline", ids = { 13750 } },
	{ key = "flurry", ids = { 13877 } },
	{ key = "preparation", ids = { 14185 } }, -- Subtlety: every other cooldown back at once
	{ key = "premeditation", ids = { 14183 } },
}
ns.PULSE_WATCH = WATCH
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 70 }
local GCD_MAX = 1.6 -- a rogue's global cooldown is 1 second: a longer wait was the spell's own
local POLL = 0.1
-- The pulse: it pops in, holds, and fades while it grows
local POP, HOLD, FADE = 0.12, 0.3, 0.55
local SHINE = 0.5
local STAR = "Interface\\Cooldown\\star4"

local db
local place, art
local playing -- when the pulse started
local showing -- the spell it shows

local function Draw(parent)
	local a = {}
	a.shine = parent:CreateTexture(nil, "BACKGROUND")
	a.shine:SetPoint("CENTER")
	a.shine:SetTexture(STAR)
	a.shine:SetBlendMode("ADD")
	a.shine:SetAlpha(0)
	a.box = CreateFrame("Frame", nil, parent)
	a.box:SetPoint("CENTER")
	a.edge = a.box:CreateTexture(nil, "BACKGROUND")
	a.edge:SetColorTexture(0, 0, 0, 1)
	a.icon = a.box:CreateTexture(nil, "ARTWORK")
	a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	a.edge:SetAllPoints(a.box)
	return a
end

-- Is it cooling down? nil when the game won't say
local function Cooling(spell)
	local info = C_Spell.GetSpellCooldown(spell)
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active = info.isActive
	if active == nil or ns.IsSecret(active) then
		local duration = info.duration
		if duration == nil or ns.IsSecret(duration) then return nil end
		active = duration > 0
	end
	return active and true or false, info
end

-- Is the global cooldown running? nil when the game won't say. While it runs, any spell shows as
-- cooling down: that alone says nothing about its own cooldown (MageGod 1.5.1's fix)
local GCD_SPELL = 61304
local function GlobalRunning()
	local info = C_Spell.GetSpellCooldown(GCD_SPELL)
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active = info.isActive
	if active == nil or ns.IsSecret(active) then
		local duration = info.duration
		if duration == nil or ns.IsSecret(duration) then return nil end
		active = duration > 0
	end
	return active and true or false
end

-- Silenced, stunned, or your school locked out: the game shows every spell cooling down until it
-- ends, and that says nothing about their own cooldowns. nil when the game won't say (MageGod 1.5.2)
local function Locked(spell)
	if C_Spell.GetSpellLossOfControlCooldown then
		local _, duration = C_Spell.GetSpellLossOfControlCooldown(spell)
		if type(duration) == "number" and not ns.IsSecret(duration) and duration > 0 then return true end
	end
	if C_LossOfControl and C_LossOfControl.GetActiveLossOfControlDataCount then
		local count = C_LossOfControl.GetActiveLossOfControlDataCount()
		if type(count) == "number" and not ns.IsSecret(count) then return count > 0 end
	end
end

-- Shooting (Shoot or Throw, repeating): every shot shows your abilities cooling down for a moment,
-- one after another, and that isn't theirs. Until a little after the last shot (MageGod 1.5.4)
local shooting, shotUntil = false, 0
local function Shooting(now)
	return shooting or now < shotUntil
end

-- Sinister Strike, from level 1: no cooldown of its own, but it waits for the global cooldown, and a
-- stun or a shot shows it cooling down too. While it's ready none of that is running, so a spell still
-- cooling down is on its own cooldown. MageGod 1.5.5's SHARED, with this one alone to ask: which of
-- the rogue's cooldowns wait for the global one isn't known for sure, and one that didn't would be
-- ready during it and pass a global cooldown for another's own. Read once per look
local REFERENCE_IDS = { 1752 }
local reference -- the rank you know
local referenceCooling

-- Is it cooling down on its own? true: Sinister Strike is ready. false: it's cooling down too, and it
-- has no cooldown of its own. nil when it can't tell (the game won't say, in combat or before login)
local function Alone()
	if referenceCooling == false then return true end
	if referenceCooling == true then return false end
end

-- Is that its own cooldown and not the global one? nil when the game won't say
local function Own(spell, info)
	local duration = info.duration
	if duration and not ns.IsSecret(duration) then return duration > GCD_MAX end
	local gcd = info.isOnGCD
	if gcd ~= nil and not ns.IsSecret(gcd) then return not gcd end
	if C_Spell.GetSpellCooldownDuration then
		local timer = C_Spell.GetSpellCooldownDuration(spell, true)
		local zero = timer and timer.IsZero and timer:IsZero()
		-- While the global one runs this may count it too: it can't tell then
		if zero ~= nil and not ns.IsSecret(zero) then
			if not zero and GlobalRunning() ~= false then return nil end
			return not zero
		end
	end
end

-- How it looks t seconds in: its alpha, its size, and the shine's
local function Frame(t)
	local alpha, scale
	if t < POP then
		alpha, scale = t / POP, 0.6 + 0.4 * t / POP
	elseif t < POP + HOLD then
		alpha, scale = 1, 1
	else
		local f = min((t - POP - HOLD) / FADE, 1)
		alpha, scale = 1 - f, 1 + 0.3 * f
	end
	local shine = t < SHINE and (1 - t / SHINE) * 0.9 or 0
	return alpha, scale, shine, 0.8 + 1.2 * min(t / SHINE, 1)
end

local function Paint(alpha, scale, shine, shineScale)
	local size = db.size
	art.box:SetAlpha(alpha * db.alpha / 100)
	art.box:SetSize(size * scale, size * scale)
	local px = ns.OnePixel(place)
	art.icon:ClearAllPoints()
	art.icon:SetPoint("TOPLEFT", art.box, "TOPLEFT", px, -px)
	art.icon:SetPoint("BOTTOMRIGHT", art.box, "BOTTOMRIGHT", -px, px)
	art.shine:SetAlpha(shine * db.alpha / 100)
	art.shine:SetSize(size * 1.6 * shineScale, size * 1.6 * shineScale)
end

local function FirstWatched()
	for _, w in ipairs(WATCH) do
		if db.spells[w.key] then return w end
	end
	return WATCH[1]
end

-- While unlocked it stays up to be dragged
local function Rest()
	if playing then return end
	place:SetSize(db.size, db.size)
	if ns.unlocked and db.enabled and ns.IsRogue() then
		local w = FirstWatched()
		art.icon:SetTexture(ns.SpellIcon(w.spell or w.ids[1]))
		place:Show()
		Paint(1, 1, 0, 1)
	else
		place:Hide()
	end
end

local function Animate()
	local t = GetTime() - playing
	if t >= POP + HOLD + FADE then
		playing = nil
		Rest()
		return
	end
	Paint(Frame(t))
end

-- The pulse for a spell (by its id)
function ns.PulseSpell(spell)
	showing = spell
	art.icon:SetTexture(ns.SpellIcon(spell))
	art.shine:SetVertexColor(db.color.r, db.color.g, db.color.b)
	playing = GetTime()
	place:SetSize(db.size, db.size)
	place:Show()
	Paint(Frame(0))
end

function ns.StylePulse()
	if not place then return end
	art.shine:SetVertexColor(db.color.r, db.color.g, db.color.b)
	Rest()
end

-- Checks whether one spell is back
local function Check(w, now)
	if not w.spell then return end
	local cooling, info = Cooling(w.spell)
	if cooling == nil then
		w.blind = w.blind or now
		return
	end
	-- After a stretch where the game wouldn't say, what it says now may be old news
	local stale = w.blind and now - w.blind > 1
	w.blind = nil
	-- Half a second more: the game may say the silence is over a moment before the spells
	if cooling and not w.real and (Shooting(now) or Locked(w.spell)) then w.lockedAt = now end
	local alone
	if cooling and not w.real and not w.own then alone = Alone() end
	if cooling and not w.real and w.lockedAt and now - w.lockedAt < 0.5 then
		-- What it shows now may be the silence's: its wait starts again when that is over
		w.own, w.since = false, now
	elseif alone == false then
		w.since = now -- Sinister Strike too: the global cooldown, a stun or a shot. Its wait starts afresh
	elseif cooling then
		if alone then w.own, w.real = true, true end
		local own = not w.own and Own(w.spell, info)
		if own then w.own, w.real = true, true end
		-- Only the global cooldown, as the game says: its time doesn't count. Spells cast one after
		-- another chain them for longer than any one, and that isn't the spell's own coming back.
		-- In combat it may not say whose it is: while the global one runs, the wait doesn't start
		local global = not w.own and own == nil and GlobalRunning()
		if w.own then
			w.since = w.since or now
			w.real = true
		elseif own == false or global and not w.real then
			w.since = now -- the global one, or maybe: its wait starts afresh
		else
			w.since = w.since or now
			if global == false then w.real = true end -- the global one is over and it still cools down
		end
	elseif w.since then
		if not stale and (w.own or now - w.since > GCD_MAX) and db.enabled and db.spells[w.key] and ns.IsRogue()
			and not UnitIsDeadOrGhost("player") then
			ns.PulseSpell(w.spell)
		end
		w.since, w.own, w.real, w.lockedAt = nil, false, nil, nil
	elseif w.own and w.castAt and now - w.castAt > 1 then
		w.own, w.real = false, nil -- the cast never showed a cooldown
	end
end

local function Busy(w)
	return w.since or w.own
end

-- Watched often only while one is cooling down, or just cast
local poller = CreateFrame("Frame")
poller:Hide()
local waited = 0
poller:SetScript("OnUpdate", function(self, elapsed)
	waited = waited + elapsed
	if waited < POLL then return end
	waited = 0
	local now, any = GetTime(), false
	referenceCooling = reference and Cooling(reference)
	for _, w in ipairs(WATCH) do
		Check(w, now)
		any = any or Busy(w)
	end
	if not any then self:Hide() end
end)

local function Watch()
	local now, any = GetTime(), false
	referenceCooling = reference and Cooling(reference)
	for _, w in ipairs(WATCH) do
		Check(w, now)
		any = any or Busy(w)
	end
	if any then poller:Show() end
end

local function Resolve()
	for _, w in ipairs(WATCH) do
		w.spell = ns.KnownSpell(w.ids)
	end
	reference = ns.KnownSpell(REFERENCE_IDS)
end

-- The spell's name as the game writes it
function ns.PulseName(key)
	for _, w in ipairs(WATCH) do
		if w.key == key then return ns.SpellName(w.ids[1]) or key end
	end
	return key
end

-- /roguegod kick: shows it
local function Test()
	if not ns.IsRogue() then return end
	local w = FirstWatched()
	ns.PulseSpell(w.spell or w.ids[1])
end
ns.TestPulse = Test
ns.commands.kick = Test
ns.commands.patada = Test
ns.commands.pulse = Test

-- For the tests
function ns.PulseState()
	return { place = place, art = art, watch = WATCH, poller = poller, showing = showing, reference = reference }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN") -- built once
		db = ns.db.pulse
		place = CreateFrame("Frame", "RogueGodPulse", UIParent)
		place:SetFrameStrata("HIGH")
		place:SetSize(db.size, db.size)
		place:Hide()
		art = Draw(place)
		place:SetScript("OnUpdate", function()
			if playing then Animate() end
		end)
		ns.Movable(place, "pulse", DEFAULT_POINT, L.PULSE_NAME)
		table.insert(ns.refreshers, ns.StylePulse)
		Resolve()
		self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
		self:RegisterEvent("SPELLS_CHANGED")
		pcall(self.RegisterEvent, self, "START_AUTOREPEAT_SPELL") -- an event the game doesn't have would stop the file
		pcall(self.RegisterEvent, self, "STOP_AUTOREPEAT_SPELL")
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		ns.StylePulse()
		Watch()
	elseif event == "SPELLS_CHANGED" then
		Resolve()
		Watch()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		local name = ns.SpellName(spellID)
		for _, w in ipairs(WATCH) do
			-- The same spell, maybe under another number
			if w.spell and (spellID == w.spell or (name and name == ns.SpellName(w.spell))) then
				w.own, w.castAt = true, GetTime()
			end
		end
		Watch()
	elseif event == "START_AUTOREPEAT_SPELL" then
		shooting = true
		Watch()
	elseif event == "STOP_AUTOREPEAT_SPELL" then
		shooting, shotUntil = false, GetTime() + 2.5 -- the last shot's wait
		Watch()
	elseif event == "SPELL_UPDATE_COOLDOWN" then
		Watch()
	end
end)
