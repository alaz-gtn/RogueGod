"""Loads the addon against a mocked WoW API (LuaJIT = Lua 5.1) and checks its behaviour.

Usage: python -I test_addon.py <RogueGod folder> [enUS|esES]
Needs: pip install lupa
"""
import re
import sys
from pathlib import Path

from lupa.luajit21 import LuaRuntime

ADDON = Path(sys.argv[1])
LOCALE = sys.argv[2] if len(sys.argv) > 2 else "enUS"
lua = LuaRuntime(unpack_returned_tuples=True)

printed = []
lua.globals().py_print = lambda *a: printed.append(" ".join(str(x) for x in a))
lua.globals().LOCALE = LOCALE

PRELUDE = r'''
print = function(...) local t = {} for i = 1, select("#", ...) do t[#t+1] = tostring((select(i, ...))) end py_print(table.concat(t, " ")) end
format = string.format; strlower = string.lower; strupper = string.upper; max = math.max; min = math.min; abs = math.abs; floor = math.floor; ceil = math.ceil
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
unpack = unpack or table.unpack
GetLocale = function() return LOCALE end
-- A value the game hides from addons
SECRET = {}
-- A hidden value that still carries what it hides, for the game's own setters to use
function Hidden(v) return { hidden = v } end
local function Unwrap(v) if type(v) == "table" and v.hidden ~= nil then return v.hidden end return v end
issecretvalue = function(v) return v == SECRET or (type(v) == "table" and v.hidden ~= nil) end

SPELLS = {
  [1752] = "Sinister Strike", [5171] = "Slice and Dice", [6774] = "Slice and Dice",
  [14278] = "Ghostly Strike", [14143] = "Remorseless", [1766] = "Kick", [1856] = "Vanish", [2094] = "Blind",
  [5277] = "Evasion", [2983] = "Sprint", [1329283] = "Shank", [1329549] = "Shank", [14177] = "Cold Blood",
  [13750] = "Adrenaline Rush", [13877] = "Blade Flurry", [2842] = "Poisons", [2764] = "Throw",
  [1316709] = "Death Mark", [1325756] = "Death Mark", [1325757] = "Death Mark", [1325758] = "Death Mark",
  [1225503] = "Reagent Economy",
  [1329326] = "Ghostly Strike", [14144] = "Remorseless Attacks", [1329328] = "Venom", [1310703] = "Venom",
  [1310728] = "Quick Getaway", [1329282] = "Quick Getaway", [1328825] = "Poised", [1328826] = "Poised",
  [14251] = "Riposte", [14185] = "Preparation", [14183] = "Premeditation",
  [1943] = "Rupture", [703] = "Garrote", [8647] = "Expose Armor", [408] = "Kidney Shot", [1833] = "Cheap Shot",
  [1776] = "Gouge", [6770] = "Sap", [16511] = "Hemorrhage", [2383] = "Find Herbs", [2580] = "Find Minerals", [2481] = "Find Treasure",
  [17543] = "Fire Protection", [7233] = "Fire Protection", [17] = "Power Word: Shield", [10901] = "Power Word: Shield",
  -- Putting a poison on: the spell has the poison's name
  [990001] = "Crippling Poison", [990002] = "Deadly Poison",
}
-- Items: names, and which are weapons (class 2)
ITEM_NAMES = { [6947] = "Instant Poison", [6949] = "Instant Poison II", [6950] = "Instant Poison III",
  [2892] = "Deadly Poison", [2893] = "Deadly Poison II", [3775] = "Crippling Poison", [5237] = "Mind-numbing Poison",
  [10918] = "Wound Poison", [5140] = "Flash Powder", [5530] = "Blinding Powder",
  [901] = "Fang", [902] = "Shiv", [903] = "Throwing Knife", [904] = "Lantern" }
ITEM_CLASS = { [901] = 2, [902] = 2, [903] = 2, [904] = 4 }

-- Game state the tests change
G = { class = "ROGUE", level = 30, known = {}, auras = {}, auraTimes = {}, secret = false, combat = false,
      now = 100, timers = {}, target = nil, dist = 3, secretRange = false, uncached = {}, items = {},
      group = false, threat = nil, plate = nil, speed = {}, cursor = { 0, 100 }, dead = false,
      epoch = 1000000, equip = { [16] = 901, [17] = 902 }, enchants = {}, secretEnchant = false,
      combo = 0, secretCombo = false, targetDead = false }
time = function() return G.epoch end
-- A screen pixel is half a UI unit here
PixelUtil = { GetPixelToUIUnitFactor = function() return 0.5 end }
C_CurveUtil = { CreateCurve = function()
  local c = { points = {} }
  function c:SetType() end
  function c:AddPoint(x, y) table.insert(self.points, { x, y }) end
  return c
end }
local function EvalCurve(c, x)
  local p = c.points
  if x <= p[1][1] then return p[1][2] end
  for i = 2, #p do if x <= p[i][1] then local a, b = p[i - 1], p[i] return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end end
  return p[#p][2]
end
-- Combo points, on your target, out of five
GetComboPoints = function() if G.secretCombo then return SECRET end return G.combo end
UnitPower = function() if G.secretCombo then return SECRET end return G.combo end
UnitPowerPercent = function(_, _, _, curve)
  local share = G.combo / 5
  local v = curve and EvalCurve(curve, share) or share
  if G.secretCombo then return Hidden(v) end
  return v
end
GetInventoryItemID = function(_, slot) return G.equip[slot] end
GetInventoryItemTexture = function(_, slot) local id = G.equip[slot] return id and id * 10 end
UnitAttackSpeed = function() return 1.8, 1.4 end
UnitRangedDamage = function() return 2.2 end
Enum = { NumericRuleFormatRounding = { Up = 2 }, WeaponSlot = { MainHand = 0, OffHand = 1, Ranged = 2 },
  ItemEnchantType = { None = 0, Permanent = 1, Temporary = 2, Imbue = 3 }, PowerType = { ComboPoints = 4 },
  StatusBarTimerDirection = { RemainingTime = 0, ElapsedTime = 1 }, LuaCurveType = { Linear = 0 } }
-- The poison on each weapon: by hand ("main", "off"), { seconds left, charges[, enchant type] }
WEAPON_SLOTS = { [0] = "main", [1] = "off" }

UnitClass = function() return "Class", G.class end
UnitLevel = function() return G.level end
UnitRace = function() return "Human", "Human" end
GetTime = function() return G.now end
IsPlayerSpell = function(id) return G.known[id] or false end
local function KnownByName(name) for id in pairs(G.known) do if G.known[id] and SPELLS[id] == name then return true end end end
PASSIVE = {}
C_Spell = {
  GetSpellName = function(id) return SPELLS[id] end,
  IsSpellPassive = function(id) return PASSIVE[id] or false end,
  GetSpellTexture = function(id) return id end,
  GetSpellInfo = function(name) if KnownByName(name) then return { name = name } end end,
  IsSpellInRange = function(spell)
    if G.secretRange then return SECRET end
    if spell == "Sinister Strike" and KnownByName(spell) then return G.meleeAnywhere or G.dist <= 5 end
  end,
}
C_UnitAuras = { GetAuraDataByIndex = function(_, i)
  if G.secret then return SECRET end
  local name = G.auras[i] if not name then return end
  local t = G.auraTimes[name]
  return { name = name, expirationTime = t and t[1] or 0, duration = t and t[2] or 0, spellId = t and t[3] } end }
C_Secrets = { ShouldAurasBeSecret = function() return G.secret end }
-- Spell cooldowns, by spell: what C_Spell.GetSpellCooldown hands over
COOLDOWNS = {}
C_Spell.GetSpellCooldown = function(id) return COOLDOWNS[id] end
C_Spell.GetSpellCooldownDuration = function(id)
  local cd = COOLDOWNS[id]
  return { IsZero = function() if cd and cd.secretZero then return SECRET end return not (cd and cd.isActive and not cd.gcd) end }
end
G.LOC = 0
C_LossOfControl = { GetActiveLossOfControlDataCount = function() return G.LOC end }
LOCKOUT = {}
C_Spell.GetSpellLossOfControlCooldown = function(id) return 0, LOCKOUT[id] or 0 end
C_NamePlate = { GetNamePlateForUnit = function() return G.plate end }
UnitExists = function(u) if u == "target" then return G.target ~= nil end return true end
UnitCanAttack = function() return G.target and G.target.hostile end
UnitIsDead = function() return G.targetDead end
UnitIsDeadOrGhost = function() return G.dead end
UnitOnTaxi = function() return G.taxi end
UnitAffectingCombat = function(u) if u == "target" then return G.targetCombat end return G.combat end
UnitIsPlayer = function(u) return u == "target" and G.target ~= nil and G.target.player or false end
InCombatLockdown = function() return G.combat end
CheckInteractDistance = function(_, i) if G.secretRange then return SECRET end return G.dist <= (i == 3 and 8 or 28) end
GetUnitSpeed = function(u) return G.speed[u] or 0 end
IsInGroup = function() return G.group end
UnitDetailedThreatSituation = function() if G.threat then return G.threat[1], G.threat[2], G.threat[3], G.threat[4] end end
C_Item = {
  GetItemInfo = function(id) if ITEM_YARDS[id] then return "range item" end end,
  IsItemDataCachedByID = function(id) return not G.uncached[id] end,
  IsItemInRange = function(id)
    if G.secretRange then return SECRET end
    if G.uncached[id] or not ITEM_YARDS[id] then return nil end
    return G.dist <= ITEM_YARDS[id]
  end,
  RequestLoadItemDataByID = function() end,
  GetItemCount = function(id) return G.items[id] or 0 end,
  GetItemNameByID = function(id) return ITEM_NAMES[id] end,
  GetItemIconByID = function(id) assert(id ~= nil, "itemInfo is not nilable") return id * 10 end,
  GetItemInfoInstant = function(id) return id, "t", "s", "", 0, ITEM_CLASS[id] or 0, 0 end,
  GetWeaponEnchantInfo = function(slot)
    if G.secretEnchant then return SECRET end
    local e = G.enchants[WEAPON_SLOTS[slot]]
    if not e then return {} end
    local kind = e[3] or 2
    return { [kind] = { hasEnchant = true, enchantType = kind, timeLeft = e[1] * 1000, charges = e[2], enchantID = 7 } }
  end,
}
ITEM_YARDS = {}
function BuildItemYards(ns) for _, step in ipairs(ns.RANGE_ITEMS) do for _, id in ipairs(step[2]) do ITEM_YARDS[id] = step[1] end end end
C_Timer = { After = function(t, f) table.insert(G.timers, f) end, NewTicker = function() return { Cancel = function() end } end }
function RunTimers() local t = G.timers G.timers = {} for _, f in ipairs(t) do f() end end
GetCursorPosition = function() return G.cursor[1], G.cursor[2] end
-- Swing timers: the range the game reports, and its own setting
SWING_CHECKS, SWING_RANGE = {}, {}
C_SwingTimer = { EnableRangeCheck = function(t, on) SWING_CHECKS[t] = on end,
  IsTargetWithinSwingRange = function(t) return SWING_RANGE[t] end }
CVARS = { showSwingTimer = "1" }
-- Gear and bags: durability by slot { now, top }, free slots by bag
G.durability, G.freeSlots = {}, {}
GetInventoryItemDurability = function(slot) local d = G.durability[slot] if d then return d[1], d[2] end end
CanMerchantRepair = function() return G.repairs end
C_Container = { GetContainerNumFreeSlots = function(bag) return G.freeSlots[bag] or 10, 0 end }
-- What the target casts: G.cast = { name, notInterruptible } (or G.channel)
UnitCastingInfo = function() local c = G.cast if c then return c[1], "", 0, 0, 0, false, "guid", c[2], 1 end end
UnitChannelInfo = function() local c = G.channel if c then return c[1], "", 0, 0, 0, false, c[2], 1 end end
-- Whether a spell can be cast: by name, { usable, short of power }
USABLE = {}
C_Spell.IsSpellUsable = function(name) local u = USABLE[name] if u then return u[1], u[2] end return name ~= "Riposte", false end
UnitGetTotalAbsorbs = function() if G.secretAbsorb then return Hidden(G.absorb) end return G.absorb end
-- The minimap's tracking list: { name, spellID, active }
G.tracking = {}
C_Minimap = { GetNumTrackingTypes = function() return #G.tracking end, GetTrackingInfo = function(i) return G.tracking[i] end }
IsInInstance = function() return G.instance, G.instance and "party" or "none" end
C_CVar = { GetCVar = function(n) return CVARS[n] end, SetCVar = function(n, v) CVARS[n] = v end }

-- Frames and textures: the methods the tests look at keep their state, the rest do nothing
local function Texture() local t = { shown = true } setmetatable(t, { __index = function(_, k) return function(self, ...)
  if k == "SetShown" then self.shown = (...) and true or false
  elseif k == "Hide" then self.shown = false elseif k == "Show" then self.shown = true
  elseif k == "IsShown" then return self.shown
  elseif k == "SetTexture" then self.tex = ... elseif k == "SetDesaturated" then self.desat = ...
  elseif k == "SetColorTexture" or k == "SetTextColor" or k == "SetVertexColor" then self.color = { ... }
  elseif k == "SetText" then
    -- As in the game: a text with no font can't be written
    if rawget(self, "isFont") and not rawget(self, "font") then error("FontString:SetText(): Font not set", 2) end
    self.text = ...
  elseif k == "SetFormattedText" then
    if rawget(self, "isFont") and not rawget(self, "font") then error("FontString:SetFormattedText(): Font not set", 2) end
    local args = { ... }
    for i = 2, #args do if issecretvalue(args[i]) then self.hiddenText = true end args[i] = Unwrap(args[i]) end
    self.text = format(unpack(args))
  elseif k == "GetStringWidth" then return #tostring(self.text or "") * 6
  elseif k == "SetFont" then self.font = { ... }
  elseif k == "SetFontObject" then local o = ... self.fontObject = o self.font = o and o.font self.color = nil
  elseif k == "GetTextColor" then if rawget(self, "color") then return unpack(self.color) end
  elseif k == "SetPoint" then self.points = rawget(self, "points") or {} table.insert(self.points, { ... })
  elseif k == "ClearAllPoints" then self.points = {}
  elseif k == "SetAlpha" then self.alpha = ...
  elseif k == "SetSize" then self.width, self.height = ...
  elseif k == "SetWidth" then self.width = ... elseif k == "SetHeight" then self.height = ...
  elseif k == "GetText" then return self.text
  elseif k == "CreateAnimationGroup" then return CreateFrame("Frame") end
end end }) return t end
NAMED = {}
-- Secure frames, and what an addon tried to do to them in a fight
SECURE, BLOCKED = {}, {}
function Protected(frame)
  for _, s in ipairs(SECURE) do
    local p = s
    while p do
      if rawequal(p, frame) then return true end
      p = rawget(p, "parent")
    end
  end
  return false
end

function CreateFrame(kind, name, parent, template)
  local f = { scripts = {}, events = {}, kind = kind, parent = parent, template = template, shown = true, attrs = {}, width = 100,
    name = name, regions = {} }
  setmetatable(f, { __index = function(_, k)
    if k:match("^Create") then return function() return CreateFrame("Frame") end end
    if k:match("^%u") then return function() end end
  end })
  local function Visible(self, v)
    local was = self.shown
    self.shown = v and true or false
    if self.hooks and was ~= self.shown then
      local hook = self.hooks[self.shown and "OnShow" or "OnHide"]
      if hook then hook(self) end
    end
  end
  function f:SetScript(n, fn) self.scripts[n] = fn end
  function f:GetScript(n) return self.scripts[n] end
  function f:RegisterEvent(e) self.events[e] = true end
  function f:RegisterUnitEvent(e) self.events[e] = true end
  function f:UnregisterEvent(e) self.events[e] = nil end
  function f:CreateTexture() local t = Texture() table.insert(self.regions, t) return t end
  -- A text made with a template has that template's font; without one it has none yet
  function f:CreateFontString(_, _, template)
    local t = Texture()
    table.insert(self.regions, t)
    t.isFont = true
    if template then t.font = { template } end
    return t
  end
  function f:SetAlpha(a) self.alpha = Unwrap(a) self.hiddenAlpha = issecretvalue(a) end
  -- The game's own reading of a hidden yes or no, for an addon that can't read it
  function f:SetAlphaFromBoolean(b, yes, no) if Unwrap(b) then self.alpha = yes else self.alpha = no end self.hiddenAlpha = issecretvalue(b) end
  function f:SetStatusBarColor(...) self.barColor = { ... } end
  function f:SetShown(v) Visible(self, v) end
  function f:Hide() Visible(self, false) end function f:Show() Visible(self, true) end
  function f:IsShown() return self.shown end
  function f:IsVisible() return self.shown end
  function f:SetChecked(v) self.checked = v and true or false end
  function f:GetChecked() return self.checked end
  function f:GetFrameLevel() return self.level or 1 end
  function f:SetFrameLevel(l) self.level = l end
  function f:SetFrameStrata(s) self.strata = s end
  function f:GetFrameStrata() return self.strata end
  function f:GetParent() return self.parent end
  function f:SetPoint(...) self.point = { ... } end
  function f:GetPoint() local p = self.point return p[1], p[2], p[3], p[4], p[5] end
  function f:SetAllPoints(to) self.allPoints = to or true end
  function f:SetSize(w, h) self.width, self.height = w, h end
  function f:SetWidth(w) self.width = w end
  function f:SetHeight(h) self.height = h end
  function f:HookScript(n, fn) self.hooks = self.hooks or {} self.hooks[n] = fn end
  function f:GetWidth() return self.width end
  function f:GetHeight() return self.height end
  function f:GetCenter() return 0, 0 end
  function f:GetEffectiveScale() return 1 end
  function f:SetText(t) self.text = t end
  function f:GetText() return self.text end
  function f:SetValue(v) self.value = Unwrap(v) self.hiddenValue = issecretvalue(v) end
  function f:SetMinMaxValues(a, b) self.minmax = { Unwrap(a), Unwrap(b) } end
  function f:SetAttribute(k, v) self.attrs[k] = v end
  function f:GetAttribute(k) return self.attrs[k] end
  function f:GetLeft() return 300 end
  function f:GetBottom() return 500 end
  function f:SetScale(s) self.scale = s end
  function f:EnableMouse(v) self.mouse = v and true or false end
  function f:IsProtected() return self.protected end
  function f:IsForbidden() return false end
  function f:Play() self.playing = true end
  function f:Stop() self.playing = false end
  function f:IsPlaying() return self.playing end
  -- Forever's aura container: one slot, whose button the addon dresses; the game plays what it's given
  if kind == "AuraContainer" then
    function f:SetEnabled(v) self.enabled = v end
    function f:SetUnit(u) self.unit = u end
    function f:UpdateAllAuras() self.updates = (self.updates or 0) + 1 end
    function f:AddAuraSlot(key, filter, options)
      if REFUSED_FILTERS and REFUSED_FILTERS[filter] then error("bad filter") end
      self.slot = { key = key, filter = filter, options = options }
      local button = CreateFrame("Button", nil, self)
      button.shownAnims, button.assignedAnims = {}, {}
      function button:AddAuraShownAnimation(g) table.insert(self.shownAnims, g) end
      function button:AddAuraAssignedAnimation(g) table.insert(self.assignedAnims, g) end
      function button:SetDurationText(text, opts) self.durationText = { text = text, options = opts } end
      function button:SetDurationBar(bar, opts) self.durationBar = { bar = bar, options = opts } end
      function button:SetApplicationCount(text) self.applications = text end
      function button:SetIcon(tex) self.iconTexture = tex end
      self.button = button
      options.initializeFrame(button)
    end
  end
  FRAMES = FRAMES or {} table.insert(FRAMES, f)
  if name then NAMED[name] = f end
  -- As in the game: in a fight a secure button, and any frame holding one, can't be shown, hidden,
  -- moved or changed by an addon (the game blocks it). Recorded in BLOCKED, the tests fail on it
  if type(template) == "string" and template:find("Secure") then SECURE[#SECURE + 1] = f end
  for _, method in ipairs({ "Show", "Hide", "SetShown", "SetAttribute", "SetPoint", "ClearAllPoints", "SetParent", "SetSize" }) do
    local orig = rawget(f, method)
    if orig then
      f[method] = function(self, ...)
        if InCombatLockdown() and not ENTERING_COMBAT and Protected(self) then
          local info = debug.getinfo(2, "Sl")
          if info and info.source:sub(1, 1) == "@" then
            BLOCKED[#BLOCKED + 1] = info.source:sub(2) .. ":" .. tostring(info.currentline) .. " " .. method .. " on " .. tostring(name or "a secure frame")
          end
        end
        return orig(self, ...)
      end
    end
  end
  return f
end
-- Font objects: one per name, the last font set on it counts
FONT_OBJECTS = {}
function CreateFont(name)
  local f = { name = name }
  function f:SetFont(...) self.font = { ... } end
  function f:GetFont() return unpack(self.font) end
  FONT_OBJECTS[name] = f
  return f
end
UIParent = CreateFrame("Frame")
Minimap = CreateFrame("Frame")
Minimap.width = 140
GameFontNormal = { GetFont = function() return "font" end }
UISpecialFrames = {}
CustomAuraContainerAuraProcessingPolicy = { None = 0 }
C_StringUtil = { CreateNumericRuleFormatter = function()
  return { SetBreakpoints = function(self, rules) self.rules = rules end }
end }
ColorPickerFrame = { SetupColorPickerAndShow = function(self, info) COLOR_INFO = info end, GetColorRGB = function() return 0, 0, 1 end }
SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1 }
PlaySound = function() end
TOOLTIP = {}
GameTooltip = { SetOwner = function() TOOLTIP = {} end, AddLine = function(_, s) table.insert(TOOLTIP, s) end, Show = function() end }
GameTooltip_Hide = function() end
SlashCmdList = {}
-- Talent reset: the trainer's options, the game's price dialog, the gold and the server's clock
GOSSIP_OPTIONS = {}
C_GossipInfo = { GetOptions = function() return GOSSIP_OPTIONS end, SelectOption = function() end }
GossipFrame = CreateFrame("Frame")
POPUPS = {}
StaticPopup_FindVisible = function(which) return POPUPS[which] end
GetMoney = function() return G.money or 0 end
GetServerTime = function() return G.server or 0 end
date = os.date
ConfirmTalentWipe = function() end
hooksecurefunc = function(a, b, c)
  local t, key, fn = _G, a, b
  if type(a) == "table" then t, key, fn = a, b, c end
  local orig = t[key]
  t[key] = function(...) local r = { orig(...) } fn(...) return unpack(r) end
end

function Same(a, b) return rawequal(a, b) end
function Fire(event, ...) for _, f in ipairs(FRAMES) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end end end

-- What of the addon is on screen: frames shown all the way up with a texture, a colour or some
-- text showing in them, less the ones given (and what hangs from them)
function SeenFrames(exclude)
  local seen = {}
  for _, f in ipairs(FRAMES) do
    local visible, out, p = f.shown, exclude[f], f.parent
    local label = f.name
    while visible and p do
      if exclude[p] then out = true end
      label = label or p.name
      visible = p.shown ~= false
      p = p.parent
    end
    if visible and not out and f.regions then
      for _, r in ipairs(f.regions) do
        if r.shown and (r.tex or r.color or (r.text and r.text ~= "")) then
          seen[#seen + 1] = (label or "?") .. "/" .. tostring(f.kind)
          break
        end
      end
    end
  end
  return seen
end

-- Every frame's OnUpdate once, as a moment of play would
function TickAll(seconds)
  for _, f in ipairs(FRAMES) do
    if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, seconds or 0.2) end
  end
end
'''
lua.execute(PRELUDE)

