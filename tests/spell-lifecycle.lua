local book = dofile("tests/spellbook-fixture.lua")
local equal, spell = book.Equal, book.Spell
local addon = {}
local function Load(path)
    assert(loadfile(path))("MinimalRange", addon)
end

local function Noop() end
function CopyTable(tbl)
    local copy = {}
    for k, v in pairs(tbl) do
        copy[k] = type(v) == "table" and CopyTable(v) or v
    end
    return copy
end
function wipe(tbl)
    for k in pairs(tbl) do tbl[k] = nil end
end

-- Only state and behaviors used by the editor and event dispatch are modeled.
local frameMethods = {}
local frames = {}
function CreateFrame(kind, _, parent, template)
    local frame = setmetatable({
        kind = kind, parent = parent, template = template, scripts = {}, events = {}, shown = true,
    }, {__index = frameMethods})
    frames[#frames + 1] = frame
    return frame
end
for method in ([[
    SetPoint SetSize SetHeight SetWidth SetScrollChild EnableMouseWheel SetPanExtent SetJustifyH
    SetNormalAtlas SetPushedAtlas SetDisabledAtlas SetHighlightAtlas SetWordWrap SetMaxLines
    EnableMouseMotion SetAllPoints SetFrameLevel UpdateScrollChildRect Update
]]):gmatch("%S+") do
    frameMethods[method] = Noop
end
for method, field in pairs({
    Text = "text", VerticalScroll = "scroll", Texture = "texture", Alpha = "alpha",
    Desaturated = "desaturated", Checked = "checked", Enabled = "enabled",
}) do
    frameMethods["Set" .. method] = function(self, value) self[field] = value end
end
function frameMethods:GetWidth() return 450 end
function frameMethods:GetFrameLevel() return 1 end
function frameMethods:GetVerticalScroll() return self.scroll or 0 end
function frameMethods:GetChecked() return self.checked end
function frameMethods:SetColorTexture(...) self.color = {...} end
function frameMethods:CreateFontString() return CreateFrame("FontString", nil, self) end
function frameMethods:CreateTexture() return CreateFrame("Texture", nil, self) end
function frameMethods:SetScript(event, handler) self.scripts[event] = handler end
function frameMethods:RegisterEvent(event) self.events[event] = true end
function frameMethods:UnregisterEvent(event) self.events[event] = nil end
function frameMethods:IsVisible()
    return self.shown and (not self.parent or self.parent:IsVisible())
end
function frameMethods:SetShown(shown)
    local wasVisible = self:IsVisible()
    self.shown = shown
    if not wasVisible and self:IsVisible() and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function frameMethods:Show() self:SetShown(true) end
function frameMethods:Hide() self:SetShown(false) end
function frameMethods:SetupMenu(callback)
    self.radios = {}
    callback(self, {CreateRadio = function(_, _, _, select, value) self.radios[value] = select end})
end
local function Find(predicate)
    for _, frame in ipairs(frames) do
        if frame:IsVisible() and predicate(frame) then return frame end
    end
end
local function Text(text, parent)
    return Find(function(frame) return frame.text == text and (not parent or frame.parent == parent) end)
end
local function Click(button)
    assert(button, "button missing")
    button.scripts.OnClick(button)
end

ScrollUtil = {InitScrollFrameWithScrollBar = Noop}
SlashCmdList = {}
ColorPickerFrame = {
    SetupColorPickerAndShow = function(self, callbacks) self.callbacks = callbacks end,
    GetColorRGB = function() return 0.1, 0.2, 0.3 end,
}
GameTooltip = {
    SetOwner = Noop,
    SetText = function(self, text) self.text = text end,
    Show = Noop,
}

local editor, registrations
local callbacks = {}
EventRegistry = {
    RegisterCallback = function(_, event, handler) callbacks[event] = handler end,
}
function CreateColor() return {GenerateHexColor = function() return "ff444444" end} end
Settings = {
    RegisterVerticalLayoutCategory = function() return {} end,
    RegisterVerticalLayoutSubcategory = function()
        return {}, {AddInitializer = function(_, data) editor = data.content end}
    end,
    CreateElementInitializer = function(_, data) return data end,
    RegisterAddOnCategory = Noop,
    RegisterAddOnSetting = function(_, key)
        registrations = registrations + 1
        error("Unexpected native setting: " .. key)
    end,
    RegisterProxySetting = function() return {} end,
    CreateColorSwatch = Noop,
}
registrations = 0

local combat = false
function UnitAffectingCombat() return combat end
local ticker, tickerStarts = nil, 0
C_Timer = {
    NewTicker = function(interval, tick)
        equal(interval, 0.25, "T32 polling interval")
        tickerStarts = tickerStarts + 1
        ticker = {tick = tick, Cancel = function() ticker = nil end}
        return ticker
    end,
}
local plate, indicator, color = {}, nil, nil
addon.Nameplates = {
    active = {nameplate1 = plate},
    Sync = Noop,
    GetPlate = function() return plate end,
    GetUnit = function() return "nameplate1" end,
    GetEventUnit = function() return "nameplate1" end,
    IsLivingUnit = function() return true end,
    GetRelationship = function() return "hostile" end,
    Add = function() return "nameplate1" end,
    Remove = function() addon.Nameplates.active.nameplate1 = nil end,
}
addon.Display = {
    Acquire = function(_, target)
        indicator = {plate = target}
        return indicator
    end,
    Release = function()
        indicator, color = nil, nil
    end,
    SetColor = function(_, value) color = value end,
}
local rangeCalls, ranges = {}, {}
local secret = {}
function issecretvalue(value) return value == secret end
function C_Spell.IsSpellInRange(id, unit)
    equal(type(id), "number", "native range call receives a numerical ID")
    equal(unit, "target", "native range call uses the target token")
    rangeCalls[#rangeCalls + 1] = id
    return ranges[id]
end

Load("Config.lua")
Load("Spells.lua")
Load("Range.lua")
Load("Settings/Settings.lua")
Load("Settings/SpellRules.lua")
addon.Settings.RegisterAppearance = function() return Noop end
addon.Settings.RegisterGeneral = Noop
addon.Settings.RegisterChangelog = Noop
Load("Core.lua")
local events = frames[1]
local function Fire(event, arg)
    assert(events.events[event], "event not registered: " .. event)
    wipe(rangeCalls)
    events.scripts.OnEvent(events, event, arg)
end

local shock1, shock2 = spell(8042, "Earth Shock", "Rang 1"), spell(8044, "Earth Shock", "Rang 2")
local talent, rend = spell(301, "Talent"), spell(772, "Rend", "Rang 1")
local spare = {}
for i = 1, 10 do spare[i] = spell(9000 + i, ("Z Spell %02d"):format(i)) end
local function SetBook(...)
    book.items = {...}
    for _, item in ipairs(spare) do book.items[#book.items + 1] = item end
end
spell(500, "Unavailable")
local first = {spellID = 8042, color = {1, 0, 0}, enabled = true, combat = "in_combat"}
local second = {spellID = 8044, color = {0, 0, 1}, enabled = true, combat = "out_of_combat"}
local unavailable = {spellID = 500, color = {0, 1, 0}, enabled = true, combat = "always"}
local disabled = {spellID = 301, color = {1, 1, 0}, enabled = false, combat = "always"}
local rules = {first, second, unavailable, disabled}
MinimalRangeDB = {highestSpellRankOnly = false, characterSettingsMigrated = true}
MinimalRangeCharacterDB = {enabled = true, spellRules = rules}
book.items = {} -- incomplete on ADDON_LOADED
Fire("ADDON_LOADED", "MinimalRange")
equal(book.enumerations, 1, "T19 initialize spellbook once")
equal(MinimalRangeCharacterDB.spellRules, rules, "T16 editor retains v0.1.0 rule array")
equal(MinimalRangeDB.highestSpellRankOnly, false, "T16 obsolete saved value remains untouched")
equal(addon.defaults.highestSpellRankOnly, nil, "T26 no rank setting default")
equal(registrations, 0, "T26 no native rank checkbox registration")
equal(indicator, nil, "T25 incomplete spellbook has no indicators")

SetBook(shock1, talent, rend)
ranges[8042], ranges[8044], ranges[500] = true, true, false
combat = true
Fire("PLAYER_ENTERING_WORLD")
equal(book.enumerations, 2, "T20 world entry re-enumerates")
equal(rangeCalls[1], 8042, "T20 world entry resolves first learned rank")
equal(#rangeCalls, 1, "T30 unresolved and disabled rules never reach evaluator")
equal(color, first.color, "T14 in-combat rule eligible")

editor:Show()
local unavailableLabel = Text("Unavailable")
equal(unavailableLabel.alpha, 0.55, "T24 unavailable rule is subdued")
equal(unavailableLabel.parent.icon.desaturated, true, "T24 unavailable icon is subdued")
equal(unavailableLabel.parent.enabled.checked, true, "T24 unavailable rule remains enabled")
Find(function(frame)
    return frame.parent == unavailableLabel.parent and frame.scripts.OnEnter and frame.kind == "Frame"
end).scripts.OnEnter(unavailableLabel.parent)
assert(GameTooltip.text:find("Currently unavailable", 1, true), "T24 unavailable rule tooltip")
unavailableLabel.parent.combat.radios.in_combat("in_combat")
equal(unavailable.combat, "in_combat", "T24 unavailable rule is editable")

Click(Text("Add Spell"))
local scroll = Find(function(frame) return frame.kind == "ScrollFrame" end)
scroll:SetVerticalScroll(40)
assert(Text("Done") and Text("Rend"), "picker begins with Rend")
equal(Text("Highest known rank only"), nil, "T26 no rank checkbox label")
shock1.lowRank, book.nativeIDs["Earth Shock"] = true, 8044
SetBook(shock1, shock2, talent)
Fire("SPELLS_CHANGED")
equal(book.enumerations, 3, "T19 spells change re-enumerates")
equal(rangeCalls[1], 8044, "T04/T19 rank upgrade reconciles immediately")
equal(color, first.color, "T15 unchanged color after rank upgrade")
equal(Text("Rend"), nil, "T22 picker removes unavailable entries")
assert(Text("Done") and Text("Z Spell 01"), "T22 picker stays open with refreshed options")
equal(scroll:GetVerticalScroll(), 40, "T22 picker retains scroll when possible")
equal(rules[1], first, "T13 first legacy duplicate preserved")
equal(rules[2], second, "T13 second legacy duplicate preserved")
equal(first.spellID, 8042, "T15 original anchor preserved")
equal(second.spellID, 8044, "T15 second anchor preserved")
equal(first.enabled, true, "T15 enabled preference preserved")
equal(second.combat, "out_of_combat", "T15 combat preference preserved")

Fire("PLAYER_REGEN_ENABLED")
equal(color, second.color, "T14 out-of-combat legacy rule is used")
equal(book.enumerations, 3, "T21 combat rebuilds without enumeration")
Click(Text("Done"))
local shockLabel = Text("Earth Shock")
equal(shockLabel.parent.icon.texture, shock2.iconID, "configured rule uses current rank icon")
local secondShockLabel = Find(function(frame) return frame.text == "Earth Shock" and frame ~= shockLabel end)
local colorButton = Text("", secondShockLabel.parent)
Click(colorButton)
ColorPickerFrame.callbacks.swatchFunc()
equal(color, second.color, "T18 replacement color is used immediately")
equal(color[1], 0.1, "T18 new color")
ColorPickerFrame.callbacks.cancelFunc()
equal(color, second.color, "T18 cancellation points at restored color")
equal(color[3], 1, "T18 original color restored")
equal(secondShockLabel.parent.swatch.color[3], 1, "T18 swatch restored")

-- Test priority, unknown results and out-of-range behavior through real Range.lua.
secondShockLabel.parent.combat.radios.always("always")
shockLabel.parent.combat.radios.always("always")
equal(color, first.color, "T27 first in-range rule wins when both are eligible")
Fire("PLAYER_TARGET_CHANGED")
equal(#rangeCalls, 1, "T27 range evaluation stops after first match")
equal(book.enumerations, 3, "rule edits never enumerate spellbook")
ranges[8044] = false
Fire("PLAYER_TARGET_CHANGED")
equal(color, MinimalRangeDB.outOfRangeColor, "T28 false result uses fallback")
ranges[8044] = nil
Fire("UNIT_FLAGS", "nameplate1")
equal(color, nil, "T29 nil result hides indicator")
ranges[8044] = secret
ticker.tick()
equal(color, nil, "T29 secret result hides indicator")
local names, lookups = book.nameCalls, book.nativeCalls
for _ = 1, 3 do ticker.tick() end
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
Fire("UNIT_HEALTH", "nameplate1")
equal(book.enumerations, 3, "T31 target, health, nameplate and polling do not scan spellbook")
equal(book.nameCalls, names, "T31 no spell names on polling or unit events")
equal(book.nativeCalls, lookups, "T31 no native identifier resolution on polling or unit events")
equal(tickerStarts, 1, "T32 only one repeating ticker")

-- Stale and duplicate callbacks must revalidate even before an editor repaint.
Click(Text("Add Spell"))
local stale = Text("Add", Text("Z Spell 01").parent)
editor:Hide()
table.remove(spare, 1)
SetBook(talent, rend)
Fire("SPELLS_CHANGED")
Click(stale)
equal(#rules, 4, "T23 stale Add callback cannot save removed spell")
equal(ticker, nil, "T25 only disabled or unresolved rules stops polling")
equal(indicator, nil, "T25 existing indicator released")
editor:Show()
assert(Text("Earth Shock").alpha < 1, "T24 unlearned rank stays in rule editor")
Click(Text("Add Spell"))
local add = Text("Add", Text("Rend").parent)
rules[5] = addon.NewSpellRule(772)
Click(add)
equal(#rules, 5, "T23 duplicate Add callback revalidates")
equal(Text("Rend"), nil, "T23 stale duplicate filtered on repaint")
Click(Text("Add", Text("Z Spell 02").parent))
equal(rules[6].spellID, 9002, "valid Add callback saves ability anchor")
Click(Text("Done"))

SetBook(shock2, talent, rend)
ranges[8044] = true
Fire("SPELLS_CHANGED")
equal(color, first.color, "T06 relearning restores runtime rule")
equal(Text("Earth Shock").alpha, 1, "T24 relearning refreshes open rule list")
callbacks["Settings.Defaulted"]()
equal(MinimalRangeCharacterDB.spellRules, rules, "T17 reset clears rules in place")
equal(#rules, 0, "T17 reset clears legacy duplicates")
equal(indicator, nil, "T17 reset releases indicator")
equal(ticker, nil, "T17 reset cancels polling")

-- Account-to-character migration is still compatible with older configurations.
MinimalRangeDB = {displayMode = "untargeted", spellRules = {first}, enabled = false}
MinimalRangeCharacterDB = nil
local account, character = addon.InitializeDB()
equal(account.spellRules[1], first, "T16 migration preserves account backup")
equal(character.spellRules[1].spellID, 8042, "T16 migration preserves anchor ID")
equal(character.spellRules[1].combat, "always", "T16 migration preserves combat condition")
equal(character.enabled, false, "T16 migration preserves enabled preference")
equal(account.friendlyDisplayMode, "disabled", "T16 legacy display mode migration")
print("Spell lifecycle, settings and range tests passed")
