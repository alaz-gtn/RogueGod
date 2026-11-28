local _, ns = ...
local L = ns.L

-- Poisons: a reminder for each weapon without one, or with little time or few charges left, and
-- for the poisons running low in your bags (the powders are Reagents.lua's, the family's). A click puts the poison on, out of combat:
-- the secure button uses the poison and then the weapon's slot (type "item" and "target-slot", as
-- Blizzard's SecureTemplates.lua does it in Forever). Forever's poisons last 30 minutes and need
-- the same levels as Classic's (Wowhead's Forever items)

-- Each kind's ranks: { item, the level it needs }
ns.POISONS = {
	instant = { { 6947, 20 }, { 6949, 28 }, { 6950, 36 }, { 8926, 44 }, { 8927, 52 }, { 8928, 60 } },
	deadly = { { 2892, 30 }, { 2893, 38 }, { 8984, 46 }, { 8985, 54 }, { 20844, 60 } },
	crippling = { { 3775, 20 }, { 3776, 50 } },
	mindnumbing = { { 5237, 24 }, { 6951, 38 }, { 9186, 52 } },
	wound = { { 10918, 32 }, { 10920, 40 }, { 10921, 48 }, { 10922, 56 } },
}
ns.POISON_KINDS = { "instant", "deadly", "crippling", "mindnumbing", "wound" }
-- What each hand gets while you haven't said and the addon hasn't seen: the usual pairing
local AUTO = {
	main = { "instant", "deadly", "wound", "crippling", "mindnumbing" },
	off = { "deadly", "instant", "wound", "crippling", "mindnumbing" },
}
local HANDS = { { key = "main", slot = 16, enum = "MainHand" }, { key = "off", slot = 17, enum = "OffHand" } }
local POISON_LEVEL = 20
local POISONS_SKILL = 2842
local WEAPON_CLASS = 2
local CHECK_EVERY = 1 -- s: the time left crossing the warning needs no event
local APPLY_WAIT = 6 -- s after a poison's cast for the weapon to show it

local db
local byItem = {} -- item: its kind
for kind, ranks in pairs(ns.POISONS) do
	for _, rank in ipairs(ranks) do byItem[rank[1]] = kind end
end
-- The poison on each hand: { left, charges } or false; nil until the game has said once, so a weapon
-- isn't taken for unpoisoned before the addon knows
local enchants
local readable = false -- whether the game said, the last time it was asked
local applying -- a poison just cast: { kind, at, before }
local casting -- one being cast: the weapons as it started
local frames = {} -- the reminders: main, off, stock

local function AnySecret(...)
	for i = 1, select("#", ...) do
		if ns.IsSecret((select(i, ...))) then return true end
	end
	return false
end

local function Count(item)
	local count
	if C_Item and C_Item.GetItemCount then count = C_Item.GetItemCount(item) elseif GetItemCount then count = GetItemCount(item) end
	if type(count) ~= "number" or ns.IsSecret(count) then return 0 end
	return count
end

local function Level()
	local level = UnitLevel("player")
	if type(level) ~= "number" or ns.IsSecret(level) then return 60 end
	return level
end

-- Both are given an item or nothing: the game's functions throw on nil
local function ItemName(item)
	local name = item and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item)
	if name and not ns.IsSecret(name) then return name end
end

local function ItemIcon(item)
	local icon = item and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item)
	if icon and not ns.IsSecret(icon) then return icon end
	return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- A kind's name as the game writes it: its first rank has no number
function ns.PoisonName(kind)
	return ItemName(ns.POISONS[kind][1][1]) or L.POISON_NAMES[kind] or kind
end

local function CanUse(kind)
	return ns.POISONS[kind][1][2] <= Level()
end

-- The best rank of a kind for your level: the best you carry, or else the best you could buy
local function BestItem(kind, carriedOnly)
	local level, best, carried = Level(), nil, nil
	for _, rank in ipairs(ns.POISONS[kind] or {}) do
		if rank[2] <= level then
			best = rank[1]
			if Count(rank[1]) > 0 then carried = rank[1] end
		end
	end
	if carriedOnly then return carried end
	return carried or best
end

