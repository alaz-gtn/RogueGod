local _, ns = ...
local L = ns.L

-- The icon reminders above your character (the poison on each weapon, the poisons and reagents in
-- your bags, your gathering tracking) share one look and one place: side by side, always centred on one point whatever
-- shows, and dragged together. Some do something on a click. The game doesn't let addons show,
-- hide or move a button that casts during a fight, so the icons are plain frames that come and go
-- any time, and the click is a secure button laid on top of them out of combat only
local SIZE, GAP = 40, 10
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 220 } -- above your character, clear of it

local members = {} -- in order, left to right: { key, frame, action, tooltip, x, click }
local fighting = false -- from the start of a fight: other modules' updates mustn't bring a button back
local group = CreateFrame("Frame", "RogueGodReminders", UIParent)
group:SetSize(SIZE, SIZE)
ns.REMINDER_SIZE = SIZE

local styled = {}

-- A black line one pixel wide around the outside, as FarmGod's window has: four strips, the top
-- and bottom ones a pixel longer each way to close the corners. A line one UI unit wide is less than
-- a pixel at most UI scales, and the game drew it on some sides and not others
local function Edges(frame)
	local px = ns.OnePixel(frame)
	local top, bottom, left, right = unpack(frame.lines)
	top:ClearAllPoints()
	top:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -px, 0)
	top:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", px, 0)
	top:SetHeight(px)
	bottom:ClearAllPoints()
	bottom:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -px, 0)
	bottom:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", px, 0)
	bottom:SetHeight(px)
	left:ClearAllPoints()
	left:SetPoint("TOPRIGHT", frame, "TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 0, 0)
	left:SetWidth(px)
	right:ClearAllPoints()
	right:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
	right:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 0)
	right:SetWidth(px)
end
ns.StyleEdges = Edges

-- The same size and the same thin black edge for every icon
function ns.StyleReminder(frame, size)
	frame:SetSize(size or SIZE, size or SIZE)
	frame.lines = {}
	for i = 1, 4 do
		frame.lines[i] = frame:CreateTexture(nil, "BORDER")
		frame.lines[i]:SetColorTexture(0, 0, 0, 1)
	end
	frame.icon = frame:CreateTexture(nil, "ARTWORK")
	frame.icon:SetAllPoints()
	frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	Edges(frame)
	styled[#styled + 1] = frame
end

local function Overlay_OnEnter(self)
	local m = self.member
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	if m.tooltip then m.tooltip(GameTooltip) end
	if self.hint then GameTooltip:AddLine(self.hint, 0.4, 0.7, 1, true) end
	GameTooltip:Show()
end

-- The icon itself, under its click (or with none): its tooltip, out of combat only, so in a fight
-- the icons never catch the mouse
local function Icon_OnEnter(self)
	local m = self.member
	if not m.tooltip then return end
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	m.tooltip(GameTooltip)
	GameTooltip:Show()
end

-- The secure buttons follow the icons, out of combat. A member's action says what a left click
-- does, as the secure button's attributes (type1 = "item", item1 = ..., ["target-slot1"] = 16 puts
-- a poison on the main hand), and the tooltip's line for it
local function Sync()
	if fighting or InCombatLockdown() then return end
	for _, m in ipairs(members) do
		local click = m.click
		if click then
			local attrs, hint
			if m.frame:IsShown() and not ns.unlocked then attrs, hint = m.action() end
			if attrs then
				if click.x ~= m.x then
					click:ClearAllPoints()
					click:SetPoint("CENTER", group, "CENTER", m.x, 0)
					click.x = m.x
				end
				-- What the last action set and this one doesn't goes
				for name in pairs(click.attrs) do
					if attrs[name] == nil then click:SetAttribute(name, nil) end
				end
				for name, value in pairs(attrs) do
					if click:GetAttribute(name) ~= value then click:SetAttribute(name, value) end
				end
				click.attrs = attrs
				click.hint = hint
				click:Show()
			else
				click:Hide()
			end
		end
	end
end
ns.SyncReminders = Sync

-- Side by side, centred on the group's point
function ns.LayoutReminders()
	local shown = {}
	for _, m in ipairs(members) do
		if m.frame:IsShown() then shown[#shown + 1] = m end
	end
	local total = #shown * SIZE + max(#shown - 1, 0) * GAP
	local x = (SIZE - total) / 2
	for _, m in ipairs(shown) do
		if m.x ~= x then
			m.frame:ClearAllPoints()
			m.frame:SetPoint("CENTER", group, "CENTER", x, 0)
			m.x = x
		end
		x = x + SIZE + GAP
	end
	group:SetSize(max(total, SIZE), SIZE)
	Sync()
end

-- A reminder joins the row. action: what a click does while it shows (nil for nothing); tooltip:
-- lines above the click's
function ns.AddReminder(key, frame, action, tooltip)
	local m = { key = key, frame = frame, action = action, tooltip = tooltip }
	if action then
		local click = CreateFrame("Button", "RogueGodReminderClick" .. key, UIParent, "SecureActionButtonTemplate")
		click:SetSize(SIZE, SIZE)
		click:SetFrameStrata(frame:GetFrameStrata() or "MEDIUM")
		click:SetFrameLevel((frame:GetFrameLevel() or 1) + 5)
		click:RegisterForClicks("AnyUp", "AnyDown")
		click:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		click:SetScript("OnEnter", Overlay_OnEnter)
		click:SetScript("OnLeave", GameTooltip_Hide)
		click:Hide()
		click.member = m
		click.attrs = {}
		m.click = click
	end
	members[#members + 1] = m
	frame.member = m
	if tooltip then
		frame:SetScript("OnEnter", Icon_OnEnter)
		frame:SetScript("OnLeave", GameTooltip_Hide)
		frame:EnableMouse(not InCombatLockdown())
	end
	frame:HookScript("OnShow", ns.LayoutReminders)
	frame:HookScript("OnHide", ns.LayoutReminders)
	return m
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
-- The screen's pixel changes with the UI scale and the window's size
pcall(events.RegisterEvent, events, "UI_SCALE_CHANGED")
pcall(events.RegisterEvent, events, "DISPLAY_SIZE_CHANGED")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" or event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
		if event == "PLAYER_LOGIN" then ns.Movable(group, "reminders", DEFAULT_POINT, L.REMINDERS) end
		for _, frame in ipairs(styled) do Edges(frame) end
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- The last moment the game lets them go: no hidden button left to click in the fight, nor
		-- hanging from the row, which then may grow and move freely as reminders come and go
		fighting = true
		for _, m in ipairs(members) do
			if m.click then
				m.click:Hide()
				m.click:ClearAllPoints()
				m.click.x = nil
			end
			if m.tooltip then m.frame:EnableMouse(false) end
		end
		return
	elseif event == "PLAYER_REGEN_ENABLED" then
		fighting = false
		for _, m in ipairs(members) do
			if m.tooltip then m.frame:EnableMouse(true) end
		end
	end
	ns.LayoutReminders()
end)

ns.RemindersState = function() return group, members end