GUARDS = '''
-- PLAYER_REGEN_DISABLED is the last moment the game lets an addon change its secure buttons
ENTERING_COMBAT = false
local fire = Fire
Fire = function(event, ...)
  ENTERING_COMBAT = event == "PLAYER_REGEN_DISABLED"
  fire(event, ...)
  ENTERING_COMBAT = false
end
-- Globals an addon file leaves behind: only its own name's, SLASH_ and BINDING_ are fine
LEAKS = {}
setmetatable(_G, { __newindex = function(t, k, v)
  local info = debug.getinfo(2, "Sl")
  if info and info.source:sub(1, 1) == "@" and type(k) == "string" and not k:find("^RogueGod")
    and not k:find("^SLASH_") and not k:find("^BINDING_") then
    LEAKS[#LEAKS + 1] = info.source:sub(2) .. ":" .. tostring(info.currentline) .. " " .. k
  end
  rawset(t, k, v)
end })
'''
lua.execute(GUARDS)

load = lua.eval('function(src, name) return assert(loadstring(src, "@" .. name)) end')
ns = lua.table()
toc = Path(ADDON, "RogueGod.toc").read_text(encoding="utf-8")
for fname in re.findall(r"^(\w+\.lua)$", toc, re.M):
    load(Path(ADDON, fname).read_text(encoding="utf-8"), fname)("RogueGod", ns)

G = lua.globals()
S = G.G  # the game state
G.BuildItemYards(ns)
L = ns.L
es = LOCALE in ("esES", "esMX")
fails = []


def check(cond, msg):
    print(("OK   " if cond else "FAIL ") + msg)
    if not cond:
        fails.append(msg)


def slash(arg):
    printed.clear()
    G.SlashCmdList.ROGUEGOD(arg)
    return list(printed)


def know(*ids, on=True):
    for i in ids:
        S.known[i] = on
    G.Fire("SPELLS_CHANGED")


def auras(**times):
    """auras(name=(seconds left, duration[, spell id])) puts those buffs on you"""
    S.auras = lua.table(*[n.replace("_", " ") for n in times])
    S.auraTimes = lua.table()
    for n, (left, *rest) in times.items():
        S.auraTimes[n.replace("_", " ")] = lua.table(S.now + left if left else 0, *rest)
    G.Fire("UNIT_AURA", "player")


G.ns_refresh = lambda: ns.RefreshReagents()


def target(hostile=True, dist=3):
    S.target = lua.table(hostile=hostile)
    S.dist = dist
    G.Fire("PLAYER_TARGET_CHANGED")


def fight(on):
    S.combat = on
    G.Fire("PLAYER_REGEN_DISABLED" if on else "PLAYER_REGEN_ENABLED")


def boxes():
    return [f for f in G.FRAMES.values() if f.kind == "AuraContainer"]


def watched(b):
    return sorted(b.slot.options.candidateFilters.includeSpellIDs.keys())


# ---------------------------------------------------------------- Login: a level 30 rogue with poisons
S.known = lua.table()
for i in (1752, 5171, 1766, 2842):
    S.known[i] = True
S["items"] = lua.table()
S["items"][6949] = 10  # Instant Poison II
S["items"][2892] = 3  # Deadly Poison
G.Fire("ADDON_LOADED", "RogueGod")
G.Fire("PLAYER_LOGIN")
db = G.RogueGodDB
check(db.poisons.enabled and db.slice.enabled and db.combo.enabled and db.range.enabled and db.version == 2
      and db.interrupt.size == 30, "settings filled in from the defaults")
# Settings from 1.0.0 and 1.0.1: Kick's warning at their 36 takes the new 30, another size stays
for size, version, want in ((36, None, 30), (40, None, 40), (36, 2, 36)):
    old = lua.table(interrupt=lua.table(size=size), version=version)
    ns.MigrateSettings(old, False)
    check(old.interrupt.size == want and old.version == 2, f"settings saved at {size} (version {version}): {old.interrupt.size}")
