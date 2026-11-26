local ADDON_NAME, addon = ...

local display = addon.Display
local db
local inCombat
local eligibleRules = {}

local function RebuildEligibleRules()
    local count = 0
    for _, rule in ipairs(db.spellRules) do
        if rule.enabled and (
            rule.combat == "always"
            or (rule.combat == "in_combat" and inCombat)
            or (rule.combat == "out_of_combat" and not inCombat)
        ) then
            count = count + 1
            eligibleRules[count] = rule
        end
    end
    for i = #eligibleRules, count + 1, -1 do
        eligibleRules[i] = nil
    end
end

local function ApplyAppearance()
    display.ApplyAppearance(db)
end

local function UpdateRange()
    if not db.enabled then
        display.Hide()
        return
    end

    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if not plate then
        display.SetPlate(nil, db)
        display.Hide()
        return
    end

    display.SetPlate(plate, db)

    local color = addon.GetRangeColor("target", eligibleRules, db.outOfRangeColor)
    if color then
        display.Show(color)
    else
        display.Hide()
    end
end

local function OnRulesChanged()
    RebuildEligibleRules()
    UpdateRange()
end

local function SetCombatState(newState)
    if inCombat ~= newState then
        inCombat = newState
        RebuildEligibleRules()
    end
    UpdateRange()
end

local function Initialize()
    db = addon.InitializeDB()
    inCombat = not not UnitAffectingCombat("player")
    RebuildEligibleRules()
    ApplyAppearance()
    addon.RegisterSettings(db, ApplyAppearance, UpdateRange, OnRulesChanged)

    UpdateRange()
    C_Timer.NewTicker(addon.UPDATE_INTERVAL, UpdateRange)
end

-- Wait until saved variables are loaded
local events = CreateFrame("Frame")

events:RegisterEvent("ADDON_LOADED")

events:SetScript("OnEvent", function(self, event, addonName)
    if event == "ADDON_LOADED" and addonName == ADDON_NAME then
        Initialize()
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
    elseif event == "PLAYER_REGEN_DISABLED" then
        SetCombatState(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        SetCombatState(false)
    elseif event == "PLAYER_ENTERING_WORLD" then
        SetCombatState(not not UnitAffectingCombat("player"))
    end
end)
