local _, addon = ...

function addon.GetRangeColor(unit, rules, outOfRangeColor)
    local anyOutOfRange = false

    for i = 1, #rules do
        local rule = rules[i]
        if rule.enabled then
            local inRange = C_Spell.IsSpellInRange(rule.spellID, unit)
            if not issecretvalue or not issecretvalue(inRange) then
                if inRange == true then
                    return rule.color
                elseif inRange == false then
                    anyOutOfRange = true
                end
            end
        end
    end

    if anyOutOfRange then
        return outOfRangeColor
    end
end