fresh = lua.table(interrupt=lua.table(size=36))
ns.MigrateSettings(fresh, True)
check(fresh.interrupt.size == 36, "a fresh install is left alone")
out = slash("")
check(G.NAMED["RogueGodOptions"] is not None and G.NAMED["RogueGodOptions"].shown, "/roguegod opens the options")
slash("")
check(G.SlashCmdList.ROGUEGOD is not None and G.SLASH_ROGUEGOD2 == "/picaro", "/picaro too")

# ---------------------------------------------------------------- Poisons
pst = ns.PoisonsState()
pf = pst.frames
group, members = ns.RemindersState()
clicks = {m.key: m.click for m in members.values() if m.click}


def reminders():
    return [m.key for m in members.values() if m.frame.shown]


def pinfo(key):
    f = pf[key]
    return (f.icon.tex, bool(f.icon.desat), f.tag.text, f.count.text, f.text.text)


check(reminders() == ["main", "off", "stock"], f"no poison on either weapon, and few Deadly in the bags: {reminders()}")
check(pinfo("main") == (69490, False, L.HAND_MAIN_SHORT, "", ""), f"main hand: Instant Poison II, its tag: {pinfo('main')}")
check(pinfo("off") == (28920, False, L.HAND_OFF_SHORT, "", ""), f"off hand: Deadly Poison: {pinfo('off')}")
check(pinfo("stock")[0] == 28920 and pinfo("stock")[3] == "3", f"3 Deadly Poison left, under 5: {pinfo('stock')}")
mc, oc = clicks["main"], clicks["off"]
check(mc.shown and mc.attrs["type1"] == "item" and mc.attrs["item1"] == "item:6949" and mc.attrs["target-slot1"] == 16,
      "a click puts Instant Poison II on the main hand (slot 16)")
check(oc.shown and oc.attrs["item1"] == "item:2892" and oc.attrs["target-slot1"] == 17, "and Deadly Poison on the off hand")
check(oc.hint == L.CLICK_POISON % ("Deadly Poison", 3), f"the tooltip says what and how many: {oc.hint}")
xs = [m.x for m in members.values() if m.frame.shown]
check(xs == [-50, 0, 50], f"side by side, centred: {xs}")

# A poison on: fresh, gone; running out: back with the time left
S.enchants = lua.table(main=lua.table(1500, 60))
G.Fire("UNIT_INVENTORY_CHANGED", "player")
check(reminders() == ["off", "stock"], "the main hand poisoned: its reminder goes (the game's list read with pairs)")
S.enchants.main = lua.table(1500, 60, 1)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
check("main" in reminders(), "a permanent enchant isn't a poison")
S.enchants.main = lua.table(1500, 60, 3)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
check("main" not in reminders(), "an imbue that runs out counts")
S.enchants.main = lua.table(1500, 60)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
S.enchants.main = lua.table(150, 60)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
check(reminders() == ["main", "off", "stock"] and pinfo("main")[4] == "2:30" and pinfo("main")[3] == "",
      f"two and a half minutes left: back, with the time: {pinfo('main')}")
S.enchants.main = lua.table(1500, 8)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
check(pinfo("main")[3] == "8" and pinfo("main")[4] == "", f"8 charges left: back, with the charges: {pinfo('main')}")
db.poisons.warnCharges = 0
ns.UpdatePoisons()
check("main" not in reminders(), "charges warning off: gone")
db.poisons.warnCharges = 10
# The game hides them: what it said last stands
S.secretEnchant = True
S.enchants.main = None
ns.UpdatePoisons()
check("main" in reminders() and pinfo("main")[3] == "8", "hidden: the last it said stands")
out = slash("venenos" if es else "poisons")
check(len(out) == 3 and L.POISON_HIDDEN in out[0] and "secret" in out[2], f"/roguegod poisons says it can't see them now: {out}")
S.secretEnchant = False
ns.UpdatePoisons()
check("main" in reminders() and pinfo("main")[3] == "", "readable again: no poison")
out = slash("poisons")
check("Instant Poison 10" in out[1] and "Deadly Poison 3" in out[1], f"and what's in the bags, by kind: {out}")
check(len(out) == 3 and "[2] on type 2" not in out[2] and "C_Item.GetWeaponEnchantInfo" in out[2] and "empty" in out[2],
      f"and the game's own answer, as it comes: {out[2] if len(out) > 2 else out}")

# In a fight: the hands stay, shopping waits, the clicks go
fight(True)
check(reminders() == ["main", "off"] and not mc.shown and not oc.shown, f"in a fight: the hands, no clicks: {reminders()}")
db.poisons.combat = False
ns.UpdatePoisons()
check(reminders() == [], "without the combat option: nothing in a fight")
db.poisons.combat = True
fight(False)
check(reminders() == ["main", "off", "stock"] and mc.shown, "the fight over: all back, clickable")

# Which poison a hand gets: what you choose, what you put on last
db.poisons.off = "crippling"
S["items"][3775] = 6
ns.UpdatePoisons()
check(oc.attrs["item1"] == "item:3775" and pinfo("off")[0] == 37750, "Crippling chosen for the off hand")
db.poisons.off = "auto"
S.enchants.off = None
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 990001)
S.now = S.now + 3
S.enchants.off = lua.table(1800, 90)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
check(db.poisons.last.off == "crippling", "Crippling Poison put on the off hand by hand: learnt")
S.enchants.off = None
ns.UpdatePoisons()
check(oc.attrs["item1"] == "item:3775", "so it's what the off hand gets now")
db.poisons.last.off = None
oc.attrs = lua.table(type1="item", item1="item:2892")
oc.hooks.PostClick(oc)
check(db.poisons.last.off == "deadly", "a click on the reminder: learnt too")
db.poisons.last.off = None
S["items"][3775] = None
ns.UpdatePoisons()

# None of it in the bags: grey, nothing to click, and it says so
S["items"][2892] = None
S["items"][6949] = None
ns.UpdatePoisons()
check(pinfo("main")[1] and not mc.shown and pinfo("stock")[3] == "0", f"no poisons: grey, no click, 0 in the bags: {pinfo('main')}")
mc.member.tooltip(G.GameTooltip)
check(any((L.POISON_NONE_BAGS % "Instant Poison") == line for line in G.TOOLTIP.values()), f"and its tooltip says why: {list(G.TOOLTIP.values())}")
S["items"][6949] = 10
S["items"][2892] = 10
ns.UpdatePoisons()
check(reminders() == ["main", "off"], "plenty again: no stock reminder")

# Not a weapon in the off hand: no reminder for it
S.equip[17] = 904
G.Fire("PLAYER_EQUIPMENT_CHANGED", 17)
check(reminders() == ["main"], "a lantern in the off hand: nothing for it")
S.equip[17] = 902
G.Fire("PLAYER_EQUIPMENT_CHANGED", 17)

# Reagents (Reagents.lua, the family's): Flash Powder for Vanish, Blinding Powder for Blind
rf = ns.ReagentState().frames
G.REAGENT_TEXT_LOW = ns.REAGENT_TEXT.LOW % ("Flash Powder", 1)


def rinfo(i):
    f = rf[i]
    return (f.icon.tex, bool(f.icon.desat), f.count.text, f.shown)


S["items"][5140] = 1
know(1856)
check(rinfo(1) == (51400, False, "1", True) and "reagent1" in reminders(), f"Vanish known, 1 Flash Powder (under 5): a reminder: {rinfo(1)}")
rf[1].scripts.OnEnter(rf[1])
check(G.TOOLTIP[1] == G.REAGENT_TEXT_LOW and "Vanish" in G.TOOLTIP[2], f"its tooltip: how many and what for: {list(G.TOOLTIP.values())}")
know(1225503)
check(not rf[1].shown, "with Reagent Economy it isn't needed (vendors sell it)")
know(2094)
check(rinfo(1)[:4] == (55300, True, "0", True), f"but Blinding Powder you make: none, a grey reminder: {rinfo(1)}")
know(1225503, on=False)
check(rf[1].entry.item == 5140 and rf[2].entry.item == 5530, "without it, both")
fight(True)
check(not rf[1].shown and not rf[2].shown, "not in a fight")
fight(False)
db.reagents.enabled = False
G.ns_refresh()
check(not rf[1].shown, "the option off: none")
db.reagents.enabled = True
S["items"][5140] = 20
S["items"][5530] = 20
G.Fire("BAG_UPDATE_DELAYED")
check(not rf[1].shown and not rf[2].shown, "stocked up: gone")

# Too low, or not using poisons
S.level = 18
ns.UpdatePoisons()
check(reminders() == [], "level 18: no poisons yet")
S.level = 30
S.known[2842] = False
S["items"][6949] = None
S["items"][2892] = None
ns.UpdatePoisons()
check(reminders() == [], "without the Poisons skill or any poison: nothing")
S.known[2842] = True
S["items"][6949] = 10
S["items"][2892] = 10
S.dead = True
ns.UpdatePoisons()
check(reminders() == [], "dead: nothing")
S.dead = False
S.enchants = lua.table(main=lua.table(1500, 60), off=lua.table(1500, 60))
ns.UpdatePoisons()
check(reminders() == [], "both poisoned: nothing")

# ---------------------------------------------------------------- Combo points
cst = ns.ComboState()
cholder, pips, cglow = cst.holder, cst.pips, cst.glow


def fills():
    return [p.fillFrame.alpha for p in pips.values()]


ns.UpdateCombo()
check(not cholder.shown, "no target: no combo points")
target(dist=3)
S.combo = 0
G.Fire("UNIT_POWER_FREQUENT", "player")
check(not cholder.shown, "an enemy out of combat with no points: nothing")
S.combo = 2
G.Fire("UNIT_POWER_FREQUENT", "player")
check(cholder.shown and fills() == [1, 1, 0, 0, 0] and cglow.alpha == 0, f"two points: two lit: {fills()}")
fight(True)
S.combo = 0
G.Fire("UNIT_POWER_FREQUENT", "player")
check(cholder.shown and fills() == [0, 0, 0, 0, 0], "in a fight: shown, empty")
S.combo = 5
G.Fire("UNIT_POWER_FREQUENT", "player")
check(fills() == [1] * 5 and all(p.fullFrame.alpha == 1 for p in pips.values()) and cglow.alpha == 1,
      "five: all lit, in the finishing colour, glowing")
def rgb(t):
    return tuple(round(c, 3) for c in list(t.color.values())[:3])


check(rgb(pips[1].full) == (1, 0.45, 0.15) and rgb(pips[1].fill) == (1, 0.957, 0.408),
      f"the rogue's yellow, orange at five: {rgb(pips[1].fill)}")
S.secretCombo = True
S.combo = 3
G.Fire("UNIT_POWER_FREQUENT", "player")
check(fills() == [1, 1, 1, 0, 0] and all(p.fillFrame.hiddenAlpha for p in pips.values()) and cglow.alpha == 0,
      f"hidden by the game: drawn through the curves all the same: {fills()}")
S.secretCombo = False
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")
check(not cholder.shown, "the target gone: hidden")
fight(False)
db.combo.size, db.combo.gap = 24, 4
ns.StyleCombo()
check(cholder.width == 5 * 24 + 4 * 4 and pips[2].point[4] == 28, f"size and space: {cholder.width}")
out = slash("combo")
check(cholder.shown and fills() == [1, 0, 0, 0, 0], "/roguegod combo: building up")
S.now = S.now + 3
cholder.scripts.OnUpdate(cholder, 0.1)
check(fills() == [1, 1, 1, 1, 1], "to five")
S.now = S.now + 3
G.RunTimers()
check(not cholder.shown, "and gone")

# ---------------------------------------------------------------- Slice and Dice
sst = ns.SliceState()
sbox, smissing = sst.container, sst.missing
check(sbox is not None and sbox.slot.filter == "HELPFUL" and sbox.unit == "player" and sbox.enabled,
      "a container watches your buffs for Slice and Dice")
check(watched(sbox) == [5171, 6774], f"both ranks: {watched(sbox)}")
sd = sst.dressed
check(sd.ready and G.Same(sbox.button.durationBar.bar, sd.bar) and sbox.button.durationBar.options.direction == 0,
      "the game fills the bar with the time left")
rules = sbox.button.durationText.options.textFormatter.rules
check(G.Same(sbox.button.durationText.text, sd.time) and rules[2].format == "%d", "and writes the seconds")
check(sst.holder.level > smissing.level, "the bar lies over the warning")
check(not smissing.shown, "out of a fight: no warning")
target(dist=3)
fight(True)
S.combo = 0
G.Fire("UNIT_POWER_FREQUENT", "player")
check(smissing.shown and smissing.alpha == 0 and sst.blink.playing, "in a fight with no points: there, but clear")
S.combo = 2
G.Fire("UNIT_POWER_FREQUENT", "player")
check(smissing.alpha == 1, "with points to spend on it: it shows")
S.secretCombo = True
G.Fire("UNIT_POWER_FREQUENT", "player")
check(smissing.alpha == 1 and smissing.hiddenAlpha, "the points hidden: the game decides through the curve")
S.secretCombo = False
db.slice.missingCombo = False
S.combo = 0
G.Fire("UNIT_POWER_FREQUENT", "player")
check(smissing.alpha == 1, "option off: with or without points")
db.slice.missingCombo = True
S.targetDead = True
G.Fire("UNIT_HEALTH", "target")
check(not smissing.shown, "the target dead: no warning")
S.targetDead = False
S.known[5171] = False
G.Fire("UNIT_POWER_FREQUENT", "player")
check(not smissing.shown, "Slice and Dice not learnt yet: no warning")
S.known[5171] = True
check(smissing.pieces.words.text == L.SLICE_MISSING % "Slice and Dice", f"what it says: {smissing.pieces.words.text}")
fight(False)
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")
auras(Slice_and_Dice=(10, 21, 999101))
check(999101 in watched(ns.SliceState().container) and db.slice.learned[999101] and not sbox.enabled,
      "Slice and Dice under another number: a new container watches it too")
