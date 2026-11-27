local _, addon = ...

addon.UPDATE_INTERVAL = 0.25
addon.DEFAULT_SPELL_ID = 100 -- Charge

local defaults = {
    enabled = true,
    displayMode = "target",
    includeUntargetedNeutrals = true,
    highestSpellRankOnly = true,
    shape = "rectangle",
    width = 6,
    height = 14,
    anchor = "right",
    offsetX = 6,
    offsetY = 0,
    opacity = 100,

    outOfRangeColor = {0.27, 0.27, 0.27},
}

addon.defaults = defaults

function addon.NewSpellRule(spellID, color)
    return {
        spellID = spellID,
        color = color and CopyTable(color) or {1, 1, 1},
        enabled = true,
        combat = "always",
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
        db.spellRules = {addon.NewSpellRule(db.spellID or addon.DEFAULT_SPELL_ID, db.inRangeColor)}
        db.spellID = nil
        db.inRangeColor = nil
    end

    for _, rule in ipairs(db.spellRules) do
        if rule.combat == nil then
            rule.combat = "always"
        end
    end

    return db
end
