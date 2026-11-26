local _, ns = ...
local L = ns.L

-- What's left of any shield on you, each in its own colour: a protection potion, a priest's Power
-- Word: Shield, and the rest of the family's (MageGod's SHIELDS table, the same in every ...God
-- addon; a rogue has none of its own in Forever). Forever hides how much a shield absorbs, but lets
-- the addon hand it to a bar and its text, which the game fills in itself. The bar starts full at
-- what the shield absorbs as it goes on, and goes when it ends. The game only gives the total of
-- every shield on you: with two at once the bar shows both, in the colour of the last one. A shield
-- someone else casts on you shows when the game lets the addon read your buffs (out of combat)
local SHIELDS = {
	{ key = "barrier", ids = { 11426, 13031, 13032, 13033 }, seconds = 60 }, -- Ice Barrier
	{ key = "manaShield", ids = { 1463, 8494, 8495, 10191, 10192, 10193 }, seconds = 60 },
	{ key = "fireWard", ids = { 543, 8457, 8458, 10223, 10225 }, seconds = 30 },
	{ key = "frostWard", ids = { 6143, 8461, 8462, 10177, 28609 }, seconds = 30 },
	-- Cast on you by a priest: the bar only sees it when the game lets it read your shields
	{ key = "powerWord", ids = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, seconds = 30 },
	-- The protection potions, two minutes each: by their numbers only, as other buffs share their
	-- names (a priest's Shadow Protection)
	{ key = "fire", ids = { 7233, 17543 }, seconds = 120, potion = true },
	{ key = "frost", ids = { 7239, 17544 }, seconds = 120, potion = true },
	{ key = "nature", ids = { 7254, 17546 }, seconds = 120, potion = true },
	{ key = "shadow", ids = { 7242, 17548 }, seconds = 120, potion = true },
	{ key = "arcane", ids = { 17549 }, seconds = 120, potion = true },
	{ key = "holy", ids = { 7245, 17545 }, seconds = 120, potion = true },
}
ns.SHIELDS = SHIELDS
local SECONDS = 60 -- a shield the addon can't tell: a minute until the game says otherwise
local DEFAULT_POINT = { "CENTER", "CENTER", 0, -100 }
local byId, byName = {}, {}
for _, shield in ipairs(SHIELDS) do
	for _, id in ipairs(shield.ids) do byId[id] = shield end
end

-- The others go by name too: Forever may give them other numbers. Never the potions
local function LearnNames()
	wipe(byName)
	for _, shield in ipairs(SHIELDS) do
		local name = not shield.potion and ns.SpellName(shield.ids[1])
		if name then byName[name] = shield end
	end
end

local db
local bar
local ends = 0 -- GetTime() when the shield runs out
local full -- what it absorbed at the start: may be hidden
local current -- the shield the bar shows: its colour

local function Absorbs()
	return UnitGetTotalAbsorbs and UnitGetTotalAbsorbs("player")
end

local function AurasHidden()
	return C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
end

local function Clock(seconds)
	return format("%d:%02d", floor(seconds / 60), seconds % 60)
end

local function Paint()
	local c = current and db.colors[current.key] or db.colors.barrier
	bar.status:SetStatusBarColor(c.r, c.g, c.b)
end

-- How long it has left, from your buffs when the game shows them
local function Left(id)
	if AurasHidden() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
	for i = 1, 40 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura or ns.IsSecret(aura) or ns.IsSecret(aura.spellId) then return end
		if aura.spellId == id then
			local expires = aura.expirationTime
			if type(expires) == "number" and not ns.IsSecret(expires) and expires > 0 then return expires - GetTime() end
			return
		end
	end
end

local function Start(id, shield)
	local amount = Absorbs()
	-- A hidden value can't even be compared with nil: ask first
	if not ns.IsSecret(amount) and amount == nil then return end
	current = shield
	full = amount
	ends = GetTime() + (Left(id) or shield.seconds)
	bar.icon:SetTexture(ns.SpellIcon(id))
	bar.status:SetMinMaxValues(0, amount)
	Paint()
	ns.UpdateShield()
end

-- A shield the addon didn't see go on (a priest's, or a potion before a reload): which one, when
-- the game shows your buffs
local function Identify()
	if AurasHidden() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
	for i = 1, 40 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura or ns.IsSecret(aura) or ns.IsSecret(aura.spellId) or ns.IsSecret(aura.name) then return end
		local shield = byId[aura.spellId] or byName[aura.name]
		if shield then
			current = shield
			bar.icon:SetTexture(ns.SpellIcon(aura.spellId or shield.ids[1]))
			local expires = aura.expirationTime
			if type(expires) == "number" and not ns.IsSecret(expires) and expires > 0 then ends = expires end
			Paint()
			return shield
		end
	end
end

