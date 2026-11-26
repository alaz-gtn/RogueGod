local _, ns = ...
local L = ns.L

-- Slice and Dice: a bar with the time it has left, and a warning when it drops in a fight.
-- In combat Forever keeps your buffs from addons, so the bar is drawn by the game itself, as
-- HunterGod's procs are: an aura container watches your buffs for Slice and Dice and shows its
-- button while it's on, with the bar and the seconds the game fills in. The warning lies under that
-- button, the same size: while the buff is on the bar covers it, and when it drops the warning shows.
-- With the option on, the warning only shows with combo points to spend on it, through the same
-- curve as the combo points (ns.ComboAlpha)
local SPELLS = { 5171, 6774 } -- its ranks
ns.SLICE_SPELLS = SPELLS
local DEFAULT_POINT = { "CENTER", "CENTER", 0, -152 }
local TEST_SECONDS = 6
local SAMPLE_SECONDS = 21
local BAR = "Interface\\Buttons\\WHITE8X8"

local db
local place -- what you drag: the bar's place and size
local missing, missingInner, blink -- the warning
local holder, container, watching, dressed -- the game's bar
local sample, sampleUntil, sampleStart = nil, 0, 0
local pending -- something to do once the fight is over

-- The pieces of a bar: the icon on a tag at its left, the bar, the seconds at its right
local function Pieces(parent)
	local b = {}
	b.tagEdge = parent:CreateTexture(nil, "BACKGROUND", nil, -1)
	b.tagEdge:SetColorTexture(0, 0, 0, 1)
	b.icon = parent:CreateTexture(nil, "ARTWORK")
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.icon:SetTexture(ns.SpellIcon(SPELLS[1], "Interface\\Icons\\Ability_Rogue_SliceDice"))
	b.edge = parent:CreateTexture(nil, "BACKGROUND", nil, -1)
	b.edge:SetColorTexture(0, 0, 0, 1)
	b.back = parent:CreateTexture(nil, "BACKGROUND")
	b.back:SetColorTexture(0.05, 0.045, 0.02, 1) -- solid: over the warning it hides it
	b.bar = CreateFrame("StatusBar", nil, parent)
	b.bar:SetStatusBarTexture(BAR)
	b.bar:SetMinMaxValues(0, 1)
	b.shine = b.bar:CreateTexture(nil, "OVERLAY")
	b.shine:SetColorTexture(1, 1, 1, 0.16)
	b.shine:SetPoint("TOPLEFT")
	b.shine:SetPoint("TOPRIGHT")
	b.time = b.bar:CreateFontString(nil, "OVERLAY")
	b.time:SetPoint("RIGHT", b.back, "RIGHT", -4, 0)
	-- A font from the start: the game may write the seconds before the addon styles it
	ns.UseFont(b.time, ns.THIN_FONT, 13, "OUTLINE")
	return b
end

-- Sizes and colours, from your settings
local function Fit(b, frame)
	local px = ns.OnePixel(frame)
	local w, h = db.width, db.height
	local tag = db.icon and h + 3 or 0
	b.icon:ClearAllPoints()
	b.icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	b.icon:SetSize(h, h)
	b.icon:SetShown(db.icon)
	b.tagEdge:ClearAllPoints()
	b.tagEdge:SetPoint("TOPLEFT", b.icon, -px, px)
	b.tagEdge:SetPoint("BOTTOMRIGHT", b.icon, px, -px)
	b.tagEdge:SetShown(db.icon)
	b.back:ClearAllPoints()
	b.back:SetPoint("TOPLEFT", frame, "TOPLEFT", tag, 0)
	b.back:SetSize(w, h)
	b.edge:ClearAllPoints()
	b.edge:SetPoint("TOPLEFT", b.back, -px, px)
	b.edge:SetPoint("BOTTOMRIGHT", b.back, px, -px)
	b.bar:ClearAllPoints()
	b.bar:SetAllPoints(b.back)
	b.bar:SetStatusBarColor(db.color.r, db.color.g, db.color.b)
	b.shine:SetHeight(px)
	ns.UseFont(b.time, ns.THIN_FONT, max(floor(h * 0.85), 9), "OUTLINE")
	b.time:SetTextColor(1, 1, 1)
	b.time:SetShown(db.timer)
end

local function Width()
	return (db.icon and db.height + 3 or 0) + db.width
end