-- How many of a kind you carry that you can use
local function KindCount(kind)
	local n, level = 0, Level()
	for _, rank in ipairs(ns.POISONS[kind]) do
		if rank[2] <= level then n = n + Count(rank[1]) end
	end
	return n
end
ns.PoisonCount = KindCount

-- The poison a hand should have: the one you chose, or the one you put on it last, or the usual
-- one (one you carry first)
function ns.PoisonWanted(hand)
	local choice = db[hand]
	-- One you're still too low for (Deadly before 30) waits: the usual one meanwhile
	if choice and choice ~= "auto" and ns.POISONS[choice] and CanUse(choice) then return choice end
	local last = db.last[hand]
	if last and ns.POISONS[last] and CanUse(last) then return last end
	for _, kind in ipairs(AUTO[hand]) do
		if CanUse(kind) and KindCount(kind) > 0 then return kind end
	end
	for _, kind in ipairs(AUTO[hand]) do
		if CanUse(kind) then return kind end
	end
	return AUTO[hand][1]
end

-- What a click puts on: the poison the hand should have, or with none of it in your bags another
-- you carry
local function ApplyItem(hand)
	local item = BestItem(ns.PoisonWanted(hand), true)
	if item then return item end
	for _, kind in ipairs(AUTO[hand]) do
		item = BestItem(kind, true)
		if item then return item end
	end
end

-- A weapon in that slot (not an off-hand frill)
local function HasWeapon(slot)
	local item = GetInventoryItemID("player", slot)
	if not item or ns.IsSecret(item) then return false end
	if C_Item and C_Item.GetItemInfoInstant then
		local classID = select(6, C_Item.GetItemInfoInstant(item))
		if classID ~= nil and not ns.IsSecret(classID) then return classID == WEAPON_CLASS end
	end
	return true
end

-- The poison on each hand: { left = seconds, charges } or false; nil when the game won't say
local function ReadEnchants()
	local types = Enum and Enum.ItemEnchantType
	if C_Item and C_Item.GetWeaponEnchantInfo and types and Enum.WeaponSlot then
		local out = {}
		for _, hand in ipairs(HANDS) do
			local list = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot[hand.enum])
			if ns.IsSecret(list) then return nil end
			local found = false
			-- Every entry, as Blizzard's own buff frame takes them: the list isn't a plain sequence
			-- from 1, so ipairs saw nothing and every weapon looked unpoisoned (1.0.0 to 1.4.0)
			for _, e in pairs(type(list) == "table" and list or {}) do
				if ns.IsSecret(e) then return nil end
				if type(e) == "table" then
					if AnySecret(e.hasEnchant, e.enchantType, e.timeLeft, e.charges) then return nil end
					-- One that runs out: a poison or a sharpening stone (temporary), or an imbue; a poison
					-- first when both are on. Never a permanent enchant
					if e.hasEnchant and e.enchantType ~= types.Permanent
						and (not found or e.enchantType == types.Temporary) then
						found = { left = (e.timeLeft or 0) / 1000, charges = e.charges or 0 }
					end
				end
			end
			out[hand.key] = found
		end
		return out
	end
	if GetWeaponEnchantInfo then
		local hasMain, mainLeft, mainCharges, _, hasOff, offLeft, offCharges = GetWeaponEnchantInfo()
		if AnySecret(hasMain, mainLeft, mainCharges, hasOff, offLeft, offCharges) then return nil end
		return {
			main = hasMain and { left = (mainLeft or 0) / 1000, charges = mainCharges or 0 } or false,
			off = hasOff and { left = (offLeft or 0) / 1000, charges = offCharges or 0 } or false,
		}
	end
end

-- Do you use poisons: level 20, and the skill or a poison in your bags
local function UsesPoisons()
	if Level() < POISON_LEVEL then return false end
	if ns.Knows({ POISONS_SKILL }) then return true end
	for item in pairs(byItem) do
		if Count(item) > 0 then return true end
	end
	return false
end

local function Clock(seconds)
	seconds = max(floor(seconds + 0.5), 0)
	if seconds >= 60 then return format("%d:%02d", floor(seconds / 60), seconds % 60) end
	return format(L.SECONDS, seconds)
