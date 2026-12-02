local _, addon = ...

local spells = {}
addon.Spells = spells

local byID, byName, options, resolution = {}, {}, {}, {}

local function SpellLabel(name, subtext, ambiguousName)
    if not subtext or subtext == "" then
        return name
    end
    -- This localized format is only for display. Keep subtexts that don't
    -- exactly match it, since they may identify a distinct variant.
    local digits = subtext:match("%d+")
    local rankFormat = TRADESKILL_RANK_HEADER or (RANK and RANK .. " %d")
    if not ambiguousName and digits and rankFormat
        and rankFormat:gsub("%%1%$d", "%%d"):gsub("%%d", digits) == subtext
    then
        return name
    end
    return name .. " (" .. subtext .. ")"
end

local function Index(index, key, entry)
    if key and key ~= "" then
        local previous = index[key]
        if previous == nil or previous == entry then
            index[key] = entry
        else
            index[key] = false -- multiple distinct active spells
        end
    end
end

function spells.Refresh()
    byID, byName, options, resolution = {}, {}, {}, {}
    local byActiveID = {}
    local book = C_SpellBook
    local bank = Enum.SpellBookSpellBank.Player
    for i = 1, book.GetNumSpellBookSkillLines() do
        local line = book.GetSpellBookSkillLineInfo(i)
        if line and not line.offSpecID then
            for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                local item = book.GetSpellBookItemInfo(slot, bank)
                if item and item.itemType == Enum.SpellBookItemType.Spell and not item.isOffSpec
                    and item.spellID and book.IsSpellBookItemLowRank(slot, bank) == false
                then
                    local id, actionID = item.spellID, item.actionID
                    local entry = byActiveID[id]
                    if not entry then
                        entry = {id = id, actionID = actionID}
                        byActiveID[id] = entry
                    end

                    local hasRange = not item.isPassive and book.SpellBookItemHasRange(slot, bank)
                    local activeName = item.name
                    if id ~= actionID or not activeName or activeName == "" then
                        activeName = C_Spell.GetSpellName(id) or item.name
                    end
                    if not entry.name or (hasRange and not entry.hasRange) then
                        if activeName and activeName ~= "" then
                            local subtext = item.subName
                            if id ~= actionID then
                                subtext = C_Spell.GetSpellSubtext(id) or subtext
                            end
                            entry.name, entry.subtext = activeName, subtext
                            entry.icon = id ~= actionID and C_Spell.GetSpellTexture(id) or item.iconID
                            entry.actionID = actionID
                        end
                    end
                    entry.hasRange = entry.hasRange or hasRange

                    Index(byID, id, entry)
                    Index(byID, actionID, entry)
                    Index(byName, item.name, entry)
                    Index(byName, activeName, entry)
                    if actionID and id ~= actionID then
                        Index(byName, C_Spell.GetSpellName(actionID), entry)
                    end
                end
            end
        end
    end

    for id, entry in pairs(byActiveID) do
        if entry.name then
            entry.label = SpellLabel(entry.name, entry.subtext, byName[entry.name] == false)
        end
        if entry.hasRange and entry.label then
            -- Prefer the base action for a new rule so it can follow an
            -- explicit override even when the override has a different name.
            if byID[entry.actionID] == entry then
                entry.anchorID = entry.actionID
            elseif byID[id] == entry then
                entry.anchorID = id
            end
            if entry.anchorID then
                options[#options + 1] = entry
            end
        end
    end
    table.sort(options, function(a, b)
        if a.label == b.label then
            return a.id < b.id -- stable picker order, not rank selection
        end
        return a.label < b.label
    end)
end

function spells.Resolve(spellID)
    local entry = resolution[spellID]
    if entry == nil then
        entry = byID[spellID]
        if entry == nil then
            local name = C_Spell.GetSpellName(spellID)
            if name and name ~= "" then
                local nativeID = C_Spell.GetSpellIDForSpellIdentifier(name)
                local candidate = byID[nativeID]
                if candidate and candidate == byName[name] then
                    entry = candidate
                end
            end
        end
        -- An ambiguous or non-ranged exact identity must not fall through
        -- to another spell that happens to have the same name.
        entry = (entry and entry.hasRange and entry) or false
        resolution[spellID] = entry
    end
    if entry then
        return entry.id, entry
    end
end

function spells.GetOptions()
    return options
end

function spells.CanAdd(rules, option)
    if byID[option.anchorID] ~= option then
        return false -- The displayed entry belongs to an outdated snapshot.
    end
    for _, rule in ipairs(rules) do
        if rule.spellID == option.anchorID or spells.Resolve(rule.spellID) == option.id then
            return false
        end
    end
    return true
end

function spells.GetRuleDisplay(spellID)
    local resolvedID, entry = spells.Resolve(spellID)
    local label = entry and entry.label
    if not label then
        local name = C_Spell.GetSpellName(spellID)
        label = name and name ~= "" and SpellLabel(name, C_Spell.GetSpellSubtext(spellID), byName[name] == false)
            or ("Spell ID " .. spellID)
    end
    local icon = entry and entry.icon
    return label, icon or C_Spell.GetSpellTexture(resolvedID or spellID), resolvedID
end
