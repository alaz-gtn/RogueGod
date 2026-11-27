local addonName, ns = ...
local L = ns.L

-- A dark window with a menu down the side, in the rogue's class colour, as HunterGod's. Square
-- pieces only: Forever's client draws icons cut round with a mask as stripes
local WIDTH, HEIGHT = 660, 560
local SIDE = 170 -- the menu
local TOP = 60 -- the title bar
local PAGE_WIDTH = WIDTH - SIDE - 40
local ACCENT = ns.ACCENT
local TEXT = { 0.93, 0.93, 0.9 }
local MUTED = { 0.6, 0.62, 0.58 }
local window, scroll, scrollBar
local tabs, pages = {}, {}

local SpellName, SpellIcon = ns.SpellName, ns.SpellIcon

-- Drawing pieces

local function Rect(parent, layer, r, g, b, a, sublevel)
	local t = parent:CreateTexture(nil, layer, nil, sublevel)
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

-- A white block, to tint with SetVertexColor
local function Block(parent, layer, width, height)
	local t = Rect(parent, layer, 1, 1, 1)
	t:SetSize(width, height)
	return t
end

local function Icon(parent, size, texture, coords)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	t:SetTexture(texture)
	t:SetTexCoord(unpack(coords or { 0.08, 0.92, 0.08, 0.92 }))
	return t
end

-- The addon's round font, over the game's in case it can't load
local function Fancy(fs, size, flags)
	ns.UseFont(fs, ns.FONTS.fredoka, size, flags)
end

local function Text(parent, template, color)
	local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
	fs:SetTextColor(unpack(color or TEXT))
	fs:SetJustifyH("LEFT")
	return fs
end

-- A faint light behind a button while the mouse is on it
local function Highlight(button, alpha)
	local hl = button:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, alpha or 0.04)
end

