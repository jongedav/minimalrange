local _, addon = ...

addon.UPDATE_INTERVAL = 0.25
addon.DEFAULT_ENABLED = true

local defaults = {
    hostileDisplayMode = "target",
    friendlyDisplayMode = "target",
    includeUntargetedNeutrals = true,
    shape = "rectangle",
    width = 6,
    height = 14,
    anchor = "right",
    offsetX = 6,
    offsetY = 0,
    opacity = 100,
    showBorder = false,
    borderColor = {0, 0, 0},
    borderWidth = 1,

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
    local accountDB = MinimalRangeDB
    local characterDB = MinimalRangeCharacterDB

    local displayMode = accountDB.displayMode
    if displayMode ~= nil then
        if accountDB.hostileDisplayMode == nil then
            accountDB.hostileDisplayMode = displayMode
        end
        if accountDB.friendlyDisplayMode == nil then
            accountDB.friendlyDisplayMode = displayMode == "untargeted" and "disabled" or "target"
        end
        accountDB.displayMode = nil
    end

    -- Only the first character loaded can claim the old account-wide rules.
    -- Keep the original fields untouched as a backup, including empty lists.
    if not accountDB.characterSettingsMigrated then
        if characterDB == nil then
            characterDB = {enabled = accountDB.enabled}
            if accountDB.spellRules ~= nil then
                characterDB.spellRules = CopyTable(accountDB.spellRules)
            elseif accountDB.spellID ~= nil then
                characterDB.spellRules = {addon.NewSpellRule(accountDB.spellID, accountDB.inRangeColor)}
            end
        end
        accountDB.characterSettingsMigrated = true
    end

    for key, value in pairs(defaults) do
        if accountDB[key] == nil then
            accountDB[key] = type(value) == "table" and CopyTable(value) or value
        end
    end

    characterDB = characterDB or {}
    if characterDB.enabled == nil then
        characterDB.enabled = addon.DEFAULT_ENABLED
    end
    characterDB.spellRules = characterDB.spellRules or {}
    characterDB.rememberedSpellColors = characterDB.rememberedSpellColors or {}

    for _, rule in ipairs(characterDB.spellRules) do
        if rule.combat == nil then
            rule.combat = "always"
        end
    end

    MinimalRangeCharacterDB = characterDB
    return accountDB, characterDB
end