end

-- Running out: little time or few charges left
local function Low(e)
	if not e then return false end
	if e.left > 0 and e.left < db.warnMinutes * 60 then return true end
	return e.charges > 0 and e.charges <= db.warnCharges
end

local function Busy()
	local dead = UnitIsDeadOrGhost("player")
	if dead and not ns.IsSecret(dead) then return true end
	local taxi = UnitOnTaxi and UnitOnTaxi("player")
	return taxi and not ns.IsSecret(taxi) or false
end

-- The reminder frames: an icon with the hand's tag in a corner, the charges in the other and the
-- time left under it
local function Reminder(key)
	local f = CreateFrame("Frame", "RogueGodPoison" .. key, UIParent)
	f:SetFrameStrata("MEDIUM")
	ns.StyleReminder(f)
	f.tag = f:CreateFontString(nil, "OVERLAY")
	f.tag:SetPoint("TOPLEFT", 2, -2)
	ns.UseFont(f.tag, ns.THIN_FONT, 11, "OUTLINE")
	f.tag:SetTextColor(1, 0.957, 0.408)
	f.count = f:CreateFontString(nil, "OVERLAY")
	f.count:SetPoint("BOTTOMRIGHT", -2, 2)
	ns.UseFont(f.count, ns.THIN_FONT, 13, "OUTLINE")
	f.text = f:CreateFontString(nil, "OVERLAY")
	f.text:SetPoint("TOP", f, "BOTTOM", 0, -3)
	ns.UseFont(f.text, ns.THIN_FONT, 12, "OUTLINE")
	f:Hide()
	frames[key] = f
	return f
end

local function Paint(f, icon, grey, tag, count, text)
	f.icon:SetTexture(icon)
	f.icon:SetDesaturated(grey and true or false)
	f.tag:SetText(tag or "")
	f.count:SetText(count or "")
	f.text:SetText(text or "")
	f:Show()
end

-- One hand's reminder: shown without a poison or with it running out
local function UpdateHand(hand, slot, sample)
	local f = frames[hand]
	local tag = hand == "main" and L.HAND_MAIN_SHORT or L.HAND_OFF_SHORT
	local item = ApplyItem(hand) or BestItem(ns.PoisonWanted(hand))
	if sample then
		Paint(f, ItemIcon(item), hand == "main", tag, hand == "off" and "8" or nil, hand == "off" and Clock(155) or nil)
		return
	end
	-- Nothing said yet: no reminder rather than a wrong one
	if not enchants then
		f:Hide()
		return
	end
	local e = enchants[hand]
	if not HasWeapon(slot) or (e and not Low(e)) then
		f:Hide()
		return
	end
	if not e then
		-- Without a poison: grey, or in colour when you carry one to put on
		Paint(f, ItemIcon(item), ApplyItem(hand) == nil, tag)
		return
	end
	local timeLow = e.left > 0 and e.left < db.warnMinutes * 60
	local chargesLow = e.charges > 0 and e.charges <= db.warnCharges
	Paint(f, ItemIcon(item), false, tag, chargesLow and tostring(e.charges) or nil, timeLow and Clock(e.left) or nil)
end

-- The poisons you use running low in your bags: the kind with fewest, if under the line
local function UpdateStock(sample)
	local f = frames.stock
	if sample then
		Paint(f, ItemIcon(BestItem(ns.PoisonWanted("main"))), false, nil, "3")
		return
	end
	local worst, fewest
	for _, hand in ipairs(HANDS) do
		if HasWeapon(hand.slot) then
			local kind = ns.PoisonWanted(hand.key)
			local n = KindCount(kind)
			if CanUse(kind) and (not fewest or n < fewest) then worst, fewest = kind, n end
		end
	end
	if not worst or fewest >= db.stockLow then
		f:Hide()
		return
	end
	f.kind = worst
	Paint(f, ItemIcon(BestItem(worst)), fewest == 0, nil, tostring(fewest))
end

local function HideAll()
	for _, f in pairs(frames) do f:Hide() end
end