auras()
out = slash("picadillo" if es else "slice")
sst = ns.SliceState()
check(sst.sample.shown and not sst.holder.shown and "999101" in out[0], f"/roguegod slice: a sample counting down: {out}")
check(sst.sample.pieces.time.text == "21", f"from 21: {sst.sample.pieces.time.text}")
S.now = S.now + 7
G.RunTimers()
check(not sst.sample.shown and sst.holder.shown, "and gone, the game's bar back")
db.slice.width, db.slice.height = 240, 20
ns.StyleSlice()
check(sst.place.width == 263 and sst.holder.width == 263 and sst.dressed.back.width == 240, f"wider: {sst.place.width}")
fight(True)
db.slice.width = 120
ns.StyleSlice()
check(sst.holder.width == 263, "in a fight the game's bar waits")
fight(False)
check(sst.holder.width == 143, "and fits once it's over")
db.slice.width, db.slice.height = 180, 16
ns.StyleSlice()

# ---------------------------------------------------------------- Procs
PROC_KEYS = ["ghostly", "remorseless", "venom", "quick", "poised"]
check(all(ns.ProcsState(k).container is None for k in PROC_KEYS[:4]), "no talents: no proc watched")
out = slash("procs")
check(not ns.ProcsState("ghostly").spot.shown and (L.PROCS_NO_TALENT % ("Ghostly Strike", "Ghostly Strike")) in out[0],
      f"/roguegod procs: nothing to show, and why: {out[0]}")
S.now = S.now + 6
G.RunTimers()
# A build: Ghostly Strike, Remorseless Attacks, Venom, Quick Getaway and Poised's passive
know(14278, 14144, 1329328, 1310728, 1328825)
st = {k: ns.ProcsState(k) for k in PROC_KEYS}
want = {"ghostly": [1329326], "remorseless": [14143], "venom": [1310703], "quick": [1329282], "poised": [1328826]}
check(all(watched(st[k].container) == want[k] for k in PROC_KEYS), f"each its buff, not its talent: { {k: watched(st[k].container) for k in PROC_KEYS} }")
check(all(st[k].container.slot.filter == "HELPFUL" and st[k].container.unit == "player" for k in PROC_KEYS), "on your buffs")
check(all(len(st[k].container.button.shownAnims) > 0 and len(st[k].container.button.assignedAnims) > 0 and st[k].dressed.ready
          for k in PROC_KEYS), "the game gets each one's animations")
MEDIA = "Interface\\AddOns\\RogueGod\\media\\"
files = {k: {e[1].tex for e in st[k].dressed.tinted.values()} for k in PROC_KEYS}
check(MEDIA + "wind_glow" in files["ghostly"] and MEDIA + "drops_glow" in files["venom"] and MEDIA + "ring_glow" in files["remorseless"]
      and "Interface\\Cooldown\\star4" in files["poised"], f"each its own drawing: {sorted(files['venom'])}")
check(st["venom"].dressed.timer.shown and not st["quick"].dressed.timer.shown and not st["poised"].dressed.timer.shown,
      "the seconds for Venom; Quick Getaway's three and Poised need none")
gaps = {round(e[1].points[1][4]) for e in st["venom"].dressed.placed.values()}
check(gaps == {-84, 84}, f"Venom's drops closer in than the mist: {gaps}")
check(tuple(round(c, 2) for c in list(st["venom"].dressed.tinted[1][1].color.values())[:3]) == (0.35, 0.95, 0.3), "poison green")
out = slash("procs")
check(st["ghostly"].spot.shown and len(out) == 5 and "1329326" in out[0] and "1310703" in out[2],
      f"/roguegod procs: the samples, and what each watches: {out}")
check(all(st[k].sampleFrame.shown for k in PROC_KEYS), "every proc of the build")
S.now = S.now + 6
G.RunTimers()
check(not st["ghostly"].spot.shown, "gone a moment later")
# Poised lasts until used: a buff with no end isn't taken for a passive
auras(Poised=(0, 0, 1328826))
check(not db.procs.ignored[1328826] and watched(ns.ProcsState("poised").container) == [1328826], "Poised's endless buff stays watched")
auras()
# Talents reset: what the build lost goes
know(1329328, on=False)
vst = ns.ProcsState("venom")
check(vst.container is None and not st["venom"].container.enabled, "Venom unlearnt: its watch is switched off")
ns.SetUnlocked(True)
check(not vst.sampleFrame.shown and st["ghostly"].sampleFrame.shown, "and no sample of it to drag")
ns.SetUnlocked(False)
know(1329328)
check(ns.ProcsState("venom").container is not None, "learnt again: watched again")
gst = ns.ProcsState("ghostly")

# ---------------------------------------------------------------- Death Mark
dst = ns.DeathMarkState()
check(dst.container is None, "Death Mark not known: nothing built")
out = slash("deathmark")
check((L.DEATH_MARK_UNKNOWN % "Death Mark") in out[0], f"and it says so: {out}")
S.now = S.now + 7
G.RunTimers()
know(1316709)
dst = ns.DeathMarkState()
dbox = dst.container
check(dbox is not None and dbox.slot.filter == "HARMFUL|PLAYER" and dbox.unit == "target",
      "learnt: your own mark on your target, watched")
check(watched(dbox) == [1316709, 1325756, 1325757, 1325758], "every rank")
check(len(dbox.button.shownAnims) == 1 and dst.dressed.ready and G.Same(dbox.button.durationText.text, dst.dressed.timer),
      "it breathes while it's on, and the game writes the seconds")
G.REFUSED_FILTERS = lua.table(**{"HARMFUL|PLAYER": True})
S.known[1316709] = False
know(1316709)
G.REFUSED_FILTERS = None
out = slash("marca" if es else "deathmark")
check(dst.sample.shown and dst.sample.art.timer.text == "6", f"/roguegod deathmark: a sample from 6: {dst.sample.art.timer.text}")
S.now = S.now + 7
G.RunTimers()
check(not dst.sample.shown, "and gone")

# ---------------------------------------------------------------- Swing timers
sw = ns.SwingState()
sholder, sbars = sw.holder, sw.bars
db.swing.byRange = False
check(G.CVARS.showSwingTimer == "0" and db.swing.restoreBlizzard, "Blizzard's swing timers off at login")
check(G.SWING_CHECKS[0] and G.SWING_CHECKS[1] and G.SWING_CHECKS[2], "the game asked to report range for each weapon")
ns.UpdateSwing()
check(not sholder.shown, "no swing yet: no bars")
G.Fire("PLAYER_SWING", 1.8, 0)
G.Fire("PLAYER_SWING", 1.4, 1)
mb, ob, rb = sbars[0], sbars[1], sbars[2]
check(mb.shown and ob.shown and not rb.shown and mb.point[5] == 0 and ob.point[5] == -(12 + 3),
      f"main and off hand stacked from the top: {mb.point[5]}, {ob.point[5]}")
check(mb.tag.tex == 9010 and ob.tag.tex == 9020 and mb.time.text == "1.8", "each with its weapon")
S.equip[18] = 903
G.Fire("PLAYER_EQUIPMENT_CHANGED", 18)
G.Fire("PLAYER_SWING", 2.2, 2)
check(rb.shown and rb.point[5] == -30, "a throw: its bar under the melee ones")
db.swing.byRange = True
G.Fire("PLAYER_SWING_RANGE_UPDATE", 0, True, True)
check(not rb.shown and mb.shown and ob.shown, "in melee range: the melee bars only")
G.Fire("PLAYER_SWING_RANGE_UPDATE", 0, False, True)
check(rb.shown and not mb.shown and rb.point[5] == 0, "out of melee reach: the ranged one only")
S.now = S.now + 10
ns.UpdateSwing()
check(not sholder.shown, "all done: nothing")
out = slash("golpes" if es else "swing")
check(sholder.shown and mb.shown and ob.shown, "/roguegod swing: the bars you'd see, swinging")
S.now = S.now + 7
G.RunTimers()
ns.UpdateSwing()
db.swing.hideBlizzard = False
ns.SwingBlizzard()
check(G.CVARS.showSwingTimer == "1", "Blizzard's back when you want them")
db.swing.hideBlizzard = True
ns.SwingBlizzard()

# ---------------------------------------------------------------- Kick ready: a pulse in the middle
pul = ns.PulseState()
pplace, poller = pul.place, pul.poller
kick = [w for w in pul.watch.values() if w.key == "kick"][0]
check(kick.spell == 1766 and not pplace.shown, "Kick known: watched")


def cooldown(spell, **kw):
    G.COOLDOWNS[spell] = lua.table(**kw)


def poll(seconds=0.2):
    poller.scripts.OnUpdate(poller, seconds)


G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 1766)
cooldown(1766, isActive=True, duration=10, startTime=S.now)
G.Fire("SPELL_UPDATE_COOLDOWN")
check(poller.shown, "cast: watched closely")
S.now = S.now + 10
cooldown(1766, isActive=False, duration=0)
poll()
check(pplace.shown and pul.art.icon.tex == 1766, "back: its icon big in the middle")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
check(not pplace.shown and not poller.shown, "and gone in under a second")
# The global cooldown isn't Kick coming back
cooldown(1766, isActive=True, duration=1, startTime=S.now)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 1
cooldown(1766, isActive=False, duration=0)
poll()
check(not pplace.shown, "the global cooldown: no pulse")
# In combat the times are hidden, but not whether it's cooling down
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 1766)
cooldown(1766, isActive=True, duration=G.SECRET)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 10
cooldown(1766, isActive=False, duration=G.SECRET)
poll()
check(pplace.shown, "the times hidden: still a pulse")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
# One you didn't pick: nothing
know(1856)
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 1856)
cooldown(1856, isActive=True, duration=300)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 300
cooldown(1856, isActive=False, duration=0)
poll()
check(pplace.shown, "Vanish, a big cooldown: on by default")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
db.pulse.spells.vanish = False
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 1856)
cooldown(1856, isActive=True, duration=300)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 300
cooldown(1856, isActive=False, duration=0)
poll()
check(not pplace.shown, "switched off: no pulse")
db.pulse.spells.vanish = True
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 1856)
cooldown(1856, isActive=True, duration=300)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 300
cooldown(1856, isActive=False, duration=0)
poll()
check(pplace.shown and pul.art.icon.tex == 1856, "picked: its pulse")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
out = slash("patada" if es else "kick")
check(pplace.shown and pul.art.icon.tex == 1766, "/roguegod kick shows it")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)

# In combat, instant spells one after another: the global cooldown never stops, and the game
# won't say whose cooldown it is (Kick's timer may even count the global one). MageGod 1.5.1's case
def gcd(active):
    G.COOLDOWNS[61304] = lua.table(isActive=active, duration=G.SECRET, startTime=G.SECRET)


def hidden_gcd():
    cooldown(1766, isActive=True, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET)


for _ in range(5):
    gcd(True)
    hidden_gcd()
    G.Fire("SPELL_UPDATE_COOLDOWN")
    for _ in range(7):
        S.now = S.now + 0.2
        poll()
gcd(False)
cooldown(1766, isActive=False, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET)
poll()
check(not pplace.shown, "in combat, five global cooldowns in a row: no pulse for Kick")
# Kick cast in a fight, unseen: once the global cooldown is over it still cools down, so it's its own
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", G.SECRET)
gcd(True)
hidden_gcd()
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 1
gcd(False)
poll()
for i in range(6):
    gcd(i % 2 == 0)
    S.now = S.now + 1.5
    poll()
cooldown(1766, isActive=False, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET)
gcd(True)
poll()
check(pplace.shown and pul.art.icon.tex == 1766, "in combat, Kick back after 10 s, even under other global cooldowns: pulse")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
G.COOLDOWNS[61304] = None

# A mob silences you: every spell shows cooling down for 4 s, and none of them was. MageGod 1.5.2's
S.LOC = 1
for _ in range(20):
    hidden_gcd()
    S.now = S.now + 0.2
    poll()
S.LOC = 0
cooldown(1766, isActive=False, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET)
poll()
check(not pplace.shown, "a silence ending: no pulse for Kick")
S.LOC = 1
cooldown(1766, isActive=True, duration=4, startTime=S.now, isOnGCD=False)
G.Fire("SPELL_UPDATE_COOLDOWN")
for _ in range(20):
    S.now = S.now + 0.2
    poll()
S.LOC = 0  # the game says it's over a moment before the spells
S.now = S.now + 0.2
poll()
cooldown(1766, isActive=False, duration=0, startTime=0, isOnGCD=False)
S.now = S.now + 0.1
poll()
check(not pplace.shown, "a silence ending, its time showing: no pulse")
# Only Kick's school locked out, the count not saying: the spell's own lockout does
G.LOCKOUT[1766] = 4
cooldown(1766, isActive=True, duration=4, startTime=S.now, isOnGCD=False)
G.Fire("SPELL_UPDATE_COOLDOWN")
for _ in range(20):
    S.now = S.now + 0.2
    poll()
