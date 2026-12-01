local ADDON_NAME, addon = ...

local display = addon.Display
local nameplates = addon.Nameplates
local accountDB, characterDB
local inCombat
local eligibleRules = {}
local indicators = {}
local ticker

local function RebuildEligibleRules()
    local count = 0
    for _, rule in ipairs(characterDB.spellRules) do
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
    for _, indicator in pairs(indicators) do
        display.ApplyAppearance(indicator, accountDB)
    end
end

local function ReleaseIndicator(unit)
    local indicator = indicators[unit]
    if indicator then
        display.Release(indicator)
        indicators[unit] = nil
    end
end

local function IsEligible(unit, plate, targetPlate, rangeUnit, isTarget)
    if not nameplates.IsLivingUnit(rangeUnit, plate) then
        return
    end
    local relationship = nameplates.GetRelationship(rangeUnit)
    local mode
    if relationship == "hostile" then
        mode = accountDB.hostileDisplayMode
    elseif relationship == "friendly" then
        mode = accountDB.friendlyDisplayMode
    else
        return
    end
    local matchesMode = mode == "all"
        or (mode == "target" and isTarget)
        or (mode == "untargeted" and nameplates.IsUntargeted(unit, plate, targetPlate))
    return matchesMode and (relationship ~= "hostile" or isTarget
        or accountDB.includeUntargetedNeutrals or nameplates.IsNonNeutral(unit))
end

local ReconcileIndicators
local acquisitionQueued
local function AcquireMissingIndicators()
    acquisitionQueued = false
    ReconcileIndicators(false)
end

local function RefreshUnit(unit, plate, targetPlate, evaluate, polling)
    local isTarget = plate == targetPlate
    local rangeUnit = isTarget and "target" or unit
    if not IsEligible(unit, plate, targetPlate, rangeUnit, isTarget) then
        ReleaseIndicator(unit)
        return
    end

    local indicator = indicators[unit]
    if not indicator then
        if polling then
            -- Apply appearance outside the tick if it discovers a newly eligible plate.
            if not acquisitionQueued then
                acquisitionQueued = true
                C_Timer.After(0, AcquireMissingIndicators)
            end
            return
        end
        indicator = display.Acquire(unit, plate, accountDB)
        indicators[unit] = indicator
        evaluate = true
    end
    if evaluate then
        display.SetColor(indicator, addon.GetRangeColor(rangeUnit, eligibleRules, accountDB.outOfRangeColor))
    end
end

local function UpdateTicker()
    if next(indicators) then
        if not ticker then
            ticker = C_Timer.NewTicker(addon.UPDATE_INTERVAL, function()
                ReconcileIndicators(true, true)
            end)
        end
    elseif ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function CanEvaluate()
    return characterDB.enabled and #eligibleRules > 0
        and (accountDB.hostileDisplayMode ~= "disabled" or accountDB.friendlyDisplayMode ~= "disabled")
end

local function ShowsUntargeted(mode)
    return mode == "all" or mode == "untargeted"
end

ReconcileIndicators = function(evaluate, polling)
    if not CanEvaluate() then
        for unit in pairs(indicators) do
            ReleaseIndicator(unit)
        end
    else
        local targetPlate = nameplates.GetPlate("target")
        local showsUntargeted = ShowsUntargeted(accountDB.hostileDisplayMode)
            or ShowsUntargeted(accountDB.friendlyDisplayMode)
        for unit, indicator in pairs(indicators) do
            if nameplates.active[unit] ~= indicator.plate
                or (not showsUntargeted and indicator.plate ~= targetPlate)
            then
                ReleaseIndicator(unit)
            end
        end

        if not showsUntargeted then
            local unit = nameplates.GetUnit(targetPlate)
            if unit then
                RefreshUnit(unit, targetPlate, targetPlate, evaluate, polling)
            end
        else
            for unit, plate in pairs(nameplates.active) do
                RefreshUnit(unit, plate, targetPlate, evaluate, polling)
            end
        end
    end
    UpdateTicker()
end

local function RefreshIndicators()
    ReconcileIndicators(true)
end

local function OnDisplayModeChanged()
    nameplates.Sync()
    RefreshIndicators()
end

local function OnUnitStateChanged(eventUnit, evaluate)
    if not CanEvaluate() then
        return
    end
    local unit = nameplates.GetEventUnit(eventUnit)
    if unit then
        -- Health events may be frequent. Only evaluate range if the plate just
        -- became eligible; otherwise the ticker handles its range updates.
        RefreshUnit(unit, nameplates.active[unit], nameplates.GetPlate("target"), evaluate)
        UpdateTicker()
    end
end

local function OnRulesChanged()
    RebuildEligibleRules()
    RefreshIndicators()
end

local function SetCombatState(newState)
    if inCombat ~= newState then
        inCombat = newState
        RebuildEligibleRules()
    end
    RefreshIndicators()
end

local function Initialize()
    accountDB, characterDB = addon.InitializeDB()
    inCombat = not not UnitAffectingCombat("player")
    RebuildEligibleRules()
    addon.RegisterSettings(accountDB, characterDB, ApplyAppearance, RefreshIndicators, OnRulesChanged, OnDisplayModeChanged)

    OnDisplayModeChanged()
end

-- Wait until saved variables are loaded
local events = CreateFrame("Frame")

events:RegisterEvent("ADDON_LOADED")

events:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" and arg == ADDON_NAME then
        Initialize()
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        self:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        self:RegisterEvent("UNIT_FLAGS")
        self:RegisterEvent("UNIT_FACTION")
        self:RegisterEvent("UNIT_HEALTH")
    elseif event == "PLAYER_REGEN_DISABLED" then
        SetCombatState(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        SetCombatState(false)
    elseif event == "PLAYER_ENTERING_WORLD" then
        nameplates.Sync()
        SetCombatState(not not UnitAffectingCombat("player"))
    elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
        if event == "NAME_PLATE_UNIT_ADDED" then
            local unit = nameplates.Add(arg)
            if unit then
                -- The client may reuse both the token and the same frame.
                ReleaseIndicator(unit)
            end
        else
            nameplates.Remove(arg)
        end
        ReconcileIndicators(false)
    elseif event == "PLAYER_TARGET_CHANGED" then
        RefreshIndicators()
    elseif event == "UNIT_FACTION" and (not issecretvalue or not issecretvalue(arg)) and arg == "player" then
        RefreshIndicators()
    elseif event == "UNIT_FLAGS" or event == "UNIT_FACTION" or event == "UNIT_HEALTH" then
        OnUnitStateChanged(arg, event ~= "UNIT_HEALTH")
    end
end)