-- The warning: the same shape, dark red, its words in the middle
local function BuildMissing()
	missing = CreateFrame("Frame", "RogueGodSliceMissing", UIParent)
	missing:SetFrameStrata("MEDIUM")
	missing:SetFrameLevel(5)
	missing:Hide()
	missingInner = CreateFrame("Frame", nil, missing)
	missingInner:SetAllPoints()
	local b = Pieces(missingInner)
	b.icon:SetDesaturated(true)
	b.icon:SetVertexColor(1, 0.45, 0.45)
	b.back:SetColorTexture(0.35, 0.03, 0.03, 0.9)
	b.bar:Hide()
	b.words = missingInner:CreateFontString(nil, "OVERLAY")
	b.words:SetPoint("CENTER", b.back, "CENTER")
	missing.pieces = b
	-- It breathes inside, so its own alpha can come from the combo points
	blink = missingInner:CreateAnimationGroup()
	blink:SetLooping("BOUNCE")
	local fade = blink:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.55)
	fade:SetDuration(0.5)
end

local function StyleMissing()
	local b = missing.pieces
	Fit(b, missingInner)
	b.time:Hide()
	ns.UseFont(b.words, ns.FONTS.fredoka, max(floor(db.height * 0.8), 10), "OUTLINE")
	b.words:SetTextColor(1, 0.85, 0.85)
	b.words:SetText(format(L.SLICE_MISSING, ns.SpellName(SPELLS[1]) or "Slice and Dice"))
	missing:SetSize(Width(), db.height)
	missing:ClearAllPoints()
	missing:SetPoint("TOPLEFT", place, "TOPLEFT")
end

-- The game's button: the bar goes in, and the game fills it and writes the seconds
local function Dress(button)
	button:SetAllPoints(holder)
	button:EnableMouse(false)
	local b = Pieces(button)
	b.button = button
	dressed = b
	Fit(b, button)
	b.ready = pcall(button.SetDurationBar, button, b.bar,
		{ direction = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime })
	if not ns.BindSeconds(button, b.time) then
		b.noTimer = true
		b.time:Hide()
	end
end

local function Passive(id)
	if not (C_Spell and C_Spell.IsSpellPassive) then return false end
	local passive = C_Spell.IsSpellPassive(id)
	return passive == true and not ns.IsSecret(passive)
end