G.LOCKOUT[1766] = None
S.now = S.now + 0.2
poll()
cooldown(1766, isActive=False, duration=0, startTime=0, isOnGCD=False)
S.now = S.now + 0.1
poll()
check(not pplace.shown, "a school locked out, ending: no pulse")
# Kick already cooling down when the silence comes: it still pulses when it's back
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1766)
cooldown(1766, isActive=True, duration=10, startTime=S.now, isOnGCD=False)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.LOC = 1
S.now = S.now + 4
poll()
S.LOC = 0
S.now = S.now + 6
cooldown(1766, isActive=False, duration=0, startTime=0, isOnGCD=False)
poll()
check(pplace.shown and pul.art.icon.tex == 1766, "cooling down before a silence: its pulse still comes")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
# The same in a fight, the times hidden and one global cooldown after another the whole time:
# Kick was seen as its own before the stun, and that still holds when the stun is over
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1766)
gcd(True)
cooldown(1766, isActive=True, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET, secretZero=True)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.LOC = 1
for _ in range(20):
    S.now = S.now + 0.2
    poll()
S.LOC = 0
for _ in range(29):
    S.now = S.now + 0.2
    poll()
cooldown(1766, isActive=False, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET, secretZero=True)
poll()
check(pplace.shown and pul.art.icon.tex == 1766, "seen as its own before a stun, the times hidden after it: its pulse still comes")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
G.COOLDOWNS[61304] = None
G.COOLDOWNS[1766] = None
# Shooting (Shoot or Throw, repeating): each shot shows the abilities cooling down, its time hidden,
# the global one not running, so Kick's timer passes for its own. MageGod 1.5.4's case
G.Fire("START_AUTOREPEAT_SPELL")
for _ in range(10):
    gcd(False)
    hidden_gcd()
    G.Fire("SPELL_UPDATE_COOLDOWN")
    for _ in range(8):
        S.now = S.now + 0.2
        poll()
check(not pplace.shown, "shooting: no pulse for Kick while it shoots")
G.Fire("STOP_AUTOREPEAT_SPELL")
for _ in range(8):
    S.now = S.now + 0.2
    poll()
cooldown(1766, isActive=False, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET)
poll()
check(not pplace.shown, "the shooting stopped, its last shot over: no pulse")
S.now = S.now + 3
pplace.scripts.OnUpdate(pplace, 0.1)
G.COOLDOWNS[61304] = None
G.COOLDOWNS[1766] = None
# In combat the game may say nothing of the global cooldown (no 61304), or say it never runs, and
# every time is hidden: one global cooldown after another shows Kick and Sinister Strike cooling down
# together. Sinister Strike has no cooldown of its own, so that isn't Kick's. MageGod 1.5.5's case
check(ns.PulseState().reference == 1752, "Sinister Strike known: it's asked about the global cooldown")
fight(True)
G.COOLDOWNS[61304] = None


def both_cooling(active, only=(1752, 1766)):
    for i in only:
        G.COOLDOWNS[i] = lua.table(isActive=active, duration=G.SECRET, startTime=G.SECRET, isOnGCD=G.SECRET)


def four_globals():
    for _ in range(4):
        both_cooling(True)
        G.Fire("SPELL_UPDATE_COOLDOWN")
        for _ in range(7):
            S.now = S.now + 0.2
            poll()
    both_cooling(False)
    G.Fire("SPELL_UPDATE_COOLDOWN")


four_globals()
check(not pplace.shown, "in combat, four global cooldowns in a row, the game saying nothing of them: no pulse for Kick")
G.COOLDOWNS[61304] = lua.table(isActive=False, duration=0, startTime=0)
four_globals()
check(not pplace.shown, "the game says the global cooldown isn't running, and Kick cools down with Sinister Strike: no pulse")
G.COOLDOWNS[61304] = None
# Kick cast in the fight, unseen: once Sinister Strike is ready it still cools down, so it's its own
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", G.SECRET)
both_cooling(True)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.now = S.now + 1
both_cooling(False, (1752,))
poll()
check(kick.own, "Kick cooling down with Sinister Strike ready: its own")
for _ in range(9):
    S.now = S.now + 1
    poll()
both_cooling(False, (1766,))
poll()
check(pplace.shown and pul.art.icon.tex == 1766, "Kick back, after other global cooldowns: its pulse")
S.now = S.now + 1
pplace.scripts.OnUpdate(pplace, 0.1)
fight(False)
for i in (1752, 1766):
    G.COOLDOWNS[i] = None

# ---------------------------------------------------------------- Range and aggro
rng = G.NAMED["RogueGodRange"]


def range_at(dist):
    S.dist = dist
    ns.UpdateRange()
    return (ns.RangeState("target"), rng.text.text) if rng.shown else None


target(dist=3)
check(range_at(3) == ("melee", L.RANGE.melee), f"in melee: says so in a word: {range_at(3)}")
check(range_at(8)[0] == "close", f"8 yards: close (Sap, Blind): {range_at(8)}")
check(range_at(25)[0] == "ranged", f"25 yards: throw range: {range_at(25)}")
check(range_at(45)[0] == "out", f"45 yards: out: {range_at(45)}")
db.range.meleeLabel = False
check(range_at(3)[1] != L.RANGE.melee, f"the word off: a number: {range_at(3)}")
db.range.meleeLabel = True
S.target.hostile = False
check(range_at(10) is None, "a friend: no range")
S.target.hostile = True
out = slash("rango" if es else "range")
check(len(out) == 2 and "Sinister Strike" in out[0], f"/roguegod range: what each check says: {out}")
thr = G.NAMED["RogueGodThreat"]
S.group = True
S.threat = lua.table(False, 1, 92, 92)
ns.UpdateThreat()
check(thr.shown and thr.text.text == L.THREAT % 92, "92% of the tank's threat in a group: warned")
S.threat = lua.table(True, 3, 100, 100)
ns.UpdateThreat()
check(thr.text.text == L.THREAT_PULLED, "the aggro: you have it")
S.group = False
ns.UpdateThreat()
check(not thr.shown, "solo: nothing")
S.threat = None

# ---------------------------------------------------------------- Range: Sinister Strike says "in range" from anywhere
S.meleeAnywhere = True
target(dist=25)
check(range_at(25)[0] == "ranged" and range_at(3)[0] == "melee", "a melee spell saying yes from afar isn't believed")
S.meleeAnywhere = False

# ---------------------------------------------------------------- Gathering tracking
gat = ns.GatherState().frame
gclick = [m.click for m in members.values() if m.key == "gather"][0]
S.tracking = lua.table()
ns.UpdateGather()
check(not gat.shown, "no gathering profession: nothing")
know(2580)
S.tracking = lua.eval('{ { name = "Find Minerals", spellID = 2580, active = false }, { name = "Find Treasure", spellID = 2481, active = true } }')
G.Fire("MINIMAP_UPDATE_TRACKING")
check(gat.shown and gat.icon.tex == 2580 and "gather" in reminders(), "a miner tracking treasure out in the world: the reminder, with its icon")
check(gclick.shown and gclick.attrs["type1"] == "spell" and gclick.attrs["spell1"] == "Find Minerals", "a click puts Find Minerals on")
S.tracking[1].active = True
G.Fire("MINIMAP_UPDATE_TRACKING")
check(not gat.shown and db.gather.last == "minerals", "on: gone, and remembered")
S.tracking[1].active = False
S.instance = True
G.Fire("PLAYER_ENTERING_WORLD")
check(not gat.shown, "in a dungeon: nothing")
S.instance = False
fight(True)
check(not gat.shown, "in a fight: nothing")
fight(False)
check(gat.shown, "the fight over: back")
out = slash("recoleccion" if es else "gather")
check(not gat.shown and not db.gather.enabled and out[0] == L.PREFIX + L.GATHER_OFF, "/roguegod gather turns it off")
slash("gather")
S.known[2580] = False
S.tracking = lua.table()
G.Fire("SPELLS_CHANGED")
check(not gat.shown, "no profession again: gone")

# ---------------------------------------------------------------- Riposte after a parry
rip = ns.ReactiveState("riposte")
check(not rip.known and not rip.place.shown, "Riposte not learnt: nothing")
out = slash("riposte")
check((L.REACTIVE_NOT_KNOWN % "Riposte") in out[0], f"and it says so: {out}")
S.now = S.now + 4
G.RunTimers()
know(14251)
target(dist=3)
G.USABLE.Riposte = lua.table(True, False)
G.Fire("SPELL_UPDATE_USABLE")
rip = ns.ReactiveState("riposte")
check(rip.known and rip.ready is True and rip.place.shown and rip.art.icon.tex == 14251 and not rip.art.icon.desat,
      "after a parry: its icon big in the middle")
G.USABLE.Riposte = lua.table(False, True)
G.Fire("UNIT_POWER_FREQUENT", "player")
rip = ns.ReactiveState("riposte")
check(rip.ready == "power" and rip.art.icon.desat, "short of energy: grey, still there")
G.USABLE.Riposte = lua.table(False, False)
G.Fire("SPELL_UPDATE_USABLE")
S.now = S.now + 1
rip.place.scripts.OnUpdate(rip.place, 0.2)
check(not ns.ReactiveState("riposte").place.shown, "the window gone: so is it")
G.USABLE.Riposte = lua.table(True, False)
G.COOLDOWNS["Riposte"] = lua.table(isActive=True, duration=6)
G.Fire("SPELL_UPDATE_USABLE")
check(not ns.ReactiveState("riposte").ready, "on its own cooldown: not shown")
G.COOLDOWNS["Riposte"] = None
G.USABLE.Riposte = None
G.Fire("SPELL_UPDATE_USABLE")
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")

# ---------------------------------------------------------------- A protection potion's shield
sh = ns.ShieldState().bar
S.absorb = 1950
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 17543)
G.RunTimers()
check(sh.shown and sh.status.minmax[2] == 1950 and sh.status.value == 1950 and sh.time.text == "2:00",
      "a Greater Fire Protection Potion: its bar, full, two minutes")
check(tuple(list(sh.status.barColor.values())[:3]) == (1, 0.42, 0.1), "in fire's colour")
S.absorb = 900
S.secretAbsorb = True
S.now = S.now + 30
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(sh.shown and sh.status.value == 900 and sh.status.hiddenValue and sh.time.text == "1:30", "hidden in a fight: the game fills it")
S.secretAbsorb = False
S.absorb = 0
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(not sh.shown, "used up: gone")
# A priest's Power Word: Shield on you: seen once the game shows your buffs, in its own colour
S.absorb = 942
S.auras = lua.table("Power Word: Shield")
S.auraTimes = lua.table()
S.auraTimes["Power Word: Shield"] = lua.table(S.now + 25, 30, 10901)
G.Fire("UNIT_AURA", "player")
check(sh.shown and sh.status.minmax[2] == 942 and sh.time.text == "25" and sh.icon.tex == 10901
      and tuple(list(sh.status.barColor.values())[:3]) == (1, 0.92, 0.6), "a priest's Power Word: Shield: its bar, in its colour")
S.absorb = 0
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(not sh.shown, "broken: gone")
# A shield the table doesn't have is none of the bar's
S.absorb = 300
S.auras = lua.table("Some Ward")
S.auraTimes = lua.table()
S.now = S.now + 60
G.Fire("UNIT_AURA", "player")
check(not sh.shown, "a shield it can't tell: nothing")
auras()
S.absorb = None

# ---------------------------------------------------------------- What the review found
# The poison you chose is beyond your level: the usual one meanwhile, and no error
S.level = 25
db.poisons.off = "deadly"
S.enchants = lua.table()
ns.UpdatePoisons()
check(ns.PoisonWanted("off") == "instant", "Deadly chosen at level 25: Instant until 30")
db.poisons.off = "auto"
S.level = 18
ns.SetUnlocked(True)
check(pf.main.shown and pf.main.icon.tex == "Interface\\Icons\\INV_Misc_QuestionMark", "unlocked at level 18: a question mark, not an error")
ns.SetUnlocked(False)
S.level = 30
# The poison is put on before the cast says it's done: the snapshot from its start still tells
S.enchants = lua.table()
db.poisons.last.off = None
G.Fire("UNIT_SPELLCAST_START", "player", "guid", 990002)
S.enchants.off = lua.table(1800, 90)
G.Fire("UNIT_INVENTORY_CHANGED", "player")
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 990002)
check(db.poisons.last.off == "deadly", "learnt even when the weapon changed first")
db.poisons.last.off = None
# A stand-in clicked on isn't learnt as the hand's poison
oc.attrs = lua.table(type1="item", item1="item:6949")
oc.hooks.PostClick(oc)
check(db.poisons.last.off is None, "Instant clicked onto the off hand for want of Deadly: not learnt")
# The stock reminder takes the mouse out of combat for its tooltip, and none in a fight
S["items"][2892] = 2
S.enchants = lua.table(main=lua.table(1500, 60), off=lua.table(1500, 60))
ns.UpdatePoisons()
check(pf.stock.shown and pf.stock.mouse, "the stock reminder takes the mouse for its tooltip")
pf.stock.scripts.OnEnter(pf.stock)
check(G.TOOLTIP[1] == L.POISON_STOCK, f"which says what's left: {list(G.TOOLTIP.values())}")
S.enchants = lua.table()
ns.UpdatePoisons()
fight(True)
check(not pf.stock.mouse and not pf.main.mouse and mc.x is None and not mc.shown,
      "in a fight: no icon takes the mouse, and the clicks hang from nothing")
fight(False)
check(pf.main.mouse and mc.shown and mc.x is not None, "after it: back")
S["items"][2892] = 10
# Death Mark: a new target is read at once
know(1316709)
dbox = ns.DeathMarkState().container
before = dbox.updates or 0
target(dist=3)
check((dbox.updates or 0) == before + 1, "Death Mark: the new target's auras read at once")
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")


# ---------------------------------------------------------------- Big cooldowns: only the ones you know
pw = {w.key: w for w in ns.PulseState().watch.values()}
check(pw["preparation"].spell is None and db.pulse.spells.preparation, "Preparation on by default, not known: not watched")
know(14185)
check(pw["preparation"].spell == 14185, "learnt: watched")

