local book = dofile("tests/spellbook-fixture.lua")
local equal, spell = book.Equal, book.Spell
local addon = {}
assert(loadfile("Spells.lua"))("MinimalRange", addon)
local spells = addon.Spells

-- T01–T03: Replacement ranks, independently learned ranks, and unranked spells.
local rend1, rend3 = spell(772, "Rend", "Rang 1"), spell(6547, "Rend", "Rang 3")
local shock1, shock2 = spell(8042, "Earth Shock", "Rang 1"), spell(8044, "Earth Shock", "Rang 2")
local talent = spell(100, "Talent", "Variant 2")
shock1.lowRank = true
book.items = {rend3, shock1, shock2, shock2, talent}
book.nativeIDs = {Rend = 6547, ["Earth Shock"] = 8044}
spells.Refresh()
equal(spells.Resolve(772), 6547, "T01 replacement rank")
equal(spells.Resolve(8042), 8044, "T02 learned lower rank")
equal(spells.Resolve(100), 100, "T03 exact unranked spell")
local lookups = book.nativeCalls
equal(spells.Resolve(772), 6547, "cached rank result")
equal(book.nativeCalls, lookups, "rank lookups cached")
local options = spells.GetOptions()
equal(#options, 3, "deduplicate repeated references and omit low ranks")
equal(options[1].label, "Earth Shock", "strip localized rank label")
equal(options[3].label, "Talent (Variant 2)", "retain meaningful numbered subtext")
equal(spells.CanAdd({{spellID = 8042}}, options[1]), false, "T12 duplicate different saved rank")

-- T04–T06: Snapshot changes leave saved IDs untouched, including unavailable spells.
local saved = {spellID = 772}
book.items = {}
spells.Refresh()
equal(spells.Resolve(saved.spellID), nil, "T05 ability unavailable")
equal(spells.CanAdd({}, options[1]), false, "T23 outdated snapshot entry")
book.items = {rend1, shock1, talent}
shock1.lowRank = false
spells.Refresh()
equal(spells.Resolve(8042), 8042, "T02 rank 1 is highest again")
equal(spells.Resolve(saved.spellID), 772, "T06 relearned ability")
book.items = {rend3}
spells.Refresh()
equal(spells.Resolve(saved.spellID), 6547, "T04 upgraded ability")
equal(saved.spellID, 772, "T04 original saved ID")

-- T07–T08: Include non-ranged and passive entries when detecting ambiguity.
local old = spell(200, "Shared")
local ranged = spell(201, "Shared", "Variant A")
local nonRanged = spell(202, "Shared", "Variant B")
local distinctRanged = spell(203, "Shared", "Rang 3")
nonRanged.isPassive = true
book.items = {ranged, nonRanged, distinctRanged}
book.nativeIDs.Shared = ranged.spellID
spells.Refresh()
equal(spells.Resolve(old.spellID), nil, "T07 ambiguous fallback")
equal(spells.Resolve(ranged.spellID), ranged.spellID, "T08 exact takes precedence")
equal(spells.Resolve(nonRanged.spellID), nil, "T08 unsuitable exact entry must not fall through")
equal(#spells.GetOptions(), 2, "distinct ranged spells with same name are selectable")
equal(spells.GetOptions()[1].label, "Shared (Rang 3)", "retain ambiguous descriptor for same-named spells")
equal(spells.CanAdd({{spellID = ranged.spellID}}, spells.GetOptions()[1]), true, "same name isn't a duplicate")
book.items = {ranged, nonRanged}
spells.Refresh()
equal(spells.Resolve(old.spellID), nil, "T07 a non-ranged spell still makes the name ambiguous")

-- T09: Base action and active override are explicit aliases, not rank markers.
local prior = spell(300, "Base")
local base = spell(301, "Base")
local override = spell(302, "Override")
override.actionID = base.spellID
override.name, override.iconID = base.name, base.iconID -- slot can show base metadata
book.items = {override}
for _, nativeID in ipairs({base.spellID, override.spellID}) do
    book.nativeIDs.Base = nativeID
    spells.Refresh()
    equal(spells.Resolve(prior.spellID), override.spellID, "T09 fallback validates explicit alias")
    equal(spells.Resolve(base.spellID), override.spellID, "T09 base action identity")
    equal(spells.Resolve(override.spellID), override.spellID, "T09 active identity")
    equal(spells.GetOptions()[1].anchorID, base.spellID, "new rule anchors the base action")
    local label, icon = spells.GetRuleDisplay(base.spellID)
    equal(label, "Override", "show active override label")
    equal(icon, C_Spell.GetSpellTexture(override.spellID), "show active override icon")
end
book.items = {base}
spells.Refresh()
equal(spells.Resolve(base.spellID), base.spellID, "base anchor works after override ends")

-- T10: Missing records and native IDs not validated by the current spellbook.
local incomplete = spell(660, "")
incomplete.spellID = nil
book.items = {rend3, talent, incomplete}
book.lines = {false, {itemIndexOffset = 0, numSpellBookItems = 4}} -- missing line and slot
book.nativeIDs.Rend = talent.spellID
spells.Refresh()
equal(spells.Resolve(772), nil, "T10 native result has the wrong name")
equal(spells.Resolve(660), nil, "T10 incomplete record")
equal(spells.Resolve(999), nil, "T10 missing spell name")
lookups = book.nameCalls
spells.Resolve(999)
equal(book.nameCalls, lookups, "unresolved results cached")
equal(saved.spellID, 772, "T10 invalid native result does not change saved ID")

-- T11: Exclude unavailable entries before resolution and picker enumeration.
local future, pet, offSpec, offSpecLine = spell(701, "Future"), spell(702, "Pet"),
    spell(703, "Off-spec"), spell(704, "Off-spec line")
future.itemType, pet.itemType = Enum.SpellBookItemType.FutureSpell, Enum.SpellBookItemType.PetAction
offSpec.isOffSpec, shock1.lowRank = true, true
book.items = {shock1, shock2, future, pet, offSpec, offSpecLine}
book.lines = {{itemIndexOffset = 0, numSpellBookItems = 5}, {itemIndexOffset = 5, numSpellBookItems = 1, offSpecID = 1}}
book.nativeIDs["Earth Shock"] = shock1.spellID -- invalid lower-rank native result
spells.Refresh()
equal(spells.Resolve(shock1.spellID), nil, "T11 native result is a lower rank")
for _, item in ipairs({future, pet, offSpec, offSpecLine}) do
    book.nativeIDs[item.name] = item.spellID
    equal(spells.Resolve(item.spellID), nil, "T11 exclude " .. item.name)
end
equal(#spells.GetOptions(), 1, "T11 only the highest available player spell is selectable")
print("Spell resolution tests passed")
