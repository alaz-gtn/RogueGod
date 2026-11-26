local _, ns = ...
local L = ns.L

-- Your effects on your target, as small icons with a thin black edge beside its nameplate: the
-- seconds each has left (and Deadly Poison's stacks), written by the game itself. The debuffs are
-- secret in combat, so each is an aura container on your target's debuffs, only yours (HARMFUL|PLAYER,
-- ForeverAuras's Own Only), as HunterGod's Freezing Trap counter does on nameplates. Only the
-- spells you know, each with its own option. They sit in a fixed order: one that isn't on leaves
-- its spot empty, as the game decides in a fight what shows
local EFFECTS = {
	{ key = "rupture", ids = { 1943, 8639, 8640, 11273, 11274, 11275 } },
	{ key = "garrote", ids = { 703, 8631, 8632, 8633, 11289, 11290 } },
	{ key = "expose", ids = { 8647, 8649, 8650, 11197, 11198 } },
	{ key = "hemorrhage", ids = { 16511, 17347, 17348 } }, -- Subtlety: Rupture and Garrote hit harder
	{ key = "kidney", ids = { 408, 8643 } },
	{ key = "cheap", ids = { 1833 } },
	{ key = "gouge", ids = { 1776, 1777, 8629, 11285, 11286 } },
	{ key = "blind", ids = { 2094 } },
	{ key = "sap", ids = { 6770, 2070, 11297 } },
	-- Its debuff's ranks (each has its own name); from level 30, with its stacks
	{ key = "deadly", ids = { 2818, 2819, 11353, 11354, 25349 }, stacks = true, level = 30 },
}
ns.TARGET_EFFECTS = EFFECTS
local byKey = {}
for _, e in ipairs(EFFECTS) do byKey[e.key] = e end
local GAP = 3
local DEFAULT_POINT = { "CENTER", "CENTER", -150, 20 } -- without a nameplate: at your left
local TEST_SECONDS = 6

local db
local row -- the boxes, side by side; it hangs from your target's nameplate
local spot -- where the row goes without a nameplate (you drag this)
local boxes = {} -- the containers built: { key, box, container, dressed }
local building -- the list the boxes were built for
local samples = {} -- by key: a still icon to drag around or try
local sampleUntil = 0
local pending -- something to do once the fight is over

local function Level()
	local level = UnitLevel("player")
	if type(level) ~= "number" or ns.IsSecret(level) then return 60 end
	return level
end

-- Do you have it: the spell known, or the level for the poison
local function Known(e)
	if e.level then return Level() >= e.level end
	return ns.Knows(e.ids)
end

-- The effects to show, in order
local function Wanted()
	local list = {}
	if not (db.enabled and ns.IsRogue()) then return list end
	for _, e in ipairs(EFFECTS) do
		if db.spells[e.key] and Known(e) then list[#list + 1] = e end
	end
	return list
end

-- An icon's look: the black edge, the icon, the seconds over it and the stacks in a corner
local function Look(parent, size)
	local px = ns.OnePixel(parent)
	local a = parent.look or {}
	if not parent.look then
		a.edge = parent:CreateTexture(nil, "BACKGROUND")
		a.edge:SetColorTexture(0, 0, 0, 1)
		a.icon = parent:CreateTexture(nil, "ARTWORK")
		a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		a.time = parent:CreateFontString(nil, "OVERLAY")
		a.time:SetPoint("CENTER", 0, 0)
		a.stacks = parent:CreateFontString(nil, "OVERLAY")
		a.stacks:SetPoint("BOTTOMRIGHT", -1, 1)
		parent.look = a
	end
	a.edge:ClearAllPoints()
	a.edge:SetPoint("TOPLEFT", parent, "TOPLEFT", -px, px)
	a.edge:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", px, -px)
	a.icon:SetAllPoints(parent)
	-- A font before the game writes in them
	ns.UseFont(a.time, ns.FONTS[ns.db.range.font], max(floor(size * 0.55), 9), "THICKOUTLINE")
	ns.UseFont(a.stacks, ns.THIN_FONT, max(floor(size * 0.45), 8), "OUTLINE")
	return a
end

-- The game's button: the look goes in, the game sets its icon and writes the seconds and stacks
local function Dress(button, box, e)
	button:SetAllPoints(box)
	button:EnableMouse(false)
	local a = Look(button, db.size)
	a.icon:SetTexture(ns.SpellIcon(e.ids[1]))
	pcall(button.SetIcon, button, a.icon)
	a.ready = ns.BindSeconds(button, a.time)
	if not a.ready then a.time:Hide() end
	if e.stacks then
		if not pcall(button.SetApplicationCount, button, a.stacks) then a.stacks:Hide() end
	else
		a.stacks:Hide()
	end
	box.dressed = a
end

local function Offset(i)
	-- From the nameplate outward, to the left
	return -(i - 1) * (db.size + GAP)
end

-- Built out of combat; a new list builds new boxes (containers can't be thrown away: the old ones
-- are switched off). A new size only resizes them: the numbers inside keep the size they were
-- given, as the game's buttons are left alone once dressed
local function Build()
	if InCombatLockdown() then
		pending = true
		return
	end
	local list = Wanted()
	local keys = {}
	for _, e in ipairs(list) do keys[#keys + 1] = e.key end
	local signature = table.concat(keys, ",")
	if signature == building then
		-- The same list: only its size and places, which follow your settings
		for i, b in ipairs(boxes) do
			b.box:SetSize(db.size, db.size)
			b.box:ClearAllPoints()
			b.box:SetPoint("RIGHT", row, "RIGHT", Offset(i), 0)
		end
		row:SetSize(max(#list, 1) * (db.size + GAP), db.size)
		return
	end
	for _, b in ipairs(boxes) do
		pcall(b.container.SetEnabled, b.container, false)
		b.box:Hide()
	end
	wipe(boxes)
	building = signature
	for i, e in ipairs(list) do
		local box = CreateFrame("Frame", nil, row)
		box:SetSize(db.size, db.size)
		box:SetPoint("RIGHT", row, "RIGHT", Offset(i), 0)
		local spells = {}
		for _, id in ipairs(e.ids) do spells[id] = true end
		local function DressIt(button) Dress(button, box, e) end
		local container = ns.AuraContainer(box, "RogueGodTarget" .. e.key, "HARMFUL|PLAYER", spells, "target", DressIt)
			or ns.AuraContainer(box, "RogueGodTarget" .. e.key, "HARMFUL", spells, "target", DressIt)
		if container then boxes[#boxes + 1] = { key = e.key, box = box, container = container } else box:Hide() end
	end
	row:SetSize(max(#list, 1) * (db.size + GAP), db.size)
end

local function TargetPlate()
	if db.anchor ~= "plate" or ns.unlocked or GetTime() < sampleUntil then return end
	return C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit("target")
end

local function PlateBar(p)
	local unitFrame = p.UnitFrame
	local bar = unitFrame and (unitFrame.healthBar
		or unitFrame.HealthBarsContainer and unitFrame.HealthBarsContainer.healthBar)
	return bar or p
end

-- Beside the target's nameplate, at the left of its health bar, or on your spot without one. A
-- frame the game protects can't be moved in a fight: it waits for the end of it
local function Place()
	if not row then return end
	if InCombatLockdown() and row:IsProtected() then
		pending = true
		return
	end
	local plate = TargetPlate()
	if plate and plate.IsForbidden and plate:IsForbidden() then plate = nil end
	if row.plate == (plate or false) then return end
	row:ClearAllPoints()
	if plate then
		if not pcall(row.SetPoint, row, "RIGHT", PlateBar(plate), "LEFT", -6, 0) then row:SetPoint("CENTER", spot) end
	else
		row:SetPoint("CENTER", spot)
	end
	row.plate = plate or false
end

-- The samples: still icons, while you move the displays or try it
local function UpdateSamples()
	local list = Wanted()
	local show = ns.unlocked or GetTime() < sampleUntil
	local shown = {}
	if show then
		for i, e in ipairs(list) do
			local s = samples[e.key]
			if not s then
				s = CreateFrame("Frame", nil, row)
				samples[e.key] = s
			end
			s:SetSize(db.size, db.size)
			s:ClearAllPoints()
			s:SetPoint("RIGHT", row, "RIGHT", Offset(i), 0)
			local a = Look(s, db.size)
			a.icon:SetTexture(ns.SpellIcon(e.ids[1]))
			a.time:SetText(tostring(4 + i))
			a.stacks:SetText(e.stacks and "3" or "")
			s:Show()
			shown[e.key] = true
		end
	end
	for key, s in pairs(samples) do
		if not shown[key] then s:Hide() end
	end
end

function ns.UpdateTargetTimers()
	if not row then return end
	Build()
	Place()
	if not InCombatLockdown() then row:SetShown(db.enabled and ns.IsRogue() and true or false) end
	UpdateSamples()
end

-- /roguegod timers, and the options' button: the icons a moment
function ns.TestTargetTimers()
	sampleUntil = GetTime() + TEST_SECONDS
	row.plate = nil -- placed again: the samples go on your spot
	ns.UpdateTargetTimers()
	C_Timer.After(TEST_SECONDS + 0.1, function()
		row.plate = nil
		ns.UpdateTargetTimers()
	end)
end
ns.commands.timers = ns.TestTargetTimers
ns.commands.temporizadores = ns.TestTargetTimers

-- The spell's name as the game writes it, for the options
function ns.TargetEffectName(key)
	local e = byKey[key]
	if e.key == "deadly" then return ns.PoisonName and ns.PoisonName("deadly") or "Deadly Poison" end
	return ns.SpellName(e.ids[1]) or key
end

-- For the tests
function ns.TargetTimersState()
	return { row = row, spot = spot, boxes = boxes, samples = samples }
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
events:SetScript("OnEvent", function(self, event, unit)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.targetTimers
		spot = CreateFrame("Frame", "RogueGodTargetSpot", UIParent)
		spot:SetSize(120, 28)
		ns.Movable(spot, "targetTimers", DEFAULT_POINT, L.TIMERS_NAME)
		row = CreateFrame("Frame", "RogueGodTargetTimers", UIParent)
		row:SetFrameStrata("MEDIUM")
		row:SetSize(db.size, db.size)
		table.insert(ns.refreshers, function()
			row.plate = nil
			ns.UpdateTargetTimers()
		end)
		Listen("PLAYER_TARGET_CHANGED")
		Listen("NAME_PLATE_UNIT_ADDED")
		Listen("NAME_PLATE_UNIT_REMOVED")
		Listen("SPELLS_CHANGED")
		Listen("PLAYER_LEVEL_UP")
		Listen("PLAYER_REGEN_ENABLED")
		ns.UpdateTargetTimers()
		return
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then
			pending = false
			row.plate = nil
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		row.plate = nil
		-- The game reads a unit's auras again only when they change: a new target is read now
		for _, b in ipairs(boxes) do pcall(b.container.UpdateAllAuras, b.container) end
	elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		row.plate = nil
	end
	ns.UpdateTargetTimers()
end)
