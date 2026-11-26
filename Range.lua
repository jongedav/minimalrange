local _, addon = ...

function addon.GetRangeColor(unit, eligibleRules, outOfRangeColor)
    local anyOutOfRange = false

    for i = 1, #eligibleRules do
        local rule = eligibleRules[i]
        local inRange = C_Spell.IsSpellInRange(rule.spellID, unit)
        if not issecretvalue or not issecretvalue(inRange) then
            if inRange == true then
                return rule.color
            elseif inRange == false then
                anyOutOfRange = true
            end
        end
    end

    if anyOutOfRange then
        return outOfRangeColor
    end
end