-- An on/off switch for a CheckButton; returns the function that draws it
local function Switch(button, width, height)
	local track = Block(button, "ARTWORK", width, height)
	local knob = Block(button, "OVERLAY", height - 4, height - 4)
	local function Paint()
		local on = button:GetChecked()
		if on then track:SetVertexColor(unpack(ACCENT)) else track:SetVertexColor(0.24, 0.26, 0.23) end
		local shade = on and 1 or 0.7
		knob:SetVertexColor(shade, shade, shade)
		knob:ClearAllPoints()
		knob:SetPoint(on and "RIGHT" or "LEFT", track, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
	end
	return track, Paint
end

local function Click()
	if SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
end

-- Controls: each one is a row of the page and knows how to read its setting back (Refresh)

-- A row with its text on the left, as tall as the text needs
local function Row(page, y, kind, text, textWidth, minHeight)
	local row = CreateFrame(kind, nil, page)
	local label = Text(row)
	label:SetPoint("LEFT", 10, 0)
	label:SetWidth(textWidth)
	label:SetText(text)
	local height = max(minHeight or 30, ceil(label:GetStringHeight() or 0) + 14)
	row:SetSize(PAGE_WIDTH, height)
	row:SetPoint("TOPLEFT", 0, y)
	row.label = label
	return row, y - height
end

local function Section(page, y, text)
	local title = page:CreateFontString(nil, "ARTWORK")
	Fancy(title, 14)
	title:SetTextColor(unpack(ACCENT))
	title:SetPoint("TOPLEFT", 10, y - 12)
	title:SetText(text)
	local line = Rect(page, "ARTWORK", ACCENT[1], ACCENT[2], ACCENT[3], 0.25)
	line:SetHeight(1)
	line:SetPoint("LEFT", title, "RIGHT", 10, 0)
	line:SetPoint("RIGHT", page, "RIGHT", -10, 0)
	return y - 36
end

local function Check(page, y, text, get, set, icon, coords)
	local row
	row, y = Row(page, y, "CheckButton", text, PAGE_WIDTH - (icon and 92 or 66))
	Highlight(row)
	if icon then
		local picture = Icon(row, 18, icon, coords)
		picture:SetPoint("LEFT", 10, 0)
		row.label:SetPoint("LEFT", 36, 0)
	end
	local switch, Paint = Switch(row, 34, 18)
	switch:SetPoint("RIGHT", -10, 0)
	row:SetScript("OnClick", function(self)
		set(self:GetChecked() and true or false)
		Paint()
		Click()
	end)
	row.Refresh = function()
		row:SetChecked(get())
		Paint()
	end
	row.setting = text
	table.insert(page.controls, row)
	return y
end

local function Slider(page, y, text, low, high, step, get, set)
	local row
	row, y = Row(page, y, "Frame", text, PAGE_WIDTH - 236)
	local value = Text(row, "GameFontHighlight", ACCENT)
	value:SetPoint("RIGHT", -10, 0)
	value:SetWidth(40)
	value:SetJustifyH("RIGHT")
	local slider = CreateFrame("Slider", nil, row)
	slider:SetOrientation("HORIZONTAL")
	slider:SetSize(150, 18)
	slider:SetPoint("RIGHT", -58, 0)
	slider:EnableMouse(true)
	local track = Rect(slider, "BACKGROUND", 0.24, 0.26, 0.23)
	track:SetSize(150, 4)
	track:SetPoint("CENTER")
	local thumb = Block(slider, "OVERLAY", 10, 16)
	slider:SetThumbTexture(thumb)
	local fill = Rect(slider, "ARTWORK", unpack(ACCENT))
	fill:SetHeight(4)
	fill:SetPoint("LEFT")
	fill:SetPoint("RIGHT", thumb, "CENTER")
	slider:SetMinMaxValues(low, high)
	slider:SetValueStep(step)
	if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
	slider:SetScript("OnValueChanged", function(self, v)
		v = floor(v / step + 0.5) * step
		value:SetText(v)
		if not self.loading then set(v) end
	end)
	slider.Refresh = function()
		slider.loading = true
		slider:SetValue(get())
		value:SetText(get())
		slider.loading = false
	end
	slider.setting = text
	table.insert(page.controls, slider)
	return y
end

-- One of a few values, with arrows to go through them: { { value, text, font =, icon = }, ... }
local function Choice(page, y, text, choices, get, set)
	local row
	row, y = Row(page, y, "Frame", text, PAGE_WIDTH - 280, 34)
	local box = CreateFrame("Button", nil, row)
	box:SetSize(250, 26)
	box:SetPoint("RIGHT", -10, 0)
	Rect(box, "BACKGROUND", 1, 1, 1, 0.06):SetAllPoints()
	Highlight(box)
	local value = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	value:SetPoint("LEFT", 26, 0)
	value:SetPoint("RIGHT", -26, 0)
	value:SetWordWrap(false)
	box:SetFontString(value)
	local picture = Icon(box, 16)
	local function Pick(step)
		local at = 1
		for i, c in ipairs(choices) do
			if c[1] == get() then at = i end
		end
		set(choices[(at - 1 + step) % #choices + 1][1])
		box.Refresh()
		Click()
	end
	box:SetScript("OnClick", function() Pick(1) end)
	for _, side in ipairs({ { "LEFT", "<", -1 }, { "RIGHT", ">", 1 } }) do
		local arrow = CreateFrame("Button", nil, box)
		arrow:SetSize(26, 26)
		arrow:SetPoint(side[1])
		local glyph = arrow:CreateFontString(nil, "ARTWORK")
		Fancy(glyph, 15)
		glyph:SetPoint("CENTER")
		glyph:SetText(side[2])
		glyph:SetTextColor(unpack(MUTED))
		arrow:SetScript("OnEnter", function() glyph:SetTextColor(unpack(ACCENT)) end)
		arrow:SetScript("OnLeave", function() glyph:SetTextColor(unpack(MUTED)) end)
		arrow:SetScript("OnClick", function() Pick(side[3]) end)
	end
	box.Refresh = function()
		for _, c in ipairs(choices) do
			if c[1] == get() then
				-- A font choice is written in that font
				ns.UseFont(value, c.font, c.font and 14 or 13)
				box:SetText(c[2])
				picture:SetShown(c.icon ~= nil)
				if c.icon then
					picture:SetTexture(c.icon)
					picture:ClearAllPoints()
					picture:SetPoint("RIGHT", value, "CENTER", -floor((value:GetStringWidth() or 0) / 2) - 5, 0)
				end
			end
		end
	end
	box.setting = text
	table.insert(page.controls, box)
	return y
end

local function PickColor(color, changed)
	local old = { r = color.r, g = color.g, b = color.b }
	local function apply()
		color.r, color.g, color.b = ColorPickerFrame:GetColorRGB()
		changed()
	end
	local function cancel()
		color.r, color.g, color.b = old.r, old.g, old.b
		changed()
	end
	if ColorPickerFrame.SetupColorPickerAndShow then
		ColorPickerFrame:SetupColorPickerAndShow({ r = color.r, g = color.g, b = color.b, swatchFunc = apply, cancelFunc = cancel })
	else
		ColorPickerFrame.hasOpacity = false
		ColorPickerFrame.func, ColorPickerFrame.cancelFunc = apply, cancel
		ColorPickerFrame:SetColorRGB(color.r, color.g, color.b)
		ColorPickerFrame:Hide()
		ColorPickerFrame:Show()
	end
end

-- A row with a square of colour on the right: click it to pick another
local function Swatch(page, y, text, color, changed)
	local row
	row, y = Row(page, y, "Button", text, PAGE_WIDTH - 66)
	Highlight(row)
	local edge = Rect(row, "ARTWORK", 0, 0, 0, 1)
	edge:SetSize(36, 20)
	edge:SetPoint("RIGHT", -10, 0)
	local square = Rect(row, "OVERLAY", color.r, color.g, color.b, 1)
	square:SetSize(34, 18)
	square:SetPoint("CENTER", edge)
	row.Refresh = function() square:SetColorTexture(color.r, color.g, color.b, 1) end
	row:SetScript("OnClick", function()
		Click()
		PickColor(color, function()
			changed()
			row.Refresh()
		end)
	end)
	row.setting = text
	table.insert(page.controls, row)
	return y
end

-- A row that does something when you click it, its word on the right
local function Action(page, y, text, word, run)
	local row
	row, y = Row(page, y, "Button", text, PAGE_WIDTH - 130)
	Highlight(row)
	local label = Text(row, "GameFontHighlight", ACCENT)
	label:SetPoint("RIGHT", -10, 0)
	label:SetJustifyH("RIGHT")
	label:SetText(word)
	row:SetScript("OnClick", function()
		Click()
		run()
	end)
	row.Refresh = function() end
	row.setting = text
	table.insert(page.controls, row)
	return y
end

-- The range display as it will look, one sample per state: click one to change its colour
local SAMPLES = { melee = { 0, 5, 3 }, close = { 5, 10, 8 }, ranged = { 20, 25, 22 }, out = { 31, nil, 33 } }
local SAMPLE_ORDER = { "melee", "close", "ranged", "out" }

local function Preview(page, y, changed)
	local range = ns.db.range
	local card = CreateFrame("Frame", nil, page)
	card:SetSize(PAGE_WIDTH - 20, 96)
	card:SetPoint("TOPLEFT", 10, y - 4)
	Rect(card, "BACKGROUND", 0, 0, 0, 0.35):SetAllPoints()
	local hint = Text(card, "GameFontHighlightSmall", MUTED)
	hint:SetPoint("BOTTOM", 0, 6)
	hint:SetText(L.PREVIEW_HINT)
	local cell = (PAGE_WIDTH - 20) / #SAMPLE_ORDER
	for place, state in ipairs(SAMPLE_ORDER) do
		local s = SAMPLES[state]
		local sample = CreateFrame("Button", nil, card)
		Highlight(sample, 0.06)
		sample:SetSize(cell - 8, 70)
		sample:SetPoint("TOPLEFT", (place - 1) * cell + 4, -4)
		local square = sample:CreateTexture(nil, "ARTWORK")
		local number = sample:CreateFontString(nil, "ARTWORK")
		local unit = sample:CreateFontString(nil, "ARTWORK")
		local caption = Text(sample, "GameFontHighlightSmall", MUTED)
		caption:SetPoint("BOTTOM", 0, 4)
		caption:SetText(L.RANGE[state])
		sample.number, sample.unit = number, unit
		sample.Refresh = function()
			local c = range.colors[state]
			local size = min(range.textSize, 22)
			local font = ns.FONTS[range.font]
			-- Like the real one: the word in melee, and yd or m only if you want
			local words, isWord = ns.RangeWords(state, s[1], s[2], s[3])
			ns.UseFont(number, font, isWord and max(floor(size * 0.7), 10) or size, "THICKOUTLINE")
			ns.UseFont(unit, font, max(floor(size * 0.5), 8), "OUTLINE")
			number:SetText(words)
			local unitShown = range.unitLabel and not isWord
			unit:SetText(unitShown and (range.units == "meters" and L.METERS or L.YARDS) or "")
			number:SetTextColor(c.r, c.g, c.b)
			unit:SetTextColor(c.r, c.g, c.b)
			square:SetColorTexture(c.r, c.g, c.b)
			-- Text, a colour square or both, centred together
			local showText, showSquare = range.style ~= "icon", range.style ~= "text"
			number:SetShown(showText)
			unit:SetShown(showText)
			square:SetShown(showSquare)
			local side = floor(size * 0.7)
			local width = (showSquare and side or 0) + (showSquare and showText and 6 or 0)
				+ (showText and (number:GetStringWidth() or 0) + (unitShown and 3 + (unit:GetStringWidth() or 0) or 0) or 0)
			local x = -width / 2
			square:SetSize(side, side)
			square:ClearAllPoints()
			square:SetPoint("LEFT", sample, "CENTER", x, 8)
			if showSquare then x = x + side + 6 end
			number:ClearAllPoints()
			number:SetPoint("LEFT", sample, "CENTER", x, 8)
			unit:ClearAllPoints()
			unit:SetPoint("BOTTOMLEFT", number, "BOTTOMRIGHT", 3, 2)
		end
		sample:SetScript("OnClick", function() PickColor(range.colors[state], changed) end)
		sample.setting = L.RANGE[state]
		table.insert(page.controls, sample)
	end
	return y - 108
end

-- A hint under the controls, in small grey letters; returns the room it takes
local function Hint(page, y, text)
	local hint = Text(page, "GameFontHighlightSmall", MUTED)
	hint:SetPoint("TOPLEFT", 10, y - 6)
	hint:SetWidth(PAGE_WIDTH - 20)
	hint:SetText(text)
	return y - 16 - ceil(hint:GetStringHeight() or 40)
end

-- Pages and the menu

local function UpdateScrollBar()
	local range, height = scroll:GetVerticalScrollRange() or 0, scroll:GetHeight() or 0
	if range < 1 or height < 1 then
		scrollBar:Hide()
		return
	end
	local thumb = max(height * height / (height + range), 30)
	scrollBar.thumb:SetHeight(thumb)
	scrollBar.thumb:ClearAllPoints()
	scrollBar.thumb:SetPoint("TOP", 0, -(scroll:GetVerticalScroll() or 0) / range * (height - thumb))
	scrollBar:Show()
end

local function NewPage(key, title, icon, coords)
	local page = CreateFrame("Frame", nil, scroll)
	page:SetSize(PAGE_WIDTH, 10)
	page:Hide()
	page.controls = {}
	page.key = key
	pages[#pages + 1] = page
	local tab = CreateFrame("Button", nil, window)
	tab:SetSize(SIDE, 38)
	tab:SetPoint("TOPLEFT", 0, -TOP - 12 - (#pages - 1) * 40)
	Highlight(tab)
	tab.selected = Rect(tab, "BACKGROUND", ACCENT[1], ACCENT[2], ACCENT[3], 0.12)
	tab.selected:SetAllPoints()
	tab.bar = Rect(tab, "ARTWORK", unpack(ACCENT))
	tab.bar:SetPoint("TOPLEFT")
	tab.bar:SetPoint("BOTTOMLEFT")
	tab.bar:SetWidth(3)
	tab.icon = Icon(tab, 22, icon, coords)
	tab.icon:SetPoint("LEFT", 18, 0)
	tab.label = tab:CreateFontString(nil, "ARTWORK")
	Fancy(tab.label, 15)
	tab.label:SetPoint("LEFT", tab.icon, "RIGHT", 10, 0)
	tab.label:SetText(title)
	tab:SetScript("OnClick", function()
		ns.ShowOptionsPage(key)
		Click()
	end)
	tab.key = key
	tabs[#tabs + 1] = tab
	return page, -4
end

-- The page is as tall as what's on it, so the window scrolls when it doesn't fit
local function Done(page, y)
	page:SetHeight(-y + 12)
end

function ns.ShowOptionsPage(key)
	for i, page in ipairs(pages) do
		local on = page.key == key
		local tab = tabs[i]
		page:SetShown(on)
		tab.selected:SetShown(on)
		tab.bar:SetShown(on)
		tab.label:SetTextColor(unpack(on and TEXT or MUTED))
		if on then
			scroll:SetScrollChild(page)
			scroll:SetVerticalScroll(0)
			for _, control in ipairs(page.controls) do control.Refresh() end
		end
	end
	window.page = key
	UpdateScrollBar()
end

local function RefreshPage(key)
	for _, page in ipairs(pages) do
		if page.key == key and page:IsShown() then
			for _, control in ipairs(page.controls) do control.Refresh() end
		end
	end
end
ns.RefreshOptionsPage = RefreshPage

local function BuildWindow()
	window = CreateFrame("Frame", "RogueGodOptions", UIParent)
	window:SetSize(WIDTH, HEIGHT)
	window:SetPoint("CENTER")
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	table.insert(UISpecialFrames, "RogueGodOptions") -- Escape closes it

	local edge = Rect(window, "BACKGROUND", 0, 0, 0, 0.9, -8)
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	Rect(window, "BACKGROUND", 0.07, 0.075, 0.068, 0.97, -7):SetAllPoints()
	local side = Rect(window, "BACKGROUND", 0.045, 0.05, 0.043, 0.98, -6)
	side:SetPoint("TOPLEFT")
	side:SetPoint("BOTTOMLEFT")
	side:SetWidth(SIDE)
	local head = Rect(window, "BACKGROUND", 0.045, 0.05, 0.043, 0.98, -6)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	head:SetHeight(TOP)
	local headLine = Rect(window, "ARTWORK", ACCENT[1], ACCENT[2], ACCENT[3], 0.5)
	headLine:SetPoint("TOPLEFT", 0, -TOP)
	headLine:SetPoint("TOPRIGHT", 0, -TOP)
	headLine:SetHeight(1)
	local sideLine = Rect(window, "ARTWORK", 1, 1, 1, 0.06)
	sideLine:SetPoint("TOPLEFT", SIDE, -TOP - 1)
	sideLine:SetPoint("BOTTOMLEFT", SIDE, 0)
	sideLine:SetWidth(1)

	local logo = window:CreateTexture(nil, "ARTWORK")
	logo:SetSize(38, 38)
	logo:SetPoint("TOPLEFT", 16, -11)
	logo:SetTexture("Interface\\AddOns\\RogueGod\\media\\icon")
	local title = window:CreateFontString(nil, "ARTWORK")
	Fancy(title, 22)
	title:SetTextColor(unpack(TEXT))
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -1)
	title:SetText("RogueGod")
	local GetMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
	local version = GetMetadata and GetMetadata(addonName, "Version")
	local subtitle = Text(window, "GameFontHighlightSmall", MUTED)
	subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -2)
	subtitle:SetText(version and L.SUBTITLE .. "  ·  v" .. version or L.SUBTITLE)

	local close = CreateFrame("Button", nil, window)
	close:SetSize(32, 32)
	close:SetPoint("TOPRIGHT", -12, -14)
	Highlight(close, 0.08)
	local cross = close:CreateFontString(nil, "ARTWORK")
	cross:SetFont(GameFontNormal:GetFont(), 22, "")
	cross:SetPoint("CENTER", 0, 1)
	cross:SetText("×")
	cross:SetTextColor(unpack(MUTED))
	close:SetScript("OnEnter", function() cross:SetTextColor(1, 0.4, 0.35) end)
	close:SetScript("OnLeave", function() cross:SetTextColor(unpack(MUTED)) end)
	close:SetScript("OnClick", function() window:Hide() end)

	scroll = CreateFrame("ScrollFrame", nil, window)
	scroll:SetPoint("TOPLEFT", SIDE + 16, -TOP - 8)
	scroll:SetPoint("BOTTOMRIGHT", -24, 10)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local range = self:GetVerticalScrollRange() or 0
		self:SetVerticalScroll(min(max((self:GetVerticalScroll() or 0) - delta * 40, 0), range))
		UpdateScrollBar()
	end)
	scroll:SetScript("OnScrollRangeChanged", UpdateScrollBar)
	scrollBar = CreateFrame("Frame", nil, window)
	scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 10, 0)
	scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 10, 0)
	scrollBar:SetWidth(4)
	Rect(scrollBar, "BACKGROUND", 1, 1, 1, 0.06):SetAllPoints()
	scrollBar.thumb = Rect(scrollBar, "ARTWORK", ACCENT[1], ACCENT[2], ACCENT[3], 0.6)
	scrollBar.thumb:SetWidth(4)
	scrollBar:Hide()
end

local function ItemIcon(item, fallback)
	return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item) or fallback
end

local function Build()
	local db = ns.db
	BuildWindow()

	-- The reminders: poisons, reagents, gathering tracking, and the class trainer
	local poisons = db.poisons
	local function PoisonsChanged() ns.UpdatePoisons() end
	local page, y = NewPage("poisons", L.TAB_POISONS, ItemIcon(6947, "Interface\\Icons\\Ability_Poisons"))
	y = Section(page, y, L.SEC_POISONS)
	y = Check(page, y, L.OPT_POISONS_ON, function() return poisons.enabled end, function(v) poisons.enabled = v PoisonsChanged() end)
	for _, hand in ipairs({ "main", "off" }) do
		local choices = { { "auto", L.POISON_AUTO } }
		for _, kind in ipairs(ns.POISON_KINDS) do
			choices[#choices + 1] = { kind, ns.PoisonName(kind), icon = ItemIcon(ns.POISONS[kind][1][1]) }
		end
		y = Choice(page, y, hand == "main" and L.OPT_POISON_MAIN or L.OPT_POISON_OFF, choices,
			function() return poisons[hand] end, function(v) poisons[hand] = v PoisonsChanged() end)
	end
	y = Slider(page, y, L.OPT_POISON_MINUTES, 1, 10, 1, function() return poisons.warnMinutes end,
		function(v) poisons.warnMinutes = v PoisonsChanged() end)
	y = Slider(page, y, L.OPT_POISON_CHARGES, 0, 40, 1, function() return poisons.warnCharges end,
		function(v) poisons.warnCharges = v PoisonsChanged() end)
	y = Check(page, y, L.OPT_POISON_COMBAT, function() return poisons.combat end, function(v) poisons.combat = v PoisonsChanged() end)
	y = Check(page, y, L.OPT_POISON_CLICK, function() return poisons.click end, function(v) poisons.click = v PoisonsChanged() end)
	y = Hint(page, y, L.POISONS_HINT)
	y = Section(page, y, L.SEC_STOCK)
	y = Check(page, y, L.OPT_STOCK, function() return poisons.stock end, function(v) poisons.stock = v PoisonsChanged() end)
	y = Slider(page, y, L.OPT_STOCK_LOW, 1, 20, 1, function() return poisons.stockLow end,
		function(v) poisons.stockLow = v PoisonsChanged() end)
	y = Section(page, y, L.SEC_REAGENTS)
	y = Check(page, y, format(L.OPT_REAGENTS, SpellName(1225503) or "Reagent Economy"),
		function() return db.reagents.enabled end, function(v) db.reagents.enabled = v ns.RefreshReagents() end, ItemIcon(5140))
	y = Check(page, y, ns.REAGENT_TEXT.OPT_BUY, function() return db.reagents.buy end, function(v) db.reagents.buy = v end)
	y = Check(page, y, ns.REAGENT_MAP_TEXT.OPT_MAP, function() return db.reagents.map end, function(v) db.reagents.map = v ns.RefreshReagentMap() end)
	y = Hint(page, y, L.REAGENTS_HINT)
	y = Section(page, y, L.SEC_REPAIR)
	y = Check(page, y, L.OPT_REPAIR, function() return db.repair.enabled end,
		function(v) db.repair.enabled = v ns.RefreshRepair() end, "Interface\\Icons\\Trade_BlackSmithing")
	y = Slider(page, y, L.OPT_REPAIR_LOW, 5, 90, 5, function() return db.repair.low end,
		function(v) db.repair.low = v ns.RefreshRepair() end)
	y = Slider(page, y, L.OPT_REPAIR_BAGS, 0, 10, 1, function() return db.repair.bags end,
		function(v) db.repair.bags = v ns.RefreshRepair() end)
	y = Check(page, y, ns.REPAIR_TEXT.OPT_AUTO, function() return db.repair.auto end, function(v) db.repair.auto = v end,
		"Interface\\Icons\\INV_Misc_Coin_02")
	y = Check(page, y, ns.GROUP_NEEDS_TEXT.OPT, function() return db.groupNeeds.enabled end,
		function(v) db.groupNeeds.enabled = v ns.UpdateGroupNeeds() end)
	y = Check(page, y, ns.GROUP_NEEDS_TEXT.OPT_ANYWHERE, function() return db.groupNeeds.anywhere end,
		function(v) db.groupNeeds.anywhere = v ns.UpdateGroupNeeds() end)
	y = Check(page, y, L.OPT_GROUP_BUFFS, function() return db.groupBuffs.enabled end,
		function(v) db.groupBuffs.enabled = v ns.RefreshGroupBuffs() end)
	y = Hint(page, y, L.REPAIR_HINT)
	y = Section(page, y, L.SEC_GATHER)
	y = Check(page, y, format(L.OPT_GATHER, SpellName(ns.GATHER[1].spell) or "Find Herbs", SpellName(ns.GATHER[2].spell) or "Find Minerals"),
		function() return db.gather.enabled end, function(v) db.gather.enabled = v ns.UpdateGather() end,
		SpellIcon(ns.GATHER[1].spell))
	y = Section(page, y, L.SEC_RESPEC)
	y = Check(page, y, L.OPT_RESPEC, function() return db.respec.enabled end, function(v) db.respec.enabled = v end,
		"Interface\\Icons\\INV_Misc_Coin_01")
	y = Hint(page, y, L.RESPEC_HINT)
	Done(page, y)

	-- Combat: Slice and Dice, combo points, Death Mark
	local slice = db.slice
	local sliceName = SpellName(ns.SLICE_SPELLS[1]) or "Slice and Dice"
	local function SliceChanged()
		ns.StyleSlice()
		ns.TestSlice()
	end
	page, y = NewPage("combat", L.TAB_COMBAT, SpellIcon(ns.SLICE_SPELLS[1], "Interface\\Icons\\Ability_Rogue_SliceDice"))
	y = Section(page, y, sliceName)
	y = Check(page, y, format(L.OPT_SLICE, sliceName), function() return slice.enabled end,
		function(v) slice.enabled = v SliceChanged() end, SpellIcon(ns.SLICE_SPELLS[1]))
	y = Check(page, y, L.OPT_SLICE_MISSING, function() return slice.missing end, function(v) slice.missing = v ns.UpdateSlice() end)
	y = Check(page, y, L.OPT_SLICE_COMBO, function() return slice.missingCombo end,
		function(v) slice.missingCombo = v ns.UpdateSlice() end)
	y = Slider(page, y, L.OPT_WIDTH, 80, 400, 5, function() return slice.width end, function(v) slice.width = v SliceChanged() end)
	y = Slider(page, y, L.OPT_HEIGHT, 8, 32, 1, function() return slice.height end, function(v) slice.height = v SliceChanged() end)
	y = Check(page, y, L.OPT_BAR_TIME, function() return slice.timer end, function(v) slice.timer = v SliceChanged() end)
	y = Check(page, y, L.OPT_BAR_ICON, function() return slice.icon end, function(v) slice.icon = v SliceChanged() end)
	y = Swatch(page, y, L.OPT_COLOR, slice.color, SliceChanged)
	y = Action(page, y, L.OPT_SLICE_TEST, L.TRY, ns.TestSlice)
	y = Hint(page, y, L.SLICE_HINT)

	local combo = db.combo
	local function ComboChanged()
		ns.StyleCombo()
		ns.TestCombo()
	end
	y = Section(page, y, L.SEC_COMBO)
	y = Check(page, y, L.OPT_COMBO, function() return combo.enabled end, function(v) combo.enabled = v ComboChanged() end)
	y = Slider(page, y, L.OPT_COMBO_SIZE, 8, 48, 1, function() return combo.size end, function(v) combo.size = v ComboChanged() end)
	y = Slider(page, y, L.OPT_COMBO_GAP, 0, 24, 1, function() return combo.gap end, function(v) combo.gap = v ComboChanged() end)
	y = Check(page, y, L.OPT_COMBO_GLOW, function() return combo.glow end, function(v) combo.glow = v ComboChanged() end)
	y = Swatch(page, y, L.OPT_COLOR, combo.color, ComboChanged)
	y = Swatch(page, y, L.OPT_COMBO_FULL, combo.full, ComboChanged)
	y = Action(page, y, L.OPT_COMBO_TEST, L.TRY, ns.TestCombo)

	local mark = db.deathMark
	local markName = SpellName(ns.DEATH_MARK_SPELLS[1]) or "Death Mark"
	local function MarkChanged()
		ns.StyleDeathMark()
		ns.TestDeathMark()
	end
	y = Section(page, y, markName)
	y = Check(page, y, format(L.OPT_DEATH_MARK, markName), function() return mark.enabled end,
		function(v) mark.enabled = v MarkChanged() end, SpellIcon(ns.DEATH_MARK_SPELLS[1]))
	y = Slider(page, y, L.OPT_SIZE, 24, 96, 2, function() return mark.size end, function(v) mark.size = v MarkChanged() end)
	y = Slider(page, y, L.OPT_TIMER_SIZE, 12, 48, 1, function() return mark.timerSize end, function(v) mark.timerSize = v MarkChanged() end)
	y = Swatch(page, y, L.OPT_GLOW_COLOR, mark.color, MarkChanged)
	y = Action(page, y, L.OPT_DEATH_MARK_TEST, L.TRY, ns.TestDeathMark)
	y = Hint(page, y, format(L.DEATH_MARK_HINT, markName))

	-- Your effects on your target, and Kick when it counts
	local timers = db.targetTimers
	local function TimersChanged()
		ns.UpdateTargetTimers()
		ns.TestTargetTimers()
	end
	y = Section(page, y, L.SEC_TIMERS)
	y = Check(page, y, L.OPT_TIMERS, function() return timers.enabled end, function(v) timers.enabled = v TimersChanged() end,
		SpellIcon(ns.TARGET_EFFECTS[1].ids[1]))
	y = Choice(page, y, L.OPT_POSITION, { { "plate", L.POSITION.plate }, { "free", L.POSITION.free } },
		function() return timers.anchor end, function(v) timers.anchor = v TimersChanged() end)
	y = Slider(page, y, L.OPT_SIZE, 14, 48, 1, function() return timers.size end, function(v) timers.size = v TimersChanged() end)
	for _, e in ipairs(ns.TARGET_EFFECTS) do
		y = Check(page, y, ns.TargetEffectName(e.key), function() return timers.spells[e.key] end,
			function(v) timers.spells[e.key] = v TimersChanged() end, SpellIcon(e.ids[1]))
	end
	y = Action(page, y, L.OPT_TIMERS_TEST, L.TRY, ns.TestTargetTimers)
	y = Hint(page, y, L.TIMERS_HINT)
	local interrupt = db.interrupt
	local kickName = SpellName(1766) or "Kick"
	local function InterruptChanged()
		ns.StyleInterrupt()
		ns.TestInterrupt()
	end
	y = Section(page, y, L.SEC_INTERRUPT)
	y = Check(page, y, format(L.OPT_INTERRUPT, kickName), function() return interrupt.enabled end,
		function(v) interrupt.enabled = v InterruptChanged() end, SpellIcon(1766))
	y = Slider(page, y, L.OPT_SIZE, 20, 80, 2, function() return interrupt.size end, function(v) interrupt.size = v InterruptChanged() end)
	y = Action(page, y, L.OPT_INTERRUPT_TEST, L.TRY, ns.TestInterrupt)
	y = Hint(page, y, format(L.INTERRUPT_HINT, kickName))

	-- Your enemy in combat or not
	local tcombat = db.targetCombat
	local function TargetCombatChanged()
		ns.StyleTargetCombat()
		ns.TestTargetCombat()
	end
	y = Section(page, y, L.SEC_TARGET_COMBAT)
	y = Check(page, y, L.OPT_TARGET_COMBAT, function() return tcombat.enabled end,
		function(v) tcombat.enabled = v TargetCombatChanged() end, SpellIcon(1856))
	y = Check(page, y, L.OPT_TARGET_COMBAT_PLAYERS, function() return tcombat.playersOnly end,
		function(v) tcombat.playersOnly = v ns.UpdateTargetCombat() end)
	y = Choice(page, y, L.OPT_POSITION, { { "plate", L.POSITION.plate }, { "free", L.POSITION.free } },
		function() return tcombat.anchor end, function(v) tcombat.anchor = v TargetCombatChanged() end)
	y = Slider(page, y, L.OPT_SIZE, 12, 48, 1, function() return tcombat.size end, function(v) tcombat.size = v TargetCombatChanged() end)
	y = Action(page, y, L.OPT_TARGET_COMBAT_TEST, L.TRY, ns.TestTargetCombat)
	y = Hint(page, y, L.TARGET_COMBAT_HINT)

	-- The protection potions' bar
	local shield = db.barrier
	local function ShieldChanged()
		ns.StyleShield()
	end
	y = Section(page, y, L.SEC_SHIELD)
	y = Check(page, y, L.OPT_SHIELD, function() return shield.enabled end, function(v) shield.enabled = v ShieldChanged() end,
		SpellIcon(17543))
	y = Slider(page, y, L.OPT_WIDTH, 80, 400, 5, function() return shield.width end, function(v) shield.width = v ShieldChanged() end)
	y = Slider(page, y, L.OPT_HEIGHT, 8, 32, 1, function() return shield.height end, function(v) shield.height = v ShieldChanged() end)
	y = Check(page, y, L.OPT_SHIELD_TEXT, function() return shield.text end, function(v) shield.text = v ShieldChanged() end)
	y = Check(page, y, L.OPT_SHIELD_TIME, function() return shield.time end, function(v) shield.time = v ShieldChanged() end)
	y = Check(page, y, L.OPT_BAR_ICON, function() return shield.icon end, function(v) shield.icon = v ShieldChanged() end)
	-- The colours of the ones that can fall on a rogue: Power Word: Shield and the potions
	y = Swatch(page, y, format(L.OPT_SHIELD_COLOR, SpellName(17) or "Power Word: Shield"), shield.colors.powerWord, ShieldChanged)
	for _, s in ipairs(ns.SHIELDS) do
		if s.potion then
			y = Swatch(page, y, format(L.OPT_SHIELD_COLOR, L.SCHOOLS[s.key]), shield.colors[s.key], ShieldChanged)
		end
	end
	y = Hint(page, y, L.SHIELD_HINT)
	Done(page, y)

	-- Procs, and the pulse when a spell is back. Each change shows the sample a moment
	local procs = db.procs
	local function ProcsChanged(key)
		ns.StyleProcs()
		ns.PeekProcs(key)
	end
	page, y = NewPage("procs", L.TAB_PROCS, SpellIcon(14278, "Interface\\Icons\\Spell_Shadow_Curse"))
	local PROC_TEXT = { ghostly = L.OPT_PROC_GHOSTLY, remorseless = L.OPT_PROC_REMORSELESS, venom = L.OPT_PROC_VENOM,
		quick = L.OPT_PROC_QUICK, poised = L.OPT_PROC_POISED }
	for _, key in ipairs(ns.PROC_KEYS) do
		local proc, name = procs[key], ns.ProcName(key)
		y = Section(page, y, name)
		y = Check(page, y, format(PROC_TEXT[key], name),
			function() return proc.enabled end,
			function(v)
				proc.enabled = v
				ns.StyleProcs()
				if v then ns.PeekProcs(key) end
			end, SpellIcon(ns.PROC_SPELLS[key][1]))
		y = Swatch(page, y, L.OPT_PROC_COLOR, proc.color, function() ProcsChanged(key) end)
		y = Action(page, y, L.OPT_PROC_TEST, L.TRY, function() ns.TestProcs(key) end)
	end
	y = Section(page, y, L.SEC_LOOK)
	y = Slider(page, y, L.OPT_PROCS_SIZE, 20, 200, 5, function() return procs.size end,
		function(v) ns.SetProcsSize(v) ns.PeekProcs() end)
	y = Slider(page, y, L.OPT_PROCS_X, -600, 600, 5, function() return (ns.ProcsOffset()) end,
		function(v) ns.MoveProcs(v, select(2, ns.ProcsOffset())) ns.PeekProcs() end)
	y = Slider(page, y, L.OPT_PROCS_Y, -400, 400, 5, function() return select(2, ns.ProcsOffset()) end,
		function(v) ns.MoveProcs((ns.ProcsOffset()), v) ns.PeekProcs() end)
	y = Slider(page, y, L.OPT_PROCS_GAP, 60, 400, 5, function() return procs.gap end,
		function(v) procs.gap = v ProcsChanged("ghostly") end)
	y = Slider(page, y, L.OPT_PROCS_ALPHA, 10, 100, 5, function() return procs.alpha end,
		function(v) procs.alpha = v ProcsChanged() end)
	y = Slider(page, y, L.OPT_PROCS_CALM, 0, 100, 5, function() return procs.calm end,
		function(v) procs.calm = v ProcsChanged() end)
	y = Check(page, y, L.OPT_PROCS_TIMER, function() return procs.timer end,
		function(v) procs.timer = v ProcsChanged() end)
	y = Slider(page, y, L.OPT_PROCS_TIMER_SIZE, 12, 40, 1, function() return procs.timerSize end,
		function(v) procs.timerSize = v ProcsChanged() end)
	y = Hint(page, y, L.PROCS_HINT)

	-- Riposte, after a parry
	local reactive = db.reactive
	local riposteName = SpellName(ns.REACTIVE[1].ids[1]) or "Riposte"
	local function ReactiveChanged()
		ns.StyleReactive()
		ns.TestReactive(true)
	end
	y = Section(page, y, L.SEC_REACTIVE)
	y = Check(page, y, format(L.OPT_REACTIVE, riposteName), function() return reactive.enabled and reactive.riposte end,
		function(v) reactive.enabled, reactive.riposte = v, v ReactiveChanged() end, SpellIcon(ns.REACTIVE[1].ids[1]))
	y = Check(page, y, L.OPT_REACTIVE_STAY, function() return reactive.stay end, function(v) reactive.stay = v ReactiveChanged() end)
	y = Slider(page, y, L.OPT_SIZE, 30, 160, 2, function() return reactive.size end, function(v) reactive.size = v ReactiveChanged() end)
	y = Action(page, y, L.OPT_REACTIVE_TEST, L.TRY, function() ns.TestReactive(true) end)
	y = Hint(page, y, L.REACTIVE_HINT)

	local pulse = db.pulse
	local function PulseChanged()
		ns.StylePulse()
		ns.TestPulse()
	end
	y = Section(page, y, L.SEC_PULSE)
	y = Check(page, y, L.OPT_PULSE, function() return pulse.enabled end, function(v) pulse.enabled = v ns.StylePulse() end)
	for _, w in ipairs(ns.PULSE_WATCH) do
		y = Check(page, y, ns.PulseName(w.key), function() return pulse.spells[w.key] end,
			function(v) pulse.spells[w.key] = v end, SpellIcon(w.ids[1]))
	end
	y = Slider(page, y, L.OPT_SIZE, 30, 160, 5, function() return pulse.size end, function(v) pulse.size = v PulseChanged() end)
	y = Slider(page, y, L.OPT_PULSE_ALPHA, 20, 100, 5, function() return pulse.alpha end, function(v) pulse.alpha = v PulseChanged() end)
	y = Swatch(page, y, L.OPT_PULSE_COLOR, pulse.color, PulseChanged)
	y = Action(page, y, L.OPT_PULSE_TEST, L.TRY, ns.TestPulse)
	y = Hint(page, y, L.PULSE_HINT)
	Done(page, y)

	-- Swing timers
	local swing = db.swing
	local function SwingChanged()
		ns.StyleSwing()
		ns.TestSwing()
	end
	page, y = NewPage("swing", L.TAB_SWING, "Interface\\Icons\\INV_Misc_PocketWatch_01")
	y = Section(page, y, L.SEC_SWING)
	y = Check(page, y, L.OPT_SWING_ON, function() return swing.enabled end,
		function(v) swing.enabled = v ns.SwingBlizzard() ns.UpdateSwing() end)
	y = Check(page, y, L.OPT_SWING_MAIN, function() return swing.main end, function(v) swing.main = v SwingChanged() end,
		"Interface\\Icons\\INV_Weapon_ShortBlade_05")
	y = Check(page, y, L.OPT_SWING_OFF, function() return swing.off end, function(v) swing.off = v SwingChanged() end,
		"Interface\\Icons\\INV_Weapon_ShortBlade_01")
	y = Check(page, y, L.OPT_SWING_RANGED, function() return swing.ranged end, function(v) swing.ranged = v SwingChanged() end,
		"Interface\\Icons\\INV_ThrowingKnife_02")
	y = Check(page, y, L.OPT_SWING_BY_RANGE, function() return swing.byRange end,
		function(v) swing.byRange = v ns.UpdateSwing() end)
	y = Check(page, y, L.OPT_SWING_BLIZZARD, function() return swing.hideBlizzard end,
		function(v) swing.hideBlizzard = v ns.SwingBlizzard() end)
	y = Section(page, y, L.SEC_LOOK)
	y = Slider(page, y, L.OPT_WIDTH, 80, 400, 5, function() return swing.width end, function(v) swing.width = v SwingChanged() end)
	y = Slider(page, y, L.OPT_HEIGHT, 6, 30, 1, function() return swing.height end, function(v) swing.height = v SwingChanged() end)
	y = Check(page, y, L.OPT_BAR_TIME, function() return swing.time end, function(v) swing.time = v SwingChanged() end)
	y = Check(page, y, L.OPT_SWING_ICON, function() return swing.icon end, function(v) swing.icon = v SwingChanged() end)
	y = Swatch(page, y, format(L.OPT_SWING_COLOR, L.OPT_SWING_MAIN), swing.colors.main, SwingChanged)
	y = Swatch(page, y, format(L.OPT_SWING_COLOR, L.OPT_SWING_OFF), swing.colors.off, SwingChanged)
	y = Swatch(page, y, format(L.OPT_SWING_COLOR, L.OPT_SWING_RANGED), swing.colors.ranged, SwingChanged)
	y = Action(page, y, L.OPT_SWING_TEST, L.TRY, ns.TestSwing)
	y = Hint(page, y, L.SWING_HINT)
	Done(page, y)

	-- Range and aggro
	local range = db.range
	local function RangeChanged()
		ns.StyleRange()
		ns.UpdateRange()
		RefreshPage("range") -- the preview follows
	end
	page, y = NewPage("range", L.TAB_RANGE, SpellIcon(2764, "Interface\\Icons\\INV_ThrowingKnife_02"))
	y = Preview(page, y, RangeChanged)
	y = Section(page, y, L.SEC_DISTANCE)
	y = Check(page, y, L.OPT_RANGE_ON, function() return range.enabled end, function(v) range.enabled = v RangeChanged() end)
	-- Where it goes, right under the switch: "your target" in the switch isn't where it shows
	y = Choice(page, y, L.OPT_POSITION, { { "plate", L.POSITION.plate }, { "free", L.POSITION.free } },
		function() return range.anchor end, function(v) range.anchor = v RangeChanged() end)
	y = Choice(page, y, L.OPT_PLATE_SIDE, {
		{ "top", L.PLATE_SIDE.top }, { "bottom", L.PLATE_SIDE.bottom },
		{ "left", L.PLATE_SIDE.left }, { "right", L.PLATE_SIDE.right },
	}, function() return range.plateSide end, function(v) range.plateSide = v RangeChanged() end)
	y = Slider(page, y, L.OPT_PLATE_GAP, -20, 60, 1, function() return range.plateGap end,
		function(v) range.plateGap = v RangeChanged() end)
	y = Check(page, y, L.OPT_ONLY_COMBAT, function() return range.onlyCombat end, function(v) range.onlyCombat = v RangeChanged() end)
	y = Check(page, y, format(L.OPT_MELEE_LABEL, L.RANGE.melee), function() return range.meleeLabel end,
		function(v) range.meleeLabel = v RangeChanged() end)
	y = Check(page, y, L.OPT_UNIT_LABEL, function() return range.unitLabel end, function(v) range.unitLabel = v RangeChanged() end)
	y = Section(page, y, L.SEC_LOOK)
	y = Choice(page, y, L.OPT_DISPLAY, { { "number", L.DISPLAY.number }, { "bracket", L.DISPLAY.bracket } },
		function() return range.display end, function(v) range.display = v RangeChanged() end)
	y = Choice(page, y, L.OPT_UNITS, { { "yards", L.UNITS.yards }, { "meters", L.UNITS.meters } },
		function() return range.units end, function(v) range.units = v RangeChanged() end)
	y = Choice(page, y, L.OPT_FONT, {
		{ "fredoka", L.FONTS.fredoka, font = ns.FONTS.fredoka },
		{ "changa", L.FONTS.changa, font = ns.FONTS.changa },
		{ "game", L.FONTS.game },
	}, function() return range.font end, function(v) range.font = v RangeChanged() end)
	y = Choice(page, y, L.OPT_STYLE, { { "text", L.STYLE.text }, { "icon", L.STYLE.icon }, { "both", L.STYLE.both } },
		function() return range.style end, function(v) range.style = v RangeChanged() end)
	y = Slider(page, y, L.OPT_SIZE, 12, 48, 1, function() return range.textSize end, function(v) range.textSize = v RangeChanged() end)
	y = Section(page, y, L.SEC_THREAT)
	y = Check(page, y, L.OPT_THREAT, function() return range.threat end, function(v) range.threat = v ns.UpdateThreat() end)
	y = Slider(page, y, L.OPT_THREAT_PCT, 50, 100, 5, function() return range.threatPct end, function(v) range.threatPct = v ns.UpdateThreat() end)
	y = Hint(page, y, L.THREAT_HINT)
	Done(page, y)

	-- At the foot of the menu: moving the displays and the minimap button
	local unlock = CreateFrame("Button", nil, window)
	unlock:SetSize(SIDE - 28, 30)
	unlock:SetPoint("BOTTOMLEFT", 14, 46)
	Rect(unlock, "BACKGROUND", ACCENT[1], ACCENT[2], ACCENT[3], 0.14):SetAllPoints()
	Highlight(unlock, 0.08)
	local unlockText = unlock:CreateFontString(nil, "ARTWORK")
	Fancy(unlockText, 13)
	unlockText:SetTextColor(unpack(ACCENT))
	unlock:SetFontString(unlockText)
	unlock:SetScript("OnClick", function()
		ns.AsCommand(ns.SetUnlocked, not ns.unlocked)
		unlock:SetText(ns.unlocked and L.LOCK or L.UNLOCK)
	end)
	window.unlockButton = unlock
	local minimap = CreateFrame("CheckButton", nil, window)
	minimap:SetSize(SIDE - 20, 26)
	minimap:SetPoint("BOTTOMLEFT", 10, 12)
	Highlight(minimap)
	local switch, Paint = Switch(minimap, 28, 16)
	switch:SetPoint("LEFT", 4, 0)
	local minimapLabel = Text(minimap, "GameFontHighlightSmall", MUTED)
	minimapLabel:SetPoint("LEFT", switch, "RIGHT", 8, 0)
	minimapLabel:SetPoint("RIGHT", -4, 0)
	minimapLabel:SetText(L.OPT_MINIMAP_BUTTON)
	minimap:SetScript("OnClick", function(self)
		db.minimapButton.hide = not self:GetChecked()
		ns.UpdateMinimapButton()
		Paint()
		Click()
	end)
	window.minimapCheck = minimap
	window:SetScript("OnShow", function()
		minimap:SetChecked(not db.minimapButton.hide)
		Paint()
		unlock:SetText(ns.unlocked and L.LOCK or L.UNLOCK)
	end)
	window:Hide()
end

function ns.ToggleOptions(key)
	if not window then Build() end
	if window:IsShown() and not key then
		window:Hide()
		return
	end
	window:Show()
	ns.ShowOptionsPage(key or window.page or "poisons")
end

-- For the tests
function ns.OptionsWindow()
	return window, pages
end

ns.commands.options = function() ns.ToggleOptions() end
ns.commands.opciones = ns.commands.options
ns.commands.config = ns.commands.options
