local addonName, ns = ...
local L = ns.L

-- The rogue's colour (#FFF468), for the addon's own windows and samples
ns.ACCENT = { 1, 0.957, 0.408 }

-- Settings: whatever is missing from the saved ones is filled in from here
local defaults = {
	-- Poison on each weapon, the poisons in your bags
	poisons = {
		enabled = true,
		main = "auto", -- auto (the one you put on that hand last) | instant | deadly | crippling | mindnumbing | wound
		off = "auto",
		warnMinutes = 3, -- the reminder shows this long before a poison wears off
		warnCharges = 10, -- or with this few charges left
		combat = true, -- in a fight too; the click waits until it's over
		click = true, -- clicking a reminder puts the poison on, out of combat
		stock = true,
		stockLow = 5, -- a reminder with fewer of your poisons than this in your bags
		last = {}, -- by hand: the kind of poison you put on it last
	},
	-- Slice and Dice: a bar with the time it has left, and a warning when it drops in a fight
	slice = {
		enabled = true,
		missing = true,
		missingCombo = true, -- the warning only with combo points to spend on it
		width = 180, height = 16,
		timer = true, icon = true,
		color = { r = 1, g = 0.957, b = 0.408 },
		learned = {}, -- other spells the addon saw by its name
		ignored = {}, -- ones it saw always on: not the buff
	},
	-- Your combo points, big, near your character
	combo = {
		enabled = true,
		size = 18, gap = 6,
		glow = true, -- a glow with five: time to finish
		color = { r = 1, g = 0.957, b = 0.408 },
		full = { r = 1, g = 0.45, b = 0.15 }, -- all of them at five
	},
	-- The procs, drawn around you: ghostly mist up both sides with Ghostly Strike, a target at your
	-- feet with Remorseless Attacks
	procs = {
		size = 40, -- %: around your character, not over half the screen
		gap = 140, -- from the middle to each side of the mist
		alpha = 60, -- the burst as it procs, %
		calm = 20, -- afterwards, while it lasts: fainter, %
		timer = true, -- the seconds they have left
		timerSize = 20,
		remorseless = { enabled = true, color = { r = 0.95, g = 0.18, b = 0.18 } },
		ghostly = { enabled = true, color = { r = 0.66, g = 0.6, b = 1 } },
		venom = { enabled = true, color = { r = 0.35, g = 0.95, b = 0.3 } }, -- poison green
		quick = { enabled = true, color = { r = 0.6, g = 0.85, b = 1 } },
		poised = { enabled = true, color = { r = 1, g = 0.957, b = 0.408 } },
		learned = {}, -- other spells the addon saw by those names: which proc each is
		ignored = {}, -- ones it saw always on: a passive, not the proc
	},
	-- Riposte: its icon big in the middle while you can use it, after you parry
	reactive = { enabled = true, riposte = true, stay = true, size = 64, alpha = 90, color = { r = 1, g = 0.957, b = 0.408 } },
	-- What's left of any shield on you, each in its colour: a protection potion, a priest's Power Word:
	-- Shield, the family's others (a rogue has no shield of its own in Forever). MageGod's colours
	barrier = {
		enabled = true, width = 160, height = 14, text = true, time = true, icon = true,
		colors = {
			barrier = { r = 0.52, g = 0.78, b = 0.92 }, -- Ice Barrier, and a shield the addon can't tell
			manaShield = { r = 0.6, g = 0.5, b = 1 }, -- arcane
			fireWard = { r = 1, g = 0.5, b = 0.15 },
			frostWard = { r = 0.75, g = 0.95, b = 1 },
			powerWord = { r = 1, g = 0.92, b = 0.6 }, -- a priest's Power Word: Shield
			fire = { r = 1, g = 0.42, b = 0.1 },
			frost = { r = 0.45, g = 0.75, b = 1 },
			nature = { r = 0.4, g = 0.85, b = 0.3 },
			shadow = { r = 0.62, g = 0.38, b = 0.85 },
			arcane = { r = 0.85, g = 0.55, b = 1 },
			holy = { r = 1, g = 0.85, b = 0.35 },
		},
	},
	-- Your effects on your target, small beside its nameplate, with the seconds they have left
	targetTimers = {
		enabled = true, size = 24,
		anchor = "plate", -- plate | free
		spells = { rupture = true, garrote = true, expose = true, hemorrhage = true, kidney = true, cheap = true,
			gouge = true, blind = true, sap = true, deadly = true },
	},
	-- Kick's icon glowing by your target while it casts, Kick is ready and in reach
	interrupt = { enabled = true, size = 30 },
	-- Small crossed swords by your target while it's in combat (for PvP: only players by default)
	targetCombat = { enabled = true, playersOnly = true, size = 22, anchor = "plate" },
	-- Herbalism or Mining without its tracking on, out in the world (Gathering.lua, the family's)
	gather = { enabled = true },
	-- Flash Powder and Blinding Powder running low (Reagents.lua, the family's; not with Reagent Economy)
	reagents = { enabled = true, buy = false, map = true },
	-- A buff of yours someone in your group lacks (GroupBuffs.lua, the family's: a rogue has none)
	groupBuffs = { enabled = true },
	-- Gear under this % and bags with this few free slots (Repair.lua, the family's)
	repair = { enabled = true, low = 25, bags = 2, auto = false },
	groupNeeds = { enabled = true, anywhere = false, blessing = "wisdom" },
	-- Death Mark (Subtlety): the seconds until the mark on your target goes off
	deathMark = { enabled = true, size = 44, timerSize = 26, color = { r = 0.85, g = 0.2, b = 0.95 } },
	-- A bar for each weapon's swing: main hand, off hand, thrown or ranged
	swing = {
		enabled = true, ranged = true, main = true, off = true,
		hideBlizzard = true, -- the game's own swing timers off while these show
		byRange = true, -- in melee range only the melee bars, further away only the ranged one
		width = 180, height = 12,
		time = true, icon = true,
		colors = {
			ranged = { r = 0.62, g = 0.78, b = 0.45 },
			main = { r = 1, g = 0.957, b = 0.408 },
			off = { r = 0.85, g = 0.7, b = 0.32 },
		},
	},
	-- Big in the middle of the screen each time one of these is ready again: the big cooldowns and Kick
	pulse = {
		enabled = true,
		size = 70,
		alpha = 90, -- %
		color = { r = 1, g = 0.957, b = 0.408 }, -- the shine behind it
		spells = { kick = true, shank = false, vanish = true, evasion = true, sprint = true, blind = true,
			coldBlood = true, adrenaline = true, flurry = true, preparation = true, premeditation = true },
	},
	range = {
		enabled = true,
		meleeLabel = true, -- the word "Melee" instead of a number in melee
		unitLabel = false, -- yd or m after the number
		threat = true,
		threatPct = 90, -- warn from this % of the tank's threat, as the game's tooltip shows it
		onlyCombat = false,
		style = "text", -- text | icon | both
		anchor = "plate", -- plate | free
		plateSide = "top", -- top | bottom | left | right
		plateGap = 2,
		units = "yards", -- yards | meters
		display = "number", -- number | bracket
		font = "fredoka", -- fredoka | changa | game
		textSize = 24,
		colors = {
			melee = { r = 0.3, g = 1, b = 0.3 }, -- where you want to be
			close = { r = 1, g = 0.82, b = 0 }, -- Sap and Blind reach it
			ranged = { r = 1, g = 0.55, b = 0.2 }, -- Throw and Distract do
			out = { r = 0.6, g = 0.6, b = 0.6 },
		},
	},
	-- At the class trainer: when the talent reset price drops. The trainer options seen to lead to the reset
	respec = { enabled = true, options = {} },
	minimapButton = { hide = false, angle = 230 },
	positions = {},
}

local function Fill(saved, default)
	for k, v in pairs(default) do
		if saved[k] == nil then
			saved[k] = type(v) == "table" and Fill({}, v) or v
		elseif type(v) == "table" and type(saved[k]) == "table" then
			Fill(saved[k], v)
		end
	end
	return saved
end

-- Every ...God addon loads for every character. With another class this one says nothing on its
-- own (a vendor's reagents or repairs, a talent reset would come out once per addon): only what you
-- ask it for, a command
function ns.Print(msg)
	if not (ns.inCommand or ns.IsRogue()) then return end
	print(L.PREFIX .. msg)
end

-- Something you asked for (a slash command, a click on the minimap button): it may answer in the
-- chat whatever the class
function ns.AsCommand(fn, ...)
	ns.inCommand = true
	local ok, err = pcall(fn, ...)
	ns.inCommand = false
	if not ok then error(err, 0) end
end

-- Fonts as shared font objects, one per file, size and outline, applied with SetFontObject.
-- Each text loading the font file itself (SetFont on the FontString) left some texts undrawn in
-- Forever: FarmGod's tabs, 23 Nov 2026, had their text, shown, at full alpha and with a width,
-- and nothing on screen. The game's font goes in first, so a font that can't load still shows
local fontObjects, fontCount = {}, 0
ns.THIN_FONT = "Fonts\\ARIALN.TTF" -- the game's narrow font, for small numbers that shouldn't weigh
function ns.UseFont(fontString, file, size, flags)
	local gameFont = GameFontNormal:GetFont()
	file, flags = file or gameFont, flags or ""
	local key = file .. "|" .. size .. "|" .. flags
	local font = fontObjects[key]
	if not font then
		fontCount = fontCount + 1
		font = CreateFont("RogueGodFont" .. fontCount)
		font:SetFont(gameFont, size, flags)
		font:SetFont(file, size, flags)
		fontObjects[key] = font
	end
	-- The font object brings its own colour and shadow: the text keeps the ones it had
	local r, g, b, a = fontString:GetTextColor()
	local sx, sy = fontString:GetShadowOffset()
	local sr, sg, sb, sa = fontString:GetShadowColor()
	fontString:SetFontObject(font)
	if r then fontString:SetTextColor(r, g, b, a) end
	if sx then fontString:SetShadowOffset(sx, sy) end
	if sr then fontString:SetShadowColor(sr, sg, sb, sa) end
end

-- The addon's round font over the game's one, in case it can't load (a new file needs the
-- game restarted)
ns.FONTS = {
	fredoka = "Interface\\AddOns\\RogueGod\\media\\FredokaOne-Regular.ttf",
	changa = "Interface\\AddOns\\RogueGod\\media\\Changa-Bold.ttf",
}
-- A soft oval of our own, for glows
ns.GLOW = "Interface\\AddOns\\RogueGod\\media\\glow.tga"

-- Forever hides some values from addons during combat
function ns.IsSecret(value)
	return issecretvalue and issecretvalue(value) or false
end

function ns.IsRogue()
	return select(2, UnitClass("player")) == "ROGUE"
end

function ns.SpellName(id)
	local name
	if C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(id) elseif GetSpellInfo then name = GetSpellInfo(id) end
	if name and not ns.IsSecret(name) then return name end
end

function ns.SpellIcon(id, fallback)
	local icon
	if C_Spell and C_Spell.GetSpellTexture then icon = C_Spell.GetSpellTexture(id) elseif GetSpellTexture then icon = GetSpellTexture(id) end
	return icon or fallback
end

-- The spell you know of these ranks, or nil. Forever may give a spell other ids: then the
-- spellbook answers for its name
function ns.KnownSpell(ids)
	for _, id in ipairs(ids) do
		local known
		if IsPlayerSpell then known = IsPlayerSpell(id) elseif IsSpellKnown then known = IsSpellKnown(id) end
		if known and not ns.IsSecret(known) then return id end
	end
	local name = ns.SpellName(ids[1])
	local info = name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	if type(info) == "table" and not ns.IsSecret(info) then
		local id = info.spellID
		if id and not ns.IsSecret(id) then return id end
		return ids[1]
	end
end

function ns.Knows(ids)
	return ns.KnownSpell(ids) ~= nil
end

-- One pixel of the screen in a frame's own units: an edge one UI unit wide comes out blurry, or
-- not at all, depending on your UI scale
function ns.OnePixel(frame)
	if not (PixelUtil and PixelUtil.GetPixelToUIUnitFactor) then return 1 end
	local scale = frame:GetEffectiveScale()
	if ns.IsSecret(scale) or not scale or scale <= 0 then return 1 end
	return PixelUtil.GetPixelToUIUnitFactor() / scale
end

-- Combo points. Forever may hide them from addons in a fight: then the game itself turns them into
-- what's drawn, through curves (as HunterGod does with the pet's health). The points are on your
-- target, out of five
ns.COMBO = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
ns.MAX_COMBO = 5

-- How many you have on your target; nil when the game won't say
function ns.ComboPoints()
	if not UnitExists("target") then return 0 end
	local points
	if GetComboPoints then
		points = GetComboPoints("player", "target")
	elseif UnitPower then
		points = UnitPower("player", ns.COMBO)
	end
	if type(points) == "number" and not ns.IsSecret(points) then return points end
end

-- A curve that gives 1 with at least `points` combo points and 0 with fewer, nil without curves
local curves = {}
function ns.ComboCurve(points)
	if curves[points] == nil then
		curves[points] = false
		if C_CurveUtil and C_CurveUtil.CreateCurve then
			local curve = C_CurveUtil.CreateCurve()
			if Enum and Enum.LuaCurveType then curve:SetType(Enum.LuaCurveType.Linear) end
			-- The share is points / 5: 0.2 a step. Halfway between two steps it changes
			local edge = (points - 0.5) / ns.MAX_COMBO
			curve:AddPoint(0, 0)
			curve:AddPoint(edge - 0.01, 0)
			curve:AddPoint(edge + 0.01, 1)
			curve:AddPoint(1, 1)
			curves[points] = curve
		end
	end
	return curves[points] or nil
end

-- 1 or 0 for "at least that many points", as a value the game may keep hidden: for SetAlpha
function ns.ComboAlpha(points)
	local have = ns.ComboPoints()
	if have then return have >= points and 1 or 0 end
	local curve = ns.ComboCurve(points)
	if curve and UnitPowerPercent then
		local ok, value = pcall(UnitPowerPercent, "player", ns.COMBO, false, curve)
		-- A hidden value is never compared: only handed to SetAlpha
		if ok and (ns.IsSecret(value) or type(value) == "number") then return value end
	end
	return 0
end

-- 12, 11 ... 1: whole seconds rounded up, as a countdown goes. The game writes it itself, as the
-- time left is secret in combat. Without it the game writes "12 s"
local formatter
function ns.SecondsFormatter()
	if formatter == nil then
		formatter = false
		local rounding = Enum and Enum.NumericRuleFormatRounding
		if rounding and C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
			local ok, made = pcall(C_StringUtil.CreateNumericRuleFormatter)
			if ok and made and pcall(made.SetBreakpoints, made, {
				{ threshold = 0, format = "" },
				{ threshold = 0.000001, format = "%d", step = 1, rounding = rounding.Up },
			}) then
				formatter = made
			end
		end
	end
	return formatter or nil
end

-- The game writing the seconds an aura has left into a text of the addon's, inside its button
function ns.BindSeconds(button, text)
	local options = ns.SecondsFormatter() and { textFormatter = ns.SecondsFormatter() }
	return pcall(button.SetDurationText, button, text, options)
		or (options and pcall(button.SetDurationText, button, text)) or false
end

-- Forever's aura container: the game itself shows the auras it's told to watch, in combat too, in
-- a button the addon dresses (initializeFrame). Nothing in there can be touched in a fight; nil when
-- the game won't make one
function ns.AuraContainer(parent, key, filter, spells, unit, dress)
	if not (CustomAuraContainerAuraProcessingPolicy and C_UnitAuras) then return end
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	if not ok or not box then return end
	box:SetAllPoints(parent)
	box:SetEnabled(false)
	box:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
	if not pcall(box.AddAuraSlot, box, key, filter, {
		candidateFilters = { includeSpellIDs = spells },
		initializeFrame = dress,
	}) then
		return
	end
	box:SetUnit(unit)
	box:SetEnabled(true)
	return box
end

-- Each module adds the function that redraws it; the options call them all
ns.refreshers = {}
function ns.RefreshAll()
	for _, refresh in ipairs(ns.refreshers) do
		refresh()
	end
end

-- Displays the player can drag around while they are unlocked
ns.movers = {}
ns.unlocked = false

function ns.PlaceFrame(frame)
	local p = ns.db.positions[frame.moverKey]
	-- Some displays sit on something of the game's until you move them
	if not p and frame.placeDefault and frame:placeDefault() then return end
	p = p or frame.defaultPoint
	frame:ClearAllPoints()
	frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

-- While unlocked each display gets a box on top of it, big enough to grab even when the display
-- is small or full of buttons
local function SizeHandle(frame)
	local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
	if ns.IsSecret(w) or ns.IsSecret(h) then w, h = 0, 0 end
	frame.mover:SetSize(max(w + 16, 140), max(h + 16, 44))
end

function ns.Movable(frame, key, defaultPoint, label)
	frame.moverKey = key
	frame.defaultPoint = defaultPoint
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	local handle = CreateFrame("Frame", nil, frame)
	handle:SetPoint("CENTER")
	handle:SetFrameLevel(frame:GetFrameLevel() + 20)
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", function()
		if not InCombatLockdown() then frame:StartMoving() end
	end)
	handle:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		local point, _, relPoint, x, y = frame:GetPoint()
		if x and not ns.IsSecret(x) then
			ns.db.positions[key] = { point, relPoint, x, y }
		end
	end)
	local box = handle:CreateTexture(nil, "BACKGROUND")
	box:SetAllPoints()
	box:SetColorTexture(ns.ACCENT[1], ns.ACCENT[2], ns.ACCENT[3], 0.3)
	local name = handle:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	name:SetPoint("CENTER")
	name:SetText(label)
	handle:Hide()
	frame.mover = handle
	ns.movers[key] = frame
	ns.PlaceFrame(frame)
end

function ns.SetUnlocked(on)
	-- Another class has nothing of this addon to move
	if on and not ns.IsRogue() then
		ns.Print(L.OTHER_CLASS)
		return
	end
	if InCombatLockdown() then
		ns.Print(L.NOT_IN_COMBAT)
		return
	end
	ns.unlocked = on
	if not on then
		for _, frame in pairs(ns.movers) do ns.PlaceFrame(frame) end
	end
	ns.RefreshAll() -- while unlocked the displays show a sample, so the boxes fit them
	-- Every ...God addon loads for every character: with another class nothing of this one shows,
	-- not even the boxes to drag
	local mine = ns.IsRogue()
	for _, frame in pairs(ns.movers) do
		SizeHandle(frame)
		frame.mover:SetShown(on and mine)
	end
	ns.Print(on and L.UNLOCKED or L.LOCKED)
end

-- Slash command words: each module adds its own
ns.commands = {}

local function Help()
	for _, line in ipairs(L.HELP) do
		print(line)
	end
end

ns.commands.unlock = function() ns.SetUnlocked(true) end
ns.commands.desbloquear = ns.commands.unlock
ns.commands.lock = function() ns.SetUnlocked(false) end
ns.commands.bloquear = ns.commands.lock
ns.commands.help = Help
ns.commands.ayuda = Help

SLASH_ROGUEGOD1 = "/roguegod"
SLASH_ROGUEGOD2 = "/picaro"
SLASH_ROGUEGOD3 = "/pícaro"
SlashCmdList.ROGUEGOD = function(msg)
	local word = strlower(strtrim(msg or ""))
	if word == "" then
		if ns.ToggleOptions then ns.ToggleOptions() end
		return
	end
	local command = ns.commands[word]
	if command then
		ns.AsCommand(command, word)
	else
		Help()
	end
end

-- Saved settings that need more than filling in. 2 (1.0.2): Kick's warning was 36 by default in
-- 1.0.0 and 1.0.1, too big; left as it was it takes the new size, one you chose stays
local SETTINGS_VERSION = 2
function ns.MigrateSettings(saved, fresh)
	if not fresh and (saved.version or 1) < 2 and type(saved.interrupt) == "table" and saved.interrupt.size == 36 then
		saved.interrupt.size = defaults.interrupt.size
	end
	saved.version = SETTINGS_VERSION
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, name)
	if name ~= addonName then return end
	local fresh = RogueGodDB == nil
	RogueGodDB = Fill(RogueGodDB or {}, defaults)
	ns.MigrateSettings(RogueGodDB, fresh)
	ns.db = RogueGodDB
	self:UnregisterEvent("ADDON_LOADED")
end)