# ---------------------------------------------------------------- Your effects on your target
tt = ns.TargetTimersState()
know(1943, 703, 408)
tt = ns.TargetTimersState()
keys = [b.key for b in tt.boxes.values()]
check(keys == ["rupture", "garrote", "kidney", "blind", "deadly"], f"only what you know, in order (Deadly from level 30): {keys}")
b1 = tt.boxes[1]
check(b1.container.slot.filter == "HARMFUL|PLAYER" and b1.container.unit == "target"
      and watched(b1.container) == [1943, 8639, 8640, 11273, 11274, 11275], "Rupture: your own, on your target, every rank")
d = b1.box.dressed
check(d.ready and G.Same(b1.container.button.durationText.text, d.time) and G.Same(b1.container.button.iconTexture, d.icon),
      "the game writes its seconds and sets its icon")
b5 = tt.boxes[5]
check(G.Same(b5.container.button.applications, b5.box.dressed.stacks), "Deadly Poison's stacks too")
check(b1.box.point[4] == 0 and tt.boxes[2].box.point[4] == -(24 + 3), "side by side, outward from the nameplate")
S.plate = lua.table()
target(dist=3)
check(G.Same(tt.row.point[2], S.plate) and tt.row.point[1] == "RIGHT" and tt.row.point[3] == "LEFT", "at the left of your target's nameplate")
check(all((b.container.updates or 0) > 0 for b in tt.boxes.values()), "a new target: its auras read at once")
S.plate = None
G.Fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
check(G.Same(tt.row.point[2], tt.spot), "no nameplate: on your spot")
tt.row.protected = True
S.plate = lua.table()
S.combat = True
G.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check(G.Same(tt.row.point[2], tt.spot), "protected in a fight: it waits")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
check(G.Same(tt.row.point[2], S.plate), "and moves once it's over")
tt.row.protected = None
db.targetTimers.spells.garrote = False
ns.UpdateTargetTimers()
keys = [b.key for b in ns.TargetTimersState().boxes.values()]
check(keys == ["rupture", "kidney", "blind", "deadly"],
      f"Garrote off: gone from the row: {keys}")
db.targetTimers.spells.garrote = True
ns.UpdateTargetTimers()
db.targetTimers.size = 30
ns.UpdateTargetTimers()
tt = ns.TargetTimersState()
check(tt.boxes[2].box.width == 30 and tt.boxes[2].box.point[4] == -33, "a new size: resized, not rebuilt")
db.targetTimers.size = 24
ns.UpdateTargetTimers()
out = slash("temporizadores" if es else "timers")
tt = ns.TargetTimersState()
check(tt.samples.rupture.shown and tt.samples.rupture.look.time.text == "5" and G.Same(tt.row.point[2], tt.spot),
      "/roguegod timers: samples, on your spot")
S.now = S.now + 7
G.RunTimers()
check(not tt.samples.rupture.shown, "and gone")
S.target = None
S.plate = None
G.Fire("PLAYER_TARGET_CHANGED")

# ---------------------------------------------------------------- Kick when it counts
ist = ns.InterruptState()
kf = ist.frame
check(ist.spell == 1766 and not kf.shown, "Kick known, nothing cast: nothing")
target(dist=3)
S.cast = lua.table("Fireball", False)
G.Fire("UNIT_SPELLCAST_START", "target")
check(kf.shown and kf.icon.tex == 1766 and kf.breath.playing and kf.inner.alpha == 1,
      "the target casts, Kick ready, in reach: its icon glows")
S.cast = lua.table(G.Hidden("Fireball"), G.Hidden(False))
G.Fire("UNIT_SPELLCAST_START", "target")
check(kf.shown and kf.inner.alpha == 1 and kf.inner.hiddenAlpha, "all of it hidden, a cast that can be cut: the game shows it")
S.cast = lua.table(G.Hidden("Throw Bone"), G.Hidden(True))
G.Fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
check(kf.inner.alpha == 0 and kf.inner.hiddenAlpha, "one that can't be cut, hidden: the game hides it itself")
S.cast = lua.table(G.Hidden("Throw Bone"), G.Hidden(False))
G.Fire("UNIT_SPELLCAST_INTERRUPTIBLE", "target")
check(kf.inner.alpha == 1, "it becomes cuttable: shown again")
S.cast = lua.table("Holy Fire", True)
G.Fire("UNIT_SPELLCAST_START", "target")
check(not kf.shown, "a cast that can't be interrupted: nothing")
S.cast = lua.table("Fireball", False)
G.Fire("UNIT_SPELLCAST_START", "target")
check(kf.shown and kf.inner.alpha == 1 and not kf.inner.hiddenAlpha, "readable and cuttable: shown, the game not asked")
S.cast = None
S.channel = lua.table("Arcane Missiles", False)
G.Fire("UNIT_SPELLCAST_CHANNEL_START", "target")
check(kf.shown, "a channel: shown")
S.dist = 8
ns.UpdateInterrupt()
check(not kf.shown, "out of melee reach: nothing")
S.dist = 3
G.COOLDOWNS["Kick"] = lua.table(isActive=True, duration=10)
ns.UpdateInterrupt()
check(not kf.shown, "Kick cooling down: nothing")
G.COOLDOWNS["Kick"] = lua.table(isActive=True, duration=1)
ns.UpdateInterrupt()
check(kf.shown, "only the global cooldown: still shown")
G.COOLDOWNS["Kick"] = None
G.USABLE.Kick = lua.table(False, True)
ns.UpdateInterrupt()
check(not kf.shown, "short of energy: nothing")
G.USABLE.Kick = None
S.channel = None
G.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "target")
check(not kf.shown, "the cast over: gone")
db.interrupt.enabled = False
S.cast = lua.table("Fireball", False)
ns.UpdateInterrupt()
check(not kf.shown, "switched off: nothing")
db.interrupt.enabled = True
S.cast = None
out = slash("interrumpir" if es else "interrupt")
check(kf.shown and G.Same(kf.point[2], ist.spot), "/roguegod interrupt: a sample on your spot")
S.now = S.now + 5
G.RunTimers()
check(not kf.shown, "and gone")
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")


# ---------------------------------------------------------------- Gear, bags and group (Repair.lua, GroupBuffs.lua)
cf = ns.CommonIconsState()
rep_f, bag_f = cf.repair.repair, cf.repair.bags
check(not rep_f.shown and not bag_f.shown, "gear fine, bags roomy: nothing")
S.durability = lua.eval("{ [1] = { 10, 100 }, [5] = { 80, 100 } }")
G.Fire("UPDATE_INVENTORY_DURABILITY")
check(rep_f.shown and rep_f.icon.tex == "Interface\\Icons\\Trade_BlackSmithing" and rep_f.count.text == "10%" and "repair" in reminders(),
      f"a piece at 10%: the reminder, with it: {rep_f.count.text}")
rep_f.scripts.OnEnter(rep_f)
check(G.TOOLTIP[1] == ns.REPAIR_TEXT.WORN % 10, f"its tooltip: {list(G.TOOLTIP.values())}")
S.freeSlots = lua.eval("{ [0] = 1, [1] = 0, [2] = 0, [3] = 0, [4] = 0 }")
G.Fire("BAG_UPDATE_DELAYED")
check(bag_f.shown and bag_f.count.text == "1", f"one free slot: the bags' reminder: {bag_f.count.text}")
fight(True)
check(not rep_f.shown and not bag_f.shown, "not in a fight")
fight(False)
check(rep_f.shown and bag_f.shown, "back after it")
db.repair.low = 5
ns.RefreshRepair()
check(not rep_f.shown, "the line lower than the gear: gone")
db.repair.low = 25
S.repairs = True
printed.clear()
G.Fire("MERCHANT_SHOW")
check(any((ns.REPAIR_TEXT.VENDOR % 10) in line for line in printed), f"a merchant who repairs: a line in the chat: {printed}")
S.repairs = None
S.durability = lua.table()
S.freeSlots = lua.table()
G.Fire("UPDATE_INVENTORY_DURABILITY")
check(not rep_f.shown and not bag_f.shown, "repaired and emptied: gone")
# A rogue has no group buffs: in a group, nothing
S.group = True
G.Fire("GROUP_ROSTER_UPDATE")
check(not any(f.shown for f in cf.group.values()), "a rogue in a group: no group buff to give")
S.group = False
# The wiring, with what another class's buff would look like
saved = ns.GroupBuffReminders
ns.GroupBuffReminders = lua.eval('function() return { { key = "intellect", spell = "Arcane Intellect", icon = 135932, count = 2, unit = "party2", text = "Arcane Intellect: 2 missing", click = "Click: cast it on Bob" } } end')
ns.UpdateGroupBuffs()
g1 = cf.group[1]
gclick1 = [m.click for m in members.values() if m.key == "group1"][0]
check(g1.shown and g1.icon.tex == 135932 and g1.count.text == "2", "a missing buff: its icon and how many lack it")
check(gclick1.shown and gclick1.attrs["type1"] == "spell" and gclick1.attrs["spell1"] == "Arcane Intellect" and gclick1.attrs["unit1"] == "party2"
      and gclick1.hint == "Click: cast it on Bob", "the click casts it on the first in range")
ns.GroupBuffReminders = lua.eval('function() return { { key = "intellect", spell = "Arcane Intellect", icon = 135932, count = 1, text = "x" } } end')
ns.UpdateGroupBuffs()
check(g1.shown and not gclick1.shown, "nobody in range: shown, nothing to click")
ns.GroupBuffReminders = saved
ns.UpdateGroupBuffs()
check(not g1.shown, "back to the rogue's: none")


# ---------------------------------------------------------------- Enemy in combat (for PvP)
tf = ns.TargetCombatState().frame
SWORDS = "Interface\\CharacterFrame\\UI-StateIcon"
S.plate = lua.table()
S.target = lua.table(hostile=True, player=True)
S.targetCombat = False
G.Fire("PLAYER_TARGET_CHANGED")
check(not tf.shown, "an enemy player out of combat: no swords (Vanish, then Sap)")
S.targetCombat = True
G.Fire("UNIT_FLAGS", "target")
check(tf.shown and tf.icon.tex == SWORDS and G.Same(tf.point[2], S.plate) and tf.point[1] == "BOTTOM" and tf.point[3] == "TOPRIGHT",
      "in combat: the game's crossed swords at the top right of its nameplate")
check(tf.width == 22 and tf.inner.alpha == 1 and not tf.inner.hiddenAlpha, "small, and read by the addon")
S.target.player = False
ns.UpdateTargetCombat()
check(not tf.shown, "an NPC in combat: nothing, only players by default")
db.targetCombat.playersOnly = False
ns.UpdateTargetCombat()
check(tf.shown, "every enemy if you want")
db.targetCombat.playersOnly = True
S.target.player = True
S.targetCombat = G.Hidden(True)
ns.UpdateTargetCombat()
check(tf.shown and tf.inner.alpha == 1 and tf.inner.hiddenAlpha, "should the game hide the answer: it shows the swords itself")
S.targetCombat = G.Hidden(False)
ns.UpdateTargetCombat()
check(tf.shown and tf.inner.alpha == 0 and tf.inner.hiddenAlpha, "or hides them")
S.targetCombat = True
S.target.hostile = False
ns.UpdateTargetCombat()
check(not tf.shown, "a friend: nothing")
S.target.hostile = True
S.targetDead = True
G.Fire("UNIT_HEALTH", "target")
check(not tf.shown, "dead: nothing")
S.targetDead = False
db.targetCombat.enabled = False
ns.UpdateTargetCombat()
check(not tf.shown, "switched off: nothing")
db.targetCombat.enabled = True
S.target = None
S.plate = None
S.targetCombat = None
G.Fire("PLAYER_TARGET_CHANGED")
check(not tf.shown, "no target: nothing")
out = slash("combate" if es else "combat")
check(tf.shown and G.Same(tf.point[2], ns.TargetCombatState().spot), "/roguegod combat: the swords on your spot")
S.now = S.now + 5
G.RunTimers()
check(not tf.shown, "and gone")

# ---------------------------------------------------------------- Moving the displays
S.enchants = lua.table()
ns.SetUnlocked(True)
check(reminders() == ["main", "off", "stock", "reagent1", "reagent2", "repair", "bags", "gather"] and not mc.shown, f"unlocked: every reminder's sample, no clicks: {reminders()}")
check(cholder.shown and fills() == [1, 1, 1, 0, 0], "three combo points to drag")
check(ns.SliceState().sample.shown and ns.DeathMarkState().sample.shown and sholder.shown and pplace.shown,
      "the bar, the mark, the swings and the pulse")
check(all(f.mover.shown for f in ns.movers.values()), "each with its handle")
ns.SetUnlocked(False)
check(not cholder.shown and not ns.DeathMarkState().sample.shown, "locked: back to what's real")
S.combat = True
out = slash("unlock")
check(not ns.unlocked and out[0] == L.PREFIX + L.NOT_IN_COMBAT, "not in combat")
S.combat = False

# ---------------------------------------------------------------- Options
win, pages = ns.OptionsWindow()
page = {p.key: p for p in pages.values()}
check(list(page.keys()) == ["poisons", "combat", "procs", "swing", "range"], f"pages: {list(page.keys())}")


def controls(key):
    ns.ToggleOptions(key)
    return {c.setting: c for c in page[key].controls.values()}