function ns.StyleShield()
	if not bar then return end
	bar:SetSize(db.width, db.height)
	local px = ns.OnePixel(bar)
	bar.edge:ClearAllPoints()
	bar.edge:SetPoint("TOPLEFT", -px, px)
	bar.edge:SetPoint("BOTTOMRIGHT", px, -px)
	-- The potion's icon on its own square tag against the bar's left end
	bar.tag:SetSize(db.height, db.height)
	bar.tag:ClearAllPoints()
	bar.tag:SetPoint("RIGHT", bar, "LEFT", -px, 0)
	bar.tagEdge:ClearAllPoints()
	bar.tagEdge:SetPoint("TOPLEFT", -px, px)
	bar.tagEdge:SetPoint("BOTTOMRIGHT", px, -px)
	bar.tag:SetShown(db.icon)
	Paint()
	local size = max(floor(db.height * 0.9), 10)
	ns.UseFont(bar.text, ns.THIN_FONT, size, "")
	ns.UseFont(bar.time, ns.THIN_FONT, size, "")
	ns.UpdateShield()
end

function ns.UpdateShield()
	if not bar then return end
	if ns.unlocked then
		-- A sample to drag and size
		current = current or byId[17543]
		bar.icon:SetTexture(ns.SpellIcon(17543))
		Paint()
		bar.status:SetMinMaxValues(0, 1950)
		bar.status:SetValue(1400)
		bar.text:SetText(db.text and "1400" or "")
		bar.time:SetText(db.time and "1:42" or "")
		bar:SetShown(db.enabled and ns.IsRogue() and true or false)
		return
	end
	local now = GetTime()
	local amount = Absorbs()
	local hidden = ns.IsSecret(amount)
	local on = db.enabled and ns.IsRogue() and (hidden or amount ~= nil) and now < ends
	-- When the game lets the addon read it: gone at nothing, and a potion it didn't see you drink
	-- shows too
	if not hidden and amount ~= nil then
		if amount <= 0 then
			on, ends = false, 0
		elseif db.enabled and ns.IsRogue() then
			if now >= ends then
				-- One it can't tell (none of the table's) is none of this bar's business
				if not Identify() then
					bar:Hide()
					return
				end
				if ends <= now then ends = now + SECONDS end
				full = amount
				bar.status:SetMinMaxValues(0, amount)
			elseif not ns.IsSecret(full) and full and amount > full then
				full = amount
				bar.status:SetMinMaxValues(0, amount)
			end
			on = true
		end
	end
	if not on then
		bar:Hide()
		return
	end
	bar.status:SetValue(amount)
	if db.text then bar.text:SetFormattedText("%d", amount) else bar.text:SetText("") end
	local left = max(ceil(ends - now), 0)
	bar.time:SetText(db.time and (left >= 60 and Clock(left) or format("%d", left)) or "")
	bar:Show()
end

-- For the tests
function ns.ShieldState()
	return { bar = bar, current = current, ends = ends }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.barrier
		bar = CreateFrame("Frame", "RogueGodShield", UIParent)
		bar:SetSize(160, 14)
		bar:Hide()
		-- Flat and square: a plain fill on a dark back, a black edge one screen pixel thin, and thin
		-- letters with a shadow
		bar.edge = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
		bar.edge:SetColorTexture(0, 0, 0, 1)
		bar.status = CreateFrame("StatusBar", nil, bar)
		bar.status:SetAllPoints()
		bar.status:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
		local back = bar.status:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0.04, 0.04, 0.06, 0.8)
		bar.text = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		bar.text:SetPoint("CENTER")
		bar.time = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		bar.time:SetPoint("RIGHT", -3, 0)
		for _, text in ipairs({ bar.text, bar.time }) do
			text:SetShadowOffset(1, -1)
			text:SetShadowColor(0, 0, 0, 1)
		end
		bar.tag = CreateFrame("Frame", nil, bar)
		bar.tagEdge = bar.tag:CreateTexture(nil, "BACKGROUND", nil, -1)
		bar.tagEdge:SetColorTexture(0, 0, 0, 1)
		bar.icon = bar.tag:CreateTexture(nil, "ARTWORK")
		bar.icon:SetAllPoints()
		bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		LearnNames()
		ns.Movable(bar, "shield", DEFAULT_POINT, L.SHIELD_NAME)
		table.insert(ns.refreshers, ns.StyleShield)
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		pcall(self.RegisterUnitEvent, self, "UNIT_ABSORB_AMOUNT_CHANGED", "player")
		self:RegisterUnitEvent("UNIT_AURA", "player")
		self:RegisterEvent("SPELLS_CHANGED")
		-- Its seconds go down with no event: a look each half second while it's on
		local waited = 0
		bar:SetScript("OnUpdate", function(_, elapsed)
			waited = waited + elapsed
			if waited < 0.5 then return end
			waited = 0
			ns.UpdateShield()
		end)
		ns.StyleShield()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		-- A shield cast or a potion drunk: the bar starts a moment later, once the game has put it on you
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		local shield = byId[spellID]
		if not shield then
			local name = ns.SpellName(spellID)
			shield = name and byName[name]
		end
		if shield and db.enabled then C_Timer.After(0.2, function() Start(spellID, shield) end) end
	elseif event == "SPELLS_CHANGED" then
		LearnNames()
	else
		ns.UpdateShield()
	end
end)
