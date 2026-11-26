local _, addon = ...

addon.UPDATE_INTERVAL = 0.1

local defaults = {
    enabled = true,
    width = 6,
    height = 14,
    offsetX = 6,
    offsetY = 0,

    outOfRangeColor = {0.27, 0.27, 0.27},
}

addon.defaults = defaults

function addon.NewSpellRule(spellID, color)
    return {
        spellID = spellID,
        color = color and CopyTable(color) or {1, 1, 1},
        enabled = true,
    }
end

function addon.InitializeDB()
    MinimalRangeDB = MinimalRangeDB or {}
    local db = MinimalRangeDB

    -- Fill missing settings with defaults
    for key, value in pairs(defaults) do
        if db[key] == nil then
            db[key] = type(value) == "table" and CopyTable(value) or value
        end
    end

    -- An existing empty list is intentional; don't restore a removed rule.
    if db.spellRules == nil then
        db.spellRules = {addon.NewSpellRule(db.spellID or 100, db.inRangeColor)}
        db.spellID = nil
        db.inRangeColor = nil
    end

    return db
end