pc = controls("poisons")
main = pc[L.OPT_POISON_MAIN]
check(main.text == L.POISON_AUTO, f"main hand: auto: {main.text}")
main.scripts.OnClick(main)
check(db.poisons.main == "instant" and main.text == "Instant Poison", f"next: {main.text}")
db.poisons.main = "auto"
mins = pc[L.OPT_POISON_MINUTES]
mins.scripts.OnValueChanged(mins, 5)
check(db.poisons.warnMinutes == 5, "the warning's minutes")
mins.scripts.OnValueChanged(mins, 3)
stock = pc[L.OPT_STOCK]
stock.checked = False
stock.scripts.OnClick(stock)
check(not db.poisons.stock, "the stock reminder can go")
stock.checked = True
stock.scripts.OnClick(stock)
check(pc[L.OPT_RESPEC] is not None and pc[L.OPT_POISON_CLICK] is not None, "the trainer's note and the click are there")
cc = controls("combat")
check(cc[L.OPT_SLICE % "Slice and Dice"] is not None and cc[L.OPT_COMBO] is not None and cc[L.OPT_DEATH_MARK % "Death Mark"] is not None,
      "Slice and Dice, combo points and Death Mark")
size = cc[L.OPT_COMBO_SIZE]
size.scripts.OnValueChanged(size, 30)
check(db.combo.size == 30 and cholder.shown, "the combo size, and it shows them")
size.scripts.OnValueChanged(size, 18)
full = cc[L.OPT_COMBO_FULL]
full.scripts.OnClick(full)
G.COLOR_INFO.swatchFunc()
check(tuple(db.combo.full[k] for k in "rgb") == (0, 0, 1) and rgb(pips[1].full) == (0, 0, 1), "its colour at five is yours")
G.COLOR_INFO.cancelFunc()
prc = controls("procs")
check(prc[L.OPT_PROC_GHOSTLY % "Ghostly Strike"] is not None and prc[L.OPT_PULSE] is not None, "the procs and the pulse")
shank = prc["Shank"]
shank.checked = True
shank.scripts.OnClick(shank)
check(db.pulse.spells.shank, "Shank can be picked for the pulse")
swc = controls("swing")
check(swc[L.OPT_SWING_RANGED] is not None and swc[L.OPT_SWING_BY_RANGE] is not None, "the swing page")
rc = controls("range")
check(all(L.RANGE[s] in rc for s in ("melee", "close", "ranged", "out")), "a preview sample for each state")
check(rc[L.OPT_THREAT] is not None, "and the aggro")
win.Hide(win)
S.now = S.now + 10
G.RunTimers()

# ---------------------------------------------------------------- Not a rogue
S["class"] = "WARRIOR"
S.enchants = lua.table()
target(dist=3)
S.combo = 3
ns.RefreshAll()
check(reminders() == [] and not cholder.shown and range_at(3) is None, "a warrior sees none of it")
S["class"] = "ROGUE"
S.combo = 0
ns.RefreshAll()

out = slash("help")
check(len(out) == len(list(L.HELP.values())), "help lists the commands")
slash("boton" if es else "button")
check(db.minimapButton.hide and not G.NAMED["RogueGodMinimapButton"].shown, "the minimap button can be hidden")
slash("button")
btn = G.NAMED["RogueGodMinimapButton"]
btn.scripts.OnEnter(btn)
check(any("Instant Poison: 10" == line for line in G.TOOLTIP.values()), f"its tooltip: your poisons: {list(G.TOOLTIP.values())}")

# ---------------------------------------------------------------- Talent reset price at the trainer
rs = ns.RespecState()
rnote, recs = rs.note, rs.records
DAY = 86400
T0 = 1795600000
S.server, S.money = T0, 500000
popup = G.CreateFrame("Frame")
TRAINER = lua.eval('{ { gossipOptionID = 101, name = "I am here for training." }, { gossipOptionID = 102, name = "I wish to unlearn my class or legacy talents." } }')
G.GOSSIP_OPTIONS = TRAINER
G.Fire("GOSSIP_SHOW")
check(rnote.shown and G.Same(rnote.anchor, G.GossipFrame), "your class trainer: a note under its window")
check((L.RESPEC_UNKNOWN % "RogueGod") in rnote.body.text, "no reset written down yet: it says so")
check(rgb(rnote.title) == (1, 0.957, 0.408), "in the rogue's colour")
G.Fire("GOSSIP_CLOSED")
G.C_GossipInfo.SelectOption(102)
G.POPUPS.CONFIRM_TALENT_WIPE = popup
G.Fire("CONFIRM_TALENT_WIPE", 10000, 0)
G.RunTimers()
check(rnote.shown and G.Same(rnote.anchor, popup), "the price dialog: the note under it")
G.ConfirmTalentWipe()
S.money = 490000
G.Fire("PLAYER_MONEY")
r = recs["0"]
check(r.reset == T0 and r.paid == 10000, "paid: the reset written down, with its price")
out = slash("talentos" if es else "respec")
check(any(L.RESPEC_TITLE in line for line in out), "and in the chat")
rnote.Hide(rnote)
S["class"] = "MAGE"
G.Fire("GOSSIP_SHOW")
check(not rnote.shown, "another class: not this addon's trainer")
S["class"] = "ROGUE"
G.Fire("GOSSIP_SHOW")
check(rnote.shown, "the rogue's: the note")


# ---------------------------------------------------------------- Another class: nothing of the addon on screen
# Every ...God addon loads for every character. Logged in as a mage, with everything a reminder
# could be about (gear worn, bags nearly full, reagents low, in a group missing a buff, a herbalist
# without its tracking, an enemy casting with five combo points), RogueGod shows nothing but its
# minimap button: not even samples while moving the displays
lua2 = LuaRuntime(unpack_returned_tuples=True)
printed2 = []
lua2.globals().py_print = lambda *a: printed2.append(" ".join(str(x) for x in a))
lua2.globals().LOCALE = LOCALE
lua2.execute(PRELUDE)
lua2.execute(GUARDS)
G2 = lua2.globals()
S2 = G2.G
S2["class"] = "MAGE"
S2.level = 60
lua2.execute('SPELLS[3561] = "Teleport: Stormwind" SPELLS[1459] = "Arcane Intellect" ITEM_NAMES[17031] = "Rune of Teleportation"')
S2.known = lua2.table()
for spell in (3561, 1459, 2383, 1752, 5171, 1766, 2842, 1856, 14278, 14251, 1316709, 1943):
    S2.known[spell] = True
S2["items"] = lua2.table()
S2["items"][6949] = 1  # a poison, not a mage's
S2.group = True
S2.tracking = lua2.eval('{ { name = "Find Herbs", spellID = 2383, active = false } }')
S2.durability = lua2.eval("{ [1] = { 5, 100 } }")
S2.freeSlots = lua2.eval("{ [0] = 2, [1] = 0, [2] = 0, [3] = 0, [4] = 0 }")
S2.target = lua2.table(hostile=True, player=True)
S2.targetCombat = True
S2.dist = 3
S2.combo = 5
S2.cast = lua2.table("Fireball", False)
S2.absorb = 900
ns2 = lua2.table()
load2 = lua2.eval('function(src, name) return assert(loadstring(src, "@" .. name)) end')
for fname in re.findall(r"^(\w+\.lua)$", toc, re.M):
    load2(Path(ADDON, fname).read_text(encoding="utf-8"), fname)("RogueGod", ns2)
G2.BuildItemYards(ns2)
G2.Fire("ADDON_LOADED", "RogueGod")
G2.Fire("PLAYER_LOGIN")
for event in ("BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE", "MINIMAP_UPDATE_TRACKING", "UPDATE_INVENTORY_DURABILITY",
              "PLAYER_TARGET_CHANGED", "SPELLS_CHANGED", "UNIT_POWER_FREQUENT", "UNIT_INVENTORY_CHANGED"):
    G2.Fire(event)
G2.Fire("UNIT_SPELLCAST_START", "target")
G2.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 17543)
G2.RunTimers()
G2.TickAll(0.2)
check(len(list(ns2.ReagentReminders().values())) > 0 and len(list(ns2.RepairReminders().values())) == 2
      and len(list(ns2.GroupBuffReminders().values())) > 0 and ns2.GatherReminder() is not None,
      "as a mage: reagents low, gear worn, bags nearly full, a group buff missing, herbs untracked")
mine = lua2.table()
mine[G2.NAMED["RogueGodMinimapButton"]] = True
seen = list(G2.SeenFrames(mine).values())
check(seen == [], f"a mage sees nothing of RogueGod but its minimap button: {seen}")
check(G2.NAMED["RogueGodMinimapButton"].shown, "the minimap button stays")
# Nor anything in the chat on its own: a vendor who repairs and sells the mage's runes, a talent
# reset. Each ...God addon would repeat the line
printed2.clear()
S2.repairs = True
S2.durability = lua2.eval("{ [1] = { 40, 100 } }")
lua2.execute("GetMerchantNumItems = function() return 1 end GetMerchantItemID = function() return 17031 end")
G2.Fire("UPDATE_INVENTORY_DURABILITY")
G2.Fire("MERCHANT_SHOW")
G2.Fire("CONFIRM_TALENT_WIPE", 10000, 0)
G2.ConfirmTalentWipe()
G2.RunTimers()
check(list(printed2) == [], f"a mage at a vendor or resetting talents: nothing in the chat: {printed2}")
S2.repairs = None
# Moving the displays: it says no, and why
printed2.clear()
G2.SlashCmdList.ROGUEGOD("unlock")
check(not ns2.unlocked and len(printed2) == 1 and ns2.L.OTHER_CLASS in printed2[0],
      f"/roguegod unlock as a mage: no, and why: {printed2}")
printed2.clear()
G2.NAMED["RogueGodMinimapButton"].scripts.OnClick(G2.NAMED["RogueGodMinimapButton"], "RightButton")
check(not ns2.unlocked and len(printed2) == 1 and ns2.L.OTHER_CLASS in printed2[0], "the minimap button's right click: the same")
printed2.clear()
G2.SlashCmdList.ROGUEGOD("poisons")
check(len(printed2) > 0, "a command asked for still answers")
for word in ("slice", "deathmark", "combo", "procs", "kick", "swing", "timers", "interrupt", "riposte", "poisons", "range"):
    G2.SlashCmdList.ROGUEGOD(word)
G2.TickAll(0.2)
seen = list(G2.SeenFrames(mine).values())
check(seen == [], f"nor when trying the displays from the chat: {seen}")
S2.now = S2.now + 10
G2.RunTimers()
ns2.SetUnlocked(True)
G2.TickAll(0.2)
seen = list(G2.SeenFrames(mine).values())
check(seen == [], f"nor while moving the displays, not even their boxes: {seen}")
ns2.SetUnlocked(False)
S2.combat = True
G2.Fire("PLAYER_REGEN_DISABLED")
G2.TickAll(0.2)
seen = list(G2.SeenFrames(mine).values())
check(seen == [], f"nor in a fight: {seen}")
S2.combat = False
G2.Fire("PLAYER_REGEN_ENABLED")
check(list(G2.LEAKS.values()) == [], f"and no global left behind: {list(G2.LEAKS.values())}")
# The rogue's session, for comparison: moving the displays does show them
ns.SetUnlocked(True)
mine1 = lua.table()
mine1[G.NAMED["RogueGodMinimapButton"]] = True
check(len(list(G.SeenFrames(mine1).values())) > 5, "(and a rogue does see them: the check sees what's on screen)")
ns.SetUnlocked(False)

# ---------------------------------------------------------------- Every string in both languages
missing = [k for k in ("SLICE_MISSING", "CLICK_POISON", "POISON_LEFT", "OPT_REAGENTS", "RANGE_REPORT") if L[k] is None]
check(not missing, f"strings: {missing}")

print()
blocked = sorted(set(G.BLOCKED.values()))
# ---------------------------------------------------------------- At a merchant: repair and buy reagents (shared files)
# (ClassGods/test_vendor_block.py: the same block in every ...God harness)
lua.execute('''
G.bought = {}
G.prices = {}
GetMerchantNumItems = function() return #G.merchant end
GetMerchantItemID = function(i) return G.merchant[i] end
GetMerchantItemInfo = function(i) local id = G.merchant[i] return "item " .. id, 0, G.prices[id] or 100, 1, -1, true end
GetMerchantItemMaxStack = function() return 20 end
BuyMerchantItem = function(i, n)
  local id = G.merchant[i]
  table.insert(G.bought, n)
  G.items[id] = (G.items[id] or 0) + n
  G.money = G.money - (G.prices[id] or 100) * n
end
GetMoney = function() return G.money or 0 end
GetRepairAllCost = function() return G.repairCost or 0, (G.repairCost or 0) > 0 end
RepairAllItems = function() G.repaired = (G.repaired or 0) + 1 G.money = G.money - G.repairCost G.repairCost = 0 end
CanMerchantRepair = function() return G.repairs end
GetCoinTextureString = nil
''')
if S["items"] is None:
    S["items"] = lua.table()
S.merchant = lua.table()
VT = ns.REPAIR_TEXT
me = {"HunterGod": "HUNTER", "MageGod": "MAGE", "WarriorGod": "WARRIOR", "PaladinGod": "PALADIN", "RogueGod": "ROGUE",
      "PriestGod": "PRIEST", "ShamanGod": "SHAMAN", "WarlockGod": "WARLOCK", "DruidGod": "DRUID"}[Path(ADDON).resolve().name]
S["class"] = me
other = "PRIEST" if me != "PRIEST" else "MAGE"
check(db.repair.auto is False and VT.OPT_AUTO, "repairing at a merchant: an option, off by default")
S.repairs, S.repairCost, S.money, S.repaired = True, 12345, 100000, 0
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 0, "off: it doesn't repair")
db.repair.auto = True
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and S.money == 100000 - 12345 and len(printed) == 1 and VT.REPAIRED % "1g 23s 45c" in printed[0],
      f"on: it repairs everything and says what it cost: {list(printed)}")
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1, "nothing worn: it doesn't repair again")
S.repairCost, S.money = 50000, 1000
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and len(printed) == 1 and VT.SHORT % "5g 0s 0c" in printed[0],
      f"not enough money: says so and doesn't repair: {list(printed)}")
