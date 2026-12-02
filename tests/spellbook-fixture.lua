local book = {
    items = {},
    names = {},
    ranks = {},
    nativeIDs = {},
    enumerations = 0,
    nameCalls = 0,
    nativeCalls = 0,
}

Enum = {
    SpellBookSpellBank = {Player = 0, Pet = 1},
    SpellBookItemType = {Spell = 1, FutureSpell = 2, PetAction = 3},
}
TRADESKILL_RANK_HEADER = "Rang %d"

local function Item(slot, bank)
    assert(bank == Enum.SpellBookSpellBank.Player, "enumeration must use the player bank")
    return book.items[slot]
end

C_SpellBook = {
    GetNumSpellBookSkillLines = function()
        book.enumerations = book.enumerations + 1
        return book.lines and #book.lines or 1
    end,
    GetSpellBookSkillLineInfo = function(index)
        if book.lines then
            return book.lines[index]
        end
        return {itemIndexOffset = 0, numSpellBookItems = #book.items}
    end,
    GetSpellBookItemInfo = Item,
    IsSpellBookItemLowRank = function(slot, bank) return Item(slot, bank).lowRank end,
    SpellBookItemHasRange = function(slot, bank) return Item(slot, bank).hasRange end,
    IsSpellKnown = function() return false end, -- active overrides need not be independently known
}
C_Spell = {
    GetSpellName = function(id)
        book.nameCalls = book.nameCalls + 1
        return book.names[id]
    end,
    GetSpellIDForSpellIdentifier = function(identifier)
        book.nativeCalls = book.nativeCalls + 1
        assert(not identifier:find("%("), "rank-qualified lookup")
        return book.nativeIDs[identifier]
    end,
    GetSpellSubtext = function(id) return book.ranks[id] end,
    GetSpellTexture = function(id) return id + 10000 end,
}

function book.Spell(id, name, subtext)
    book.names[id], book.ranks[id] = name, subtext
    return {
        spellID = id,
        actionID = id,
        itemType = Enum.SpellBookItemType.Spell,
        name = name,
        subName = subtext,
        iconID = C_Spell.GetSpellTexture(id),
        lowRank = false,
        hasRange = true,
    }
end

function book.Equal(actual, expected, message)
    assert(actual == expected, ("%s: expected %s, got %s"):format(message, tostring(expected), tostring(actual)))
end

return book
