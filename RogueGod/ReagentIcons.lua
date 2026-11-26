local _, ns = ...
local L = ns.L

-- Reagents running low (Reagents.lua, the same file in every ...God addon: Flash Powder for Vanish,
-- Blinding Powder for Blind): an icon each in the row above you, with how many are left, grey with
-- none. Out of combat only: there's no shopping in a fight. The tooltip says what spends it
local POOL = 3 -- more than a rogue's reagents
local frames = {}
local inCombat = false

local function Dead()
	local dead = UnitIsDeadOrGhost("player")
	if ns.IsSecret(dead) then dead = false end
	return dead
end

local function ItemIcon(item)
	local icon = item and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item)
	if icon and not ns.IsSecret(icon) then return icon end
	return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function ns.UpdateReagents()
	if #frames == 0 then return end
	local list
	if ns.unlocked and ns.db.reagents.enabled and ns.IsRogue() then
		-- Samples to drag around with the rest: one of each
		list = {}
		for _, r in ipairs(ns.REAGENTS.ROGUE or {}) do
			list[#list + 1] = { item = r.item, count = 1, text = "", uses = "" }
		end
	elseif inCombat or InCombatLockdown() or Dead() or not ns.IsRogue() then
		list = {}
	else
		list = ns.ReagentReminders()
	end
	for i, f in ipairs(frames) do
		local r = list[i]
		f.entry = r
		if r then
			f.icon:SetTexture(ItemIcon(r.item))
			f.icon:SetDesaturated(r.count == 0)
			f.count:SetText(tostring(r.count))
			f:Show()
		else
			f:Hide()
		end
	end
end

-- Reagents.lua says when your bags or spells change
ns.ReagentsChanged = ns.UpdateReagents

local function Tooltip(f)
	return function(tip)
		local r = f.entry
		if not r then return end
		tip:AddLine(r.text or "")
		if r.uses and r.uses ~= "" then tip:AddLine(r.uses, 0.7, 0.7, 0.7, true) end
	end
end

-- For the tests
function ns.ReagentState()
	return { frames = frames }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		for i = 1, POOL do
			local f = CreateFrame("Frame", "RogueGodReagent" .. i, UIParent)
			f:SetFrameStrata("MEDIUM")
			ns.StyleReminder(f)
			f.count = f:CreateFontString(nil, "OVERLAY")
			f.count:SetPoint("BOTTOMRIGHT", -2, 2)
			ns.UseFont(f.count, ns.THIN_FONT, 13, "OUTLINE")
			f:Hide()
			frames[i] = f
			ns.AddReminder("reagent" .. i, f, nil, Tooltip(f))
		end
		table.insert(ns.refreshers, ns.UpdateReagents)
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
	ns.UpdateReagents()
end)