S.money = 100000
S.repairs = False
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and not printed, "a merchant who doesn't repair: nothing")
S.repairs = True
S["class"] = other
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and not printed, "another class: this addon doesn't repair (that class's own does)")
S["class"] = me
S.repairs, S.repairCost = False, 0
db.repair.auto = False

own = ns.REAGENTS[me] if ns.REAGENTS else None
r = None
if own:
    for i in range(1, len(own) + 1):
        if own[i].vendor and own[i].stock and G.C_Spell.GetSpellName(own[i].spells[1]):
            r = own[i]
            break
if r:
    RT2 = ns.REAGENT_TEXT
    check(db.reagents.buy is False and RT2.OPT_BUY, "buying reagents: an option, off by default")
    # Only its spell known: a better rank would take over
    for i in range(1, len(own) + 1):
        for j in range(1, len(own[i].spells) + 1):
            S.known[own[i].spells[j]] = None
    know(r.spells[1])
    G.Fire("SPELLS_CHANGED")
    S["items"][r.item] = 2
    S.merchant = lua.table(159, r.item)
    S.money = 1000000
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(len(S.bought) == 0, "off: it doesn't buy")
    db.reagents.buy = True
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    want = r.stock - 2
    check(S["items"][r.item] == r.stock and sum(S.bought[i] for i in range(1, len(S.bought) + 1)) == want
          and all(S.bought[i] <= 20 for i in range(1, len(S.bought) + 1)),
          f"on: it buys up to {r.stock}, at most a stack at a time: {S['items'][r.item]}")
    money = f"{want * 100 // 10000}g {want * 100 // 100 % 100}s 0c"
    check(len(printed) == 1 and RT2.BOUGHT.split("%d")[0] in printed[0] and money in printed[0],
          f"and says what it bought and spent: {list(printed)}")
    bought = len(S.bought)
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(len(S.bought) == bought and not printed, "enough already: nothing")
    S["items"][r.item] = 0
    S.money = 250
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == 2, f"only what the money pays for: {S['items'][r.item]}")
    S.money = 0
    S["items"][r.item] = 0
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == 0 and len(printed) == 1 and RT2.SHORT.split("%s")[0] in printed[0],
          f"no money: says so: {list(printed)}")
    S.money = 1000000
    S["class"] = other
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == 0, "another class: this addon doesn't buy")
    S["class"] = me
    db.reagents.enabled = False
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == r.stock, "it buys with the low reagent reminder off too")
    db.reagents.enabled = True
    db.reagents.buy = False
    know(r.spells[1], on=False)
    G.Fire("SPELLS_CHANGED")
    S["items"][r.item] = 0
    S.merchant = lua.table()
    G.Fire("BAG_UPDATE_DELAYED")

# ---------------------------------------------------------------- Reagent vendors on the world map (shared files)
# (ClassGods/test_reagentmap_block.py: the same block in every ...God harness that spends reagents)
lua.execute('''
HBD_PINS_WORLDMAP_SHOW_PARENT = 1
local pinsLib = {
  AddWorldMapIconMap = function(_, ref, pin, m, x, y) G.mapPins = (G.mapPins or 0) + 1 G.lastPin = pin end,
  RemoveAllWorldMapIcons = function() G.mapPins = 0 end,
}
LibStub = setmetatable({}, { __call = function(_, name) if name == "HereBeDragons-Pins-2.0" then return pinsLib end end })
UnitFactionGroup = function() return G.faction or "Alliance" end
''')
MT = ns.REAGENT_MAP_TEXT
me = {"MageGod": "MAGE", "PriestGod": "PRIEST", "DruidGod": "DRUID", "PaladinGod": "PALADIN", "RogueGod": "ROGUE",
      "ShamanGod": "SHAMAN", "WarlockGod": "WARLOCK"}[Path(ADDON).resolve().name]
S["class"] = me
own = ns.REAGENTS[me]
r = None
for i in range(1, len(own) + 1):
    if own[i].vendor and G.C_Spell.GetSpellName(own[i].spells[1]):
        r = own[i]
        break
check(db.reagents.map is True and MT.OPT_MAP, "reagent vendors on the map: an option, on by default")
for i in range(1, len(own) + 1):
    for j in range(1, len(own[i].spells) + 1):
        S.known[own[i].spells[j]] = None
G.Fire("SPELLS_CHANGED")
ns.RefreshReagentMap()
check(S.mapPins == 0, f"none of its spells known: no vendors on the map ({S.mapPins})")
know(r.spells[1])
G.Fire("SPELLS_CHANGED")
vendors = ns.REAGENT_VENDORS


def expected(side):
    n = 0
    for _, v in vendors.items():
        sells = any(v["items"][k] == r.item for k in range(1, len(v["items"]) + 1))
        if sells and v.side in (side, "B"):
            n += 1
    return n


S.faction = "Alliance"
ns.RefreshReagentMap()
check(S.mapPins == expected("A") and S.mapPins > 0, f"its spell known: the Alliance vendors of {r.item} ({S.mapPins})")
pin = S.lastPin
check(pin["items"][1] == r.item, "the pin is that reagent")
S.faction = "Horde"
ns.RefreshReagentMap()
check(S.mapPins == expected("H") and S.mapPins > 0, f"a Horde character: the Horde ones ({S.mapPins})")
S.faction = None
db.reagents.map = False
ns.RefreshReagentMap()
check(S.mapPins == 0, "turned off: none")
db.reagents.map = True
S["class"] = "HUNTER"
ns.RefreshReagentMap()
check(S.mapPins == 0, "another class: this addon draws none")
S["class"] = me
S.known[1225503] = True
G.Fire("SPELLS_CHANGED")
ns.RefreshReagentMap()
check(S.mapPins == 0, "with Reagent Economy: none")
S.known[1225503] = None
know(r.spells[1], on=False)
G.Fire("SPELLS_CHANGED")
lua.execute("LibStub = nil")

# ---------------------------------------------------------------- The tracking reminder, left to FarmGod (shared file)
# (ClassGods/test_gather_block.py: the same block in every ...God harness)
lua.execute('''
G.gatherSaved = { minimap = C_Minimap, know = IsPlayerSpell, inside = IsInInstance, taxi = UnitOnTaxi, blocked = false }
C_Minimap = { GetNumTrackingTypes = function() return 1 end,
  GetTrackingInfo = function(i) return { name = "Find Herbs", spellID = 2383, active = false } end }
IsPlayerSpell = function(id) return id == 2383 end
IsInInstance = function() return false, "none" end
UnitOnTaxi = function() return false end
''')
gather_db = ns.db.gather
gather_was = gather_db.enabled
gather_db.enabled = True
gather_blocked = ns.GatherBlocked
ns.GatherBlocked = None
check(ns.GatherReminder() is not None, "Find Herbs off out in the world: the tracking reminder")
lua.execute("FarmGod_ShowsGather = function() return true end")
check(ns.GatherReminder() is None, "FarmGod shows that reminder itself: this addon leaves it, never two")
lua.execute("FarmGod_ShowsGather = function() return false end")
check(ns.GatherReminder() is not None, "FarmGod's turned off: the reminder is back here")
lua.execute('''
FarmGod_ShowsGather = nil
C_Minimap, IsPlayerSpell, IsInInstance, UnitOnTaxi = G.gatherSaved.minimap, G.gatherSaved.know, G.gatherSaved.inside, G.gatherSaved.taxi
''')
ns.GatherBlocked = gather_blocked
gather_db.enabled = gather_was

# ---------------------------------------------------------------- Missing buffs your group can give (shared file)
# (ClassGods/test_groupneeds_block.py: the same block in every ...God harness)
me = {"HunterGod": "HUNTER", "MageGod": "MAGE", "WarriorGod": "WARRIOR", "PaladinGod": "PALADIN", "RogueGod": "ROGUE",
      "PriestGod": "PRIEST", "ShamanGod": "SHAMAN", "WarlockGod": "WARLOCK", "DruidGod": "DRUID"}[Path(ADDON).resolve().name]
party = [c if c != me else "WARRIOR" for c in ("MAGE", "PRIEST", "DRUID", "PALADIN")]
lua.execute('''
local saved = { IsInInstance = IsInInstance, IsInGroup = IsInGroup, IsInRaid = IsInRaid, UnitExists = UnitExists,
  UnitIsUnit = UnitIsUnit, UnitClass = UnitClass, aura = C_UnitAuras.GetAuraDataByIndex, SendChatMessage = SendChatMessage,
  UnitIsDeadOrGhost = UnitIsDeadOrGhost, InCombatLockdown = InCombatLockdown, name = C_Spell.GetSpellName }
G.needs = { party = {}, buffs = {}, inside = false, sent = {} }
IsInInstance = function() return G.needs.inside, G.needs.inside and "party" or "none" end
IsInGroup = function() return #G.needs.party > 0 end
IsInRaid = function() return false end
UnitExists = function(u) local i = type(u) == "string" and u:match("^party(%d)$") if i then return G.needs.party[tonumber(i)] ~= nil end return saved.UnitExists(u) end
UnitIsUnit = function(a, b) return a == b end
UnitClass = function(u)
  if u == "player" then return "X", G.needs.class end
  local i = type(u) == "string" and u:match("^party(%d)$")
  if i then return "X", G.needs.party[tonumber(i)] end
  return saved.UnitClass(u)
end
C_UnitAuras.GetAuraDataByIndex = function(u, i, f)
  if u ~= "player" then return saved.aura(u, i, f) end
  local n = G.needs.buffs[i]
  if n then return { name = n } end
end
C_Spell.GetSpellName = function(id) return saved.name(id) or ("spell " .. id) end
SendChatMessage = function(msg, channel) table.insert(G.needs.sent, msg .. "|" .. channel) end
UnitIsDeadOrGhost = function() return false end
InCombatLockdown = function() return G.needs.combat end
function G.RestoreNeeds()
  IsInInstance, IsInGroup, IsInRaid, UnitExists = saved.IsInInstance, saved.IsInGroup, saved.IsInRaid, saved.UnitExists
  UnitIsUnit, UnitClass, C_UnitAuras.GetAuraDataByIndex = saved.UnitIsUnit, saved.UnitClass, saved.aura
  SendChatMessage, UnitIsDeadOrGhost, InCombatLockdown, C_Spell.GetSpellName = saved.SendChatMessage, saved.UnitIsDeadOrGhost, saved.InCombatLockdown, saved.name
end
''')
N = S.needs
N["class"] = me
NT = ns.GROUP_NEEDS_TEXT
check(db.groupNeeds.enabled is True and NT.OPT and NT.OPT_ANYWHERE, "the missing buffs row: an option, on by default")
st = ns.GroupNeedsState()
gbar = st.bar


def shown():
    ns.UpdateGroupNeeds()
    bs = st.buttons
    return [bs[i].entry.key for i in range(1, len(bs) + 1) if bs[i].shown] if gbar.shown else []


def name_of(i):
    return G.C_Spell.GetSpellName(i)


want = [k for k, c in (("intellect", "MAGE"), ("fortitude", "PRIEST"), ("mark", "DRUID"), ("blessing", "PALADIN"))
        if c in party and c != me and not (k == "intellect" and me in ("WARRIOR", "ROGUE"))]
N.party = lua.table(*party)
check(shown() == [], "in a group, out in the world: nothing")
N.inside = True
check(shown() == want, f"in a dungeon with {party}: what they can give you ({shown()})")
N.buffs = lua.table(name_of(21562))
check("fortitude" not in shown(), "Prayer of Fortitude on you: Fortitude isn't missing")
N.buffs = lua.table()
first = [b for b in (st.buttons[i] for i in range(1, len(st.buttons) + 1)) if b.shown and b.entry.key != "blessing"][0]
first.scripts.OnClick(first)
check(list(N.sent.values()) == [NT.ASK % first.entry.name + "|PARTY"], f"a click asks for it in the party chat: {list(N.sent.values())}")
first.scripts.OnClick(first)
check(len(N.sent) == 1, "a second click right away: not asked again")
S.now = S.now + 11
first.scripts.OnClick(first)
check(len(N.sent) == 2, "after a while: asked again")
if "blessing" in want:
    pal = [b for b in (st.buttons[i] for i in range(1, len(st.buttons) + 1)) if b.shown and b.entry.key == "blessing"][0]
    pal.scripts.OnClick(pal)
    check(st.menu.shown, "the blessing: a click opens the blessings")
    kings = st.menu.rows[3]
    kings.scripts.OnClick(kings)
    check(not st.menu.shown and db.groupNeeds.blessing == "kings" and list(N.sent.values())[-1] == NT.ASK % name_of(20217) + "|PARTY",
          f"picking Kings asks for it and remembers it: {list(N.sent.values())[-1]}")
    N.buffs = lua.table(name_of(25898))
    check("blessing" not in shown(), "Greater Blessing of Kings on you, one paladin: no blessing missing")
    N.buffs = lua.table()
    db.groupNeeds.blessing = "wisdom"
N.combat = True
check(shown() == [], "in a fight: nothing")
N.combat = None
db.groupNeeds.enabled = False
check(shown() == [], "turned off: nothing")
db.groupNeeds.enabled = True
N.inside = False
db.groupNeeds.anywhere = True
check(shown() == want, "with 'also outside': out in the world too")
db.groupNeeds.anywhere = False
N.inside = True
N["class"] = "HUNTER" if me != "HUNTER" else "MAGE"
check(shown() == [], "another class's character: this addon draws nothing")
N["class"] = me
N.party = lua.table()
check(shown() == [], "alone: nothing")
S.RestoreNeeds()
ns.UpdateGroupNeeds()

check(not blocked, f"nothing secure touched in a fight (the game blocks it): {blocked}")
leaks = sorted(set(G.LEAKS.values()))
check(not leaks, f"no globals left behind: {leaks}")

print("FAILURES:" if fails else f"All good ({LOCALE}).", fails if fails else "")
sys.exit(1 if fails else 0)
