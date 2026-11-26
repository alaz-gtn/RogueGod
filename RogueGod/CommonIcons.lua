local _, ns = ...
local L = ns.L

-- The family's shared reminders, as icons in RogueGod's row, out of combat only:
-- - GroupBuffs.lua: a buff of yours someone in your group is missing, how many lack it, and a click
--   that casts it on the first of them in range (a rogue has none: this stays empty for you)
-- - Repair.lua: your gear wearing out and your bags filling up, with the % or the free slots
local GROUP_POOL = 3
local frames = { group = {}, repair = {} }
local inCombat = false

local function Dead()
	local dead = UnitIsDeadOrGhost("player")
	if ns.IsSecret(dead) then dead = false end
	return dead
end

local function Quiet()
	return inCombat or InCombatLockdown() or Dead() or not ns.IsRogue()
end

local function Icon(name)
	local f = CreateFrame("Frame", name, UIParent)
	f:SetFrameStrata("MEDIUM")
	ns.StyleReminder(f)
	f.count = f:CreateFontString(nil, "OVERLAY")
	f.count:SetPoint("BOTTOMRIGHT", -2, 2)
	ns.UseFont(f.count, ns.THIN_FONT, 13, "OUTLINE")
	f:Hide()
	return f
end

local function Fill(f, entry, icon, count)
	f.entry = entry
	if not entry then
		f:Hide()
		return
	end
	f.icon:SetTexture(icon)
	f.count:SetText(count or "")
	f:Show()
end

function ns.UpdateGroupBuffs()
	if #frames.group == 0 then return end
	local list = Quiet() and {} or ns.GroupBuffReminders()
	for i, f in ipairs(frames.group) do
		local g = list[i]
		Fill(f, g, g and g.icon, g and tostring(g.count))
	end
	ns.SyncReminders() -- a click may go to someone else now
end

-- What the corner says: the gear's % or the bags' free slots
local function Corner(r)
	if r.key == "repair" then
		local worst = ns.WorstDurability and ns.WorstDurability()
		return worst and (worst .. "%") or ""
	end
	return r.text and r.text:match("(%d+)") or "0"
end

function ns.UpdateRepair()
	if not frames.repair.repair then return end
	local list
	if ns.unlocked and ns.db.repair.enabled and ns.IsRogue() then
		-- Samples to drag around with the rest
		list = { { key = "repair", icon = "Interface\\Icons\\Trade_BlackSmithing", text = "" },
			{ key = "bags", icon = "Interface\\Icons\\INV_Misc_Bag_08", text = "1" } }
	elseif Quiet() then
		list = {}
	else
		list = ns.RepairReminders()
	end
	local byKey = {}
	for _, r in ipairs(list) do byKey[r.key] = r end
	for key, f in pairs(frames.repair) do
		local r = byKey[key]
		Fill(f, r, r and r.icon, r and (ns.unlocked and (key == "repair" and "20%" or "1") or Corner(r)))
	end
end

-- The shared files say when what they'd show may have changed
ns.GroupBuffsChanged = ns.UpdateGroupBuffs
ns.RepairChanged = ns.UpdateRepair

local function Tooltip(f)
	return function(tip)
		local e = f.entry
		if not e then return end
		tip:AddLine(e.text or "")
	end
end

-- A group buff's click: its spell on the first who lacks it in range, if there is one
local function GroupAction(f)
	return function()
		local g = f.entry
		if not (g and g.spell and g.unit) then return end
		return { type1 = "spell", spell1 = g.spell, unit1 = g.unit }, g.click
	end
end

-- For the tests
function ns.CommonIconsState()
	return frames
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		for i = 1, GROUP_POOL do
			local f = Icon("RogueGodGroupBuff" .. i)
			frames.group[i] = f
			ns.AddReminder("group" .. i, f, GroupAction(f), Tooltip(f))
		end
		for _, key in ipairs({ "repair", "bags" }) do
			local f = Icon("RogueGod" .. key)
			frames.repair[key] = f
			ns.AddReminder(key, f, nil, Tooltip(f))
		end
		table.insert(ns.refreshers, ns.UpdateGroupBuffs)
		table.insert(ns.refreshers, ns.UpdateRepair)
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("PLAYER_DEAD")
		self:RegisterEvent("PLAYER_UNGHOST")
		self:RegisterEvent("PLAYER_ALIVE")
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
	end
	ns.UpdateGroupBuffs()
	ns.UpdateRepair()
end)