-- The spells it watches: its ranks, and any other the addon saw by its name
local function WatchList()
	local spells, ids = {}, {}
	local function Add(id)
		if spells[id] or db.ignored[id] or Passive(id) then return end
		spells[id] = true
		ids[#ids + 1] = id
	end
	for _, id in ipairs(SPELLS) do Add(id) end
	for id in pairs(db.learned) do Add(id) end
	table.sort(ids)
	return spells, table.concat(ids, ", ")
end

-- Built out of combat. A list that changes builds a new one; containers can't be thrown away, so
-- the old one is switched off
local function Build()
	if InCombatLockdown() then
		pending = true
		return
	end
	if not (ns.IsRogue() and place) then return end
	local spells, list = WatchList()
	if list == watching then return end
	if container then
		pcall(container.SetEnabled, container, false)
		holder:Hide()
		holder, container, watching, dressed = nil, nil, nil, nil
	end
	local box = CreateFrame("Frame", nil, UIParent)
	box:SetFrameStrata("MEDIUM")
	box:SetFrameLevel(20) -- over the warning
	box:SetSize(Width(), db.height)
	box:SetPoint("TOPLEFT", place, "TOPLEFT")
	holder = box
	container = ns.AuraContainer(box, "RogueGodSlice", "HELPFUL", spells, "player", Dress)
	if not container then
		holder = nil
		box:Hide()
		return
	end
	watching = list
	ns.StyleSlice()
end

-- Out of combat the addon can read your buffs: Slice and Dice with another number joins the list
local function Learn()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
	local name = ns.SpellName(SPELLS[1])
	if not name then return end
	local known = {}
	for _, id in ipairs(SPELLS) do known[id] = true end
	local changed = false
	for i = 1, 40 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura or ns.IsSecret(aura) then break end
		local id, duration = aura.spellId, aura.duration
		if not (ns.IsSecret(aura.name) or ns.IsSecret(id) or ns.IsSecret(duration)) and aura.name == name and type(id) == "number" then
			if type(duration) == "number" and duration > 0 then
				if not known[id] and not db.learned[id] then
					db.learned[id] = true
					changed = true
				end
			elseif not db.ignored[id] then
				db.ignored[id] = true
				changed = true
			end
		end
	end
	if changed then Build() end
end

-- Samples only for a rogue: with another class nothing of this addon shows
local function Sampling()
	return (ns.unlocked or GetTime() < sampleUntil) and ns.IsRogue()
end

-- The warning: in a fight, with a living enemy as your target and the spell known
local function MissingWanted()
	if not (db.enabled and db.missing and ns.IsRogue()) then return false end
	if not UnitAffectingCombat("player") or not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	return hostile and not dead and ns.Knows(SPELLS)
end

function ns.UpdateSlice()
	if not place then return end
	local sampling = Sampling()
	if sample then
		sample:SetShown(sampling and db.enabled and true or false)
		if sampling then
			local left = max(SAMPLE_SECONDS - (GetTime() - sampleStart) % SAMPLE_SECONDS, 0)
			sample.pieces.bar:SetValue(left / SAMPLE_SECONDS)
			sample.pieces.time:SetText(format("%d", ceil(left)))
		end
	end
	-- The box the game's bar hangs from is left alone in a fight
	if holder and not InCombatLockdown() then holder:SetShown(db.enabled and not sampling and true or false) end
	if not sampling and MissingWanted() then
		-- The alpha may be a hidden value: straight to SetAlpha, never tested
		local alpha = 1
		if db.missingCombo then alpha = ns.ComboAlpha(1) end
		missing:SetAlpha(alpha)
		missing:Show()
		if not blink:IsPlaying() then blink:Play() end
	else
		blink:Stop()
		missing:Hide()
	end
end

function ns.StyleSlice()
	if not place then return end
	-- What the game shows, the box it hangs from and the place that box hangs from can't be touched
	-- in a fight
	if InCombatLockdown() then
		pending = true
	else
		place:SetSize(Width(), db.height)
		Fit(sample.pieces, sample)
		sample:SetSize(Width(), db.height)
		StyleMissing()
		if holder then
			holder:SetSize(Width(), db.height)
			-- The game's button may refuse it once dressed: then it keeps how it looked
			if dressed then pcall(Fit, dressed, dressed.button) end
		end
	end
	ns.UpdateSlice()
end

-- /roguegod slice, and the options' button: the bar counting down a few seconds
function ns.TestSlice()
	sampleUntil, sampleStart = GetTime() + TEST_SECONDS, GetTime()
	ns.UpdateSlice()
	C_Timer.After(TEST_SECONDS + 0.1, ns.UpdateSlice)
end

local function Report()
	ns.TestSlice()
	if not container then
		ns.Print(L.SLICE_NOT_READY)
	elseif dressed and not dressed.ready then
		ns.Print(L.SLICE_REFUSED)
	else
		ns.Print(format(L.SLICE_WATCHING, ns.SpellName(SPELLS[1]) or "Slice and Dice", watching))
	end
end
ns.commands.slice = Report
ns.commands.picadillo = Report

-- For the tests
function ns.SliceState()
	return { place = place, holder = holder, container = container, dressed = dressed, missing = missing,
		sample = sample, blink = blink }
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
		db = ns.db.slice
		place = CreateFrame("Frame", "RogueGodSlice", UIParent)
		place:SetSize(200, 16)
		ns.Movable(place, "slice", DEFAULT_POINT, L.SLICE_NAME)
		BuildMissing()
		sample = CreateFrame("Frame", nil, place)
		sample:SetPoint("TOPLEFT")
		sample:SetFrameLevel(place:GetFrameLevel() + 2)
		sample.pieces = Pieces(sample)
		sample:Hide()
		sample:SetScript("OnUpdate", ns.UpdateSlice)
		table.insert(ns.refreshers, ns.StyleSlice)
		Listen("UNIT_AURA", "player")
		Listen("UNIT_POWER_FREQUENT", "player")
		Listen("PLAYER_TARGET_CHANGED")
		Listen("COMBO_TARGET_CHANGED")
		Listen("UNIT_HEALTH", "target")
		Listen("PLAYER_REGEN_DISABLED")
		Listen("PLAYER_REGEN_ENABLED")
		Listen("SPELLS_CHANGED")
		Learn()
		Build()
		ns.StyleSlice()
	elseif event == "UNIT_AURA" then
		Learn()
		ns.UpdateSlice()
	elseif event == "PLAYER_REGEN_ENABLED" then
		Learn()
		if pending then
			pending = false
			Build()
			ns.StyleSlice()
		end
		ns.UpdateSlice()
	elseif event == "SPELLS_CHANGED" then
		Build()
		ns.UpdateSlice()
	else
		ns.UpdateSlice()
	end
end)