-- Did a poison just cast go on a hand? The one whose enchant came, or came back fresh
local function Learn()
	if not applying then return end
	if GetTime() - applying.at > APPLY_WAIT then
		applying = nil
		return
	end
	for _, hand in ipairs(HANDS) do
		local now, before = enchants[hand.key], applying.before[hand.key]
		if now and (not before or now.left > before.left + 60) then
			db.last[hand.key] = applying.kind
			applying = nil
			return
		end
	end
end

function ns.UpdatePoisons()
	if not db then return end
	local read = ReadEnchants()
	readable = read ~= nil
	if read then
		enchants = read
		Learn()
	end
	if not (db.enabled and ns.IsRogue()) then
		HideAll()
		return
	end
	local sample = ns.unlocked
	if not sample and (Busy() or not UsesPoisons()) then
		HideAll()
		return
	end
	local fight = InCombatLockdown() or UnitAffectingCombat("player") == true
	for _, hand in ipairs(HANDS) do
		if sample or db.combat or not fight then
			UpdateHand(hand.key, hand.slot, sample)
		else
			frames[hand.key]:Hide()
		end
	end
	-- Shopping can wait for the end of a fight
	if sample or (db.stock and not fight) then UpdateStock(sample) else frames.stock:Hide() end
	-- A reminder that stays may click something else now (or nothing)
	ns.SyncReminders()
end

-- The click: the poison the hand should have, if you carry it
local function HandAction(hand, slot)
	return function()
		if not db.click then return end
		local item = ApplyItem(hand)
		if not item then return end
		return { type1 = "item", item1 = "item:" .. item, ["target-slot1"] = slot },
			format(L.CLICK_POISON, ItemName(item) or ns.PoisonName(byItem[item]), Count(item))
	end
end

local function HandTooltip(hand, slot)
	return function(tip)
		local weapon = GetInventoryItemID("player", slot)
		tip:AddLine(hand == "main" and L.HAND_MAIN or L.HAND_OFF)
		local name = weapon and ItemName(weapon)
		if name then tip:AddLine(name, 1, 1, 1) end
		local e = enchants and enchants[hand]
		if e then
			tip:AddLine(format(L.POISON_LEFT, Clock(e.left), e.charges), 1, 0.82, 0)
		else
			tip:AddLine(L.POISON_NONE, 1, 0.3, 0.3)
		end
		if not ApplyItem(hand) then
			tip:AddLine(format(L.POISON_NONE_BAGS, ns.PoisonName(ns.PoisonWanted(hand))), 0.7, 0.7, 0.7, true)
		end
	end
end

local function StockTooltip(tip)
	tip:AddLine(L.POISON_STOCK)
	for _, kind in ipairs(ns.POISON_KINDS) do
		local n = KindCount(kind)
		if n > 0 or kind == frames.stock.kind then
			tip:AddLine(format("%s: %d", ns.PoisonName(kind), n), 1, 1, 1)
		end
	end
	tip:AddLine(format(L.POISON_STOCK_HINT, db.stockLow), 0.7, 0.7, 0.7, true)
end

