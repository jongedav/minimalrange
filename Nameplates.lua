local _, addon = ...

local nameplates = {active = {}}
addon.Nameplates = nameplates

local unitsByPlate = {}

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function IsUnitToken(unit)
    return not IsSecret(unit) and type(unit) == "string" and unit:match("^nameplate%d+$") ~= nil
end

local function IsUsablePlate(plate)
    return not IsSecret(plate) and plate ~= nil and not plate:IsForbidden()
end

function nameplates.GetPlate(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if IsUsablePlate(plate) then
        return plate
    end
end

function nameplates.GetUnit(plate)
    return plate and unitsByPlate[plate]
end

function nameplates.Remove(unit)
    if not IsUnitToken(unit) then
        return
    end
    local plate = nameplates.active[unit]
    if plate then
        unitsByPlate[plate] = nil
        nameplates.active[unit] = nil
    end
end

local function Track(unit, plate)
    nameplates.Remove(unit)
    if plate then
        local previousUnit = unitsByPlate[plate]
        if previousUnit then
            nameplates.Remove(previousUnit)
        end
        nameplates.active[unit] = plate
        unitsByPlate[plate] = unit
    end
end

function nameplates.Add(unit)
    if IsUnitToken(unit) then
        Track(unit, nameplates.GetPlate(unit))
        return unit
    end
end

function nameplates.Sync()
    local seen = {}
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        if IsUsablePlate(plate) then
            local unit = plate.GetUnit and plate:GetUnit()
            if not IsUnitToken(unit) then
                unit = unitsByPlate[plate]
            end
            if IsUnitToken(unit) and nameplates.GetPlate(unit) == plate then
                Track(unit, plate)
                seen[unit] = true
            end
        end
    end
    for unit in pairs(nameplates.active) do
        if not seen[unit] then
            nameplates.Remove(unit)
        end
    end
end

function nameplates.GetEventUnit(unit)
    if IsSecret(unit) or type(unit) ~= "string" then
        return
    end
    if nameplates.active[unit] then
        return unit
    end
    if unit == "target" then
        return nameplates.GetUnit(nameplates.GetPlate("target"))
    end
end

function nameplates.IsLivingUnit(unit, plate)
    if nameplates.GetPlate(unit) ~= plate then
        return false
    end
    local exists = UnitExists(unit)
    if IsSecret(exists) or exists ~= true then
        return false
    end
    local dead = UnitIsDeadOrGhost(unit)
    return not IsSecret(dead) and dead == false
end

function nameplates.GetRelationship(unit)
    local attackable = UnitCanAttack("player", unit)
    if IsSecret(attackable) then
        return
    end
    if attackable == true then
        return "hostile"
    elseif attackable == false then
        local friendly = UnitIsFriend("player", unit)
        if not IsSecret(friendly) and friendly == true then
            return "friendly"
        end
    end
end

function nameplates.IsNonNeutral(unit)
    local reaction = UnitReaction(unit, "player")
    return not IsSecret(reaction) and reaction ~= nil and reaction ~= 4
end

function nameplates.IsUntargeted(unit, plate, targetPlate)
    if targetPlate == plate then
        return false
    end

    -- A target can exist without a visible nameplate, and its identity may
    -- be restricted. Only include a plate we know is not the target.
    local hasTarget = UnitExists("target")
    if not IsSecret(hasTarget) and hasTarget == false then
        return true
    end
    local isTarget = UnitIsUnit(unit, "target")
    return not IsSecret(isTarget) and isTarget == false
end