-- What the game hands over for a hand, as it comes: each entry's key, kind, seconds and charges
local function Raw(hand)
	if not (C_Item and C_Item.GetWeaponEnchantInfo and Enum and Enum.WeaponSlot) then return "-" end
	local list = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot[hand.enum])
	if ns.IsSecret(list) then return "secret" end
	local parts = {}
	for key, e in pairs(type(list) == "table" and list or {}) do
		if ns.IsSecret(e) or type(e) ~= "table" then
			parts[#parts + 1] = format("[%s] ?", tostring(key))
		elseif AnySecret(e.hasEnchant, e.enchantType, e.timeLeft, e.charges) then
			parts[#parts + 1] = format("[%s] secret", tostring(key))
		else
			parts[#parts + 1] = format("[%s] %s type %s, %ds, %s ch", tostring(key), e.hasEnchant and "on" or "off",
				tostring(e.enchantType), floor((e.timeLeft or 0) / 1000), tostring(e.charges))
		end
	end
	return #parts > 0 and table.concat(parts, " ") or "empty"
end

-- What it reads, for /roguegod poisons
local function Report()
	local parts = {}
	for _, hand in ipairs(HANDS) do
		local e = enchants and enchants[hand.key]
		local state = not HasWeapon(hand.slot) and L.POISON_NO_WEAPON
			or e and format(L.POISON_LEFT, Clock(e.left), e.charges) or L.POISON_NONE
		parts[#parts + 1] = format("%s: %s (%s)", hand.key == "main" and L.HAND_MAIN or L.HAND_OFF, state,
			ns.PoisonName(ns.PoisonWanted(hand.key)))
	end
	ns.Print(table.concat(parts, "; ") .. (readable and "" or " " .. L.POISON_HIDDEN))
	local counts = {}
	for _, kind in ipairs(ns.POISON_KINDS) do
		local n = KindCount(kind)
		if n > 0 then counts[#counts + 1] = format("%s %d", ns.PoisonName(kind), n) end
	end
	ns.Print(format(L.POISON_BAGS, #counts > 0 and table.concat(counts, ", ") or L.NONE))
	-- And the game's own answer, to tell what it hands over if something looks wrong
	ns.Print(format("C_Item.GetWeaponEnchantInfo: %s %s; %s %s", L.HAND_MAIN_SHORT, Raw(HANDS[1]), L.HAND_OFF_SHORT, Raw(HANDS[2])))
end
ns.commands.poisons = Report
ns.commands.venenos = Report

-- For the tests
function ns.PoisonsState()
	return { frames = frames, enchants = enchants, applying = applying }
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
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.poisons
		for _, hand in ipairs(HANDS) do
			local m = ns.AddReminder(hand.key, Reminder(hand.key), HandAction(hand.key, hand.slot), HandTooltip(hand.key, hand.slot))
			-- A click says which hand the poison went on. Not a stand-in for one you ran out of:
			-- that would make it the hand's poison for good once you restock
			m.click:HookScript("PostClick", function(button)
				local item = button.attrs and button.attrs.item1
				local kind = item and byItem[tonumber(item:match("(%d+)"))]
				if kind and kind == ns.PoisonWanted(hand.key) then db.last[hand.key] = kind end
			end)
		end
		ns.AddReminder("stock", Reminder("stock"), nil, StockTooltip)
		table.insert(ns.refreshers, ns.UpdatePoisons)
		Listen("UNIT_INVENTORY_CHANGED", "player")
		Listen("UNIT_SPELLCAST_START", "player")
		Listen("UNIT_SPELLCAST_SUCCEEDED", "player")
		Listen("PLAYER_EQUIPMENT_CHANGED")
		Listen("BAG_UPDATE_DELAYED")
		Listen("PLAYER_LEVEL_UP")
		Listen("SPELLS_CHANGED")
		Listen("PLAYER_REGEN_DISABLED")
		Listen("PLAYER_REGEN_ENABLED")
		Listen("PLAYER_DEAD")
		Listen("PLAYER_ALIVE")
		Listen("PLAYER_UNGHOST")
		Listen("GET_ITEM_INFO_RECEIVED")
		local waited = 0
		self:SetScript("OnUpdate", function(_, elapsed)
			waited = waited + elapsed
			if waited < CHECK_EVERY then return end
			waited = 0
			ns.UpdatePoisons()
		end)
		ns.UpdatePoisons()
	elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_SUCCEEDED" then
		-- Putting a poison on (a 3 second cast): its spell has the poison's name. The weapons are
		-- looked at as it starts, as the game may poison the weapon before it says the cast is done
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		local name = ns.SpellName(spellID)
		if not name then return end
		for item, kind in pairs(byItem) do
			if ItemName(item) == name then
				if event == "UNIT_SPELLCAST_START" or not (casting and casting.kind == kind and GetTime() - casting.at < 5) then
					local before = {}
					for _, hand in ipairs(HANDS) do before[hand.key] = enchants and enchants[hand.key] end
					casting = { kind = kind, at = GetTime(), before = before }
				end
				if event == "UNIT_SPELLCAST_SUCCEEDED" then
					applying = { kind = kind, at = GetTime(), before = casting.before }
					casting = nil
					ns.UpdatePoisons()
				end
				return
			end
		end
	else
		ns.UpdatePoisons()
	end
end)
