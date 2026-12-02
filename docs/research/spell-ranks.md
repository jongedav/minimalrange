# MinimalRange — Spell rank research

**Research date:** 2 December 2026  
**Target:** WoW Forever 1.60.1 (build 71139)  
**Project baseline:** MinimalRange v0.1.0, `a839d5752dd7052d2bb61d8cd81b9d69ca298649`  
**Scope:** R01–R06; gameplay, range exceptions, native APIs, live tests and approved design. R07 implementation and verification are outside this report.

## 1. Conclusion

MinimalRange should track **abilities, not individual spell ranks**. Native name-based spell resolution returned the highest learned rank in both tested progression models: Warrior's automatically replaced Rend and Shaman's independently learned Earth Shock ranks.

```lua
local name = C_Spell.GetSpellName(savedSpellID)
local resolvedID = name and C_Spell.GetSpellIDForSpellIdentifier(name)
```

This is the key research result, not a complete production resolver. Validate the returned ID against the current player spellbook, prefer exact current identities, and reject ambiguous matches. Cache the resolved numerical ID outside the range polling loop. Preserve the original saved ID and the user's preferences.

No practical requirement for manual rank selection was demonstrated. Ranks are not universally interchangeable, however: Mind Vision has different casting ranges between ranks. Always follow the appropriate learned ability rather than assuming an old rank remains usable or equivalent.

## 2. R01 — Gameplay and rank progression

Forever uses separate numerical spell IDs for numbered ranks. Two progression models were observed:

| Model | Example | Lower ranks after upgrade |
|---|---|---|
| Automatic replacement | Warrior: Rend | No longer known in the tested case |
| Independent ranks | Shaman: Earth Shock | Remain known and usable in the tested case |

Downranking may matter for gameplay because ranks can differ in mana cost, cast time, effect strength, threat, overhealing and utility. These differences do not by themselves require rank-specific range indicators. Do not equate spellbook ownership, action-bar upgrades, castability and range-check results.

The class survey identified no need for nine separate rank handlers. Pets, shapeshifting, stances, talents and variants present distinct availability or identity questions, not necessarily different rank systems.

## 3. R02 — Systematic range and targeting survey

The WoWSims Forever spell export was scanned across all 38 class files, grouping records with numbered rank labels by class and English spell name. The export's state file reported build 71139 and the date 2026-12-02.

| Class | Ranked records | Multi-rank name groups | Raw range discrepancies | Effect-target discrepancies |
|---|---:|---:|---:|---:|
| Warrior | 161 | 30 | 0 | 1 |
| Rogue | 210 | 23 | 2 | 4 |
| Hunter | 263 | 44 | 6 | 5 |
| Mage | 239 | 33 | 5 | 8 |
| Warlock | 291 | 62 | 4 | 2 |
| Priest | 331 | 47 | 7 | 10 |
| Paladin | 274 | 47 | 6 | 6 |
| Shaman | 353 | 56 | 5 | 6 |
| Druid | 250 | 41 | 2 | 3 |
| **Total** | **2,372** | **383** | **37** | **45** |

346 of 383 groups (90.3%) had identical reported range fields. The 37 range discrepancies and 45 effect-target discrepancies are raw comparison results, **not counts of confirmed player spell exceptions**. The groups include talents, pets, historical variants, triggered effects and internal records; some overlap. The survey is not an exhaustive audit of every live spell or server-side restriction.

### Important exceptions and edge cases

| Case | Finding | Relevance / treatment |
|---|---|---|
| Priest: Mind Vision | Rank 1 (2096): 100 yd; Rank 2 (10909): 50,000 yd data field (effectively unlimited within applicable world context). | Genuine rank-dependent range; follow highest learned rank. Live unit-range response not tested. |
| Warlock pet: Soothing Kiss | Rank 1 (6360): 5 yd; ranks 2–4 (7813, 11784, 11785): 10 yd. | Genuine pet range progression; pet tracking deferred. |
| Warlock pet: Blood Pact / Consume Shadows | Different raw range fields, but party aura / self-heal respectively. | Not ordinary player-to-target range. |
| Druid: Soothe Animal | All three ranks 40 yd; target caps 40, 55, 70. | Highest rank expands eligible targets; API restriction behavior untested. |
| Priest: Mind Soothe / Mind Control; Warlock: Enslave Demon | Rank-dependent target-level restrictions. | Range and eligibility are separate; no manual rank control justified. |
| Healing or buffing low-level allies | Player report of high-ranked Regrowth failing on a lower-level target. | Possible inverse eligibility restriction; unverified in-game/API. Do not add automatic downranking without evidence. |
| Paladin: Holy Shock | Static records distinguish 20 yd hostile and 40 yd healing components, across ranks. | Use actual castable ID; verify native target-specific behavior. |
| Priest: Penance | Static records include a 36 yd primary cast and 40 yd component records. | Do not infer native friendly/hostile thresholds from component records alone; test if relevant. |
| Shaman: Earth Shock | Standard ranks 1–7 at 20 yd; alternate taunt-bearing sequences at 5 yd share the name and rank labels. | Global name matching is unsafe; live availability of alternate records not established. |
| Mage: Mana Shield, Fire Ward, Frost Ward | Self-targeted and 40 yd friendly-target variants occur in the data. | Same name does not prove same ability; live availability unverified. |
| Mage: Polymorph | Pig/Turtle and other meaningful variants are not ordinary numbered ranks. | Preserve meaningful descriptors; avoid treating all subtext as rank. |
| Ground-targeted AoE | Blizzard, Hurricane, Flamestrike, Rain of Fire, Volley: primary casts and internal effects with very different range fields. | Casting distance is not effect radius. Separate feature investigation. |
| Traps, poisons, seals, shields, totems | Placement/application, aura, triggered damage and proc records may share names. | Select actual player spellbook entries, not secondary effects. |
| Minimum distance and modifiers | Hunter ranged shots, Charge/Intercept; talents such as Arctic Reach and temporary Sniper Shot effects. | Native range evaluation, not static distance calculations. Live modifier behavior untested. |

Other deferred edge cases: pet casting origin, resurrection/dead targets, Druid forms, Warrior stances, talent removal, specialization changes, temporary/item-granted abilities, localization, missing spell text and future game changes. Cooldowns, resources, positional requirements, immunity and general usability are outside the addon’s range-only purpose.

## 4. R03 — Native APIs and existing addon behavior

The generated Forever API definitions and Blizzard's own spellbook UI were inspected for build 71139.

| API | Relevant semantics and findings |
|---|---|
| `C_Spell.GetSpellName(id)` | Returns a spell's name; obsolete Rend ID 772 still returned `Rend`. |
| `C_Spell.GetSpellIDForSpellIdentifier(identifier)` | Accepts ID, name, name(subtext) or link; numeric input returns the same ID. Name input checks overrides. Highest-known-rank behavior observed for Rend and Earth Shock; not explicitly guaranteed in the documentation. |
| `C_Spell.GetSpellInfo(identifier)` | Accepts name or ID; returned highest Rend ID via name. Static min/max range is not sufficient for melee (Rend reported both as zero). |
| `C_SpellBook.IsSpellBookItemLowRank(slot, bank)` | Explicitly identifies a lower rank of a known higher-ranked spell. Returns false for a highest known or single-rank spell. Does not return the related ID. |
| `C_SpellBook.FindSpellBookSlotForSpell(identifier, ...)` | Finds first matching slot under the supplied criteria. Highest-rank Rend found by name in live test; no general highest-rank guarantee. |
| `C_SpellBook.GetSpellBookItemType()` / `GetSpellBookItemInfo()` | Exposes base `actionID` and active `spellID` (override when applicable). These are not established rank-family IDs. |
| `C_Spell.GetBaseSpell()` / `GetOverrideSpell()` | Override-oriented APIs; returned original IDs for ordinary ranks tested. |
| `C_SpellBook.FindBaseSpellByID()` / `FindSpellOverrideByID()` | Did not link tested Rend ranks. Do not use as general rank-family resolvers. |
| `C_SpellBook.IsSpellKnown()` / `IsSpellInSpellBook()` | Distinguish known and spellbook-present spells. An active override may appear in the book without being independently known. |
| `C_Spell.GetSpellSubtext()` | Rank or variant text; may be unavailable before spell data loads. Not a family identifier. |
| `C_Spell.GetSpellSkillLineAbilityRank()` | Documented for ranked skill lines such as recipes, not established for combat spell families. |
| `C_Spell.IsSpellInRange(identifier, unit)` | Native true/false/nil range evaluation; accepts a name or ID. Invalid/unknown spells or targets may return nil. |

No explicitly documented native rank-family identifier or dedicated highest-known-rank-by-ID API was found in the inspected definitions. The native name resolver provides the practical route; do not infer a stronger guarantee than the experiments support.

### MinimalRange v0.1.0

`Settings/SpellRules.lua` already enumerates player spellbook entries, checks `SpellBookItemHasRange`, deduplicates IDs and uses `IsSpellBookItemLowRank` to populate its optional highest-rank filter. Blizzard's own UI uses the same low-rank check. Neither the filter nor MinimalRange identifies related rank IDs itself.

The rule stores the selected ID exactly, and `Range.lua` queries `C_Spell.IsSpellInRange(rule.spellID, unit)`. Learning a higher rank does not update the saved rule. The picker also snapshots the spellbook when opened (A05), so it can become stale.

## 5. R04 — Live-client evidence

Tests reported by the developer on WoW Forever. Empty `/dump` output is recorded as no returned value (nil/no result), not false.

### Warrior, level 24, Rend Rank 3

| Query | Observed result |
|---|---|
| `C_Spell.GetSpellName(772)` | `"Rend"` |
| `C_Spell.GetSpellIDForSpellIdentifier("Rend")` | `6547` |
| `C_Spell.GetSpellInfo("Rend")` | `spellID=6547`, `name="Rend"`, `castTime=0`, `minRange=0`, `maxRange=0`, `originalIconID=132155` |
| `C_Spell.GetBaseSpell(772/6546/6547)` (individual IDs) | `772`, `6546`, `6547` |
| `C_Spell.GetOverrideSpell(772/6546/6547)` (individual IDs) | `772`, `6546`, `6547` |
| `C_SpellBook.FindBaseSpellByID(6546)` | `6546` |
| `C_SpellBook.FindSpellOverrideByID(772)` | `772` |
| `FindSpellBookSlotForSpell("Rend",false,false,false,false)` followed by name and low-rank checks | `Rend false` (slot not low rank) |
| `C_Spell.GetSpellIDForSpellIdentifier("Rend(Rank 1)")` | No result |
| `C_SpellBook.IsSpellKnown(772/6546/6547)` (individual IDs) | `false`, `false`, `true` |
| `C_Spell.GetSpellIDForSpellIdentifier("Frostbolt")` | No result |
| `C_Spell.IsSpellInRange()` with IDs 772, 6546, 6547 and name `"Rend"` | Combined dump produced no result; inconclusive, including for current rank. |

The client resolved the unqualified name to Rank 3 even though earlier ranks were no longer known. The Frostbolt result suggests name resolution is sensitive to available spells, but does not establish a universal learned-only guarantee.

### Shaman, level 12, Earth Shock Rank 2

| Query | Observed result |
|---|---|
| `C_Spell.GetSpellIDForSpellIdentifier("Earth Shock")` | `8044` |
| `C_SpellBook.IsSpellKnown(8042/8044)` (individual IDs) | `true`, `true` |
| `C_Spell.GetBaseSpell(8042)` / `GetOverrideSpell(8042)` | `8042`, `8042` |
| `C_Spell.GetSpellIDForSpellIdentifier("Earth Shock(Rank 1)")` | `8042` |
| `C_Spell.GetSpellIDForSpellIdentifier(C_Spell.GetSpellName(8042))` | `8044` |
| `C_Spell.IsSpellInRange(8042,"target")` | Appropriate true/false at tested distances |
| `C_Spell.IsSpellInRange(8044,"target")` | Appropriate true/false at tested distances |
| `C_Spell.IsSpellInRange("Earth Shock","target")` | Appropriate true/false at tested distances |
| `C_Spell.IsSpellInRange(8045,"target")` | No result (unlearned Rank 3) |

This confirms the old-ID → localized-name → highest-known-ID round trip for Earth Shock, and confirms that explicitly learned lower ranks can return valid range information. Name-based range checks worked here; because both learned ranks share the same range, this experiment does not independently prove which rank the range function selected internally.

## 6. R05–R06 — Approved design and rationale

The developer approved the following decisions. These describe the intended implementation, not completed functionality.

- **Persistent rule:** retain original numerical `spellID`, color, enabled state, combat condition and priority; no schema migration or rank-by-rank rewriting.
- **Resolution:** prefer a unique suitable exact highest-rank player spellbook entry (including its explicit base/active pair). Otherwise resolve the localized name using the native resolver, validate against appropriate learned highest-rank entries and reject ambiguous or unavailable matches. An exact unsuitable ability must not be replaced with an unrelated same-named spell. Include non-ranged entries when checking name ambiguity.
- **Runtime:** share a small `Spells.lua` module between Core and settings. Cache resolved IDs outside polling, including unresolved results as appropriate. Build eligible runtime rules from current resolution and existing combat filters. Keep `Range.lua` unchanged if possible.
- **Lifecycle:** refresh at initialization, `PLAYER_ENTERING_WORLD` and `SPELLS_CHANGED`; rebuild eligible rules and update the open editor. Combat/rule changes reuse the snapshot. No spellbook scan or name resolution on a polling tick, target change or health event.
- **Interface:** always filter low ranks, remove the highest-rank checkbox, hide ordinary numbered rank labels while retaining meaningful variant descriptors. Refresh the picker and revalidate additions. Keep unavailable rules visible/editable but runtime-inactive; never alter their enabled preference automatically.
- **Duplicates:** prevent new exact-ID or resolved-ability duplicates; preserve all legacy duplicates and their order/conditions. Existing priority remains authoritative.
- **Range semantics:** first eligible true wins; explicit false contributes to fallback color; nil/secret results are ignored. Unresolved rules do not contribute false. Polling stays centralized at 0.25 seconds; rendering, visibility and frame pooling are unchanged.
- **Scope:** no custom spell-family database, external dependency, class-specific handler, manual rank selection, pet/AoE support, party/raid frames or cooldown/usability expansion.

The full R06 implementation brief contains file-level requirements and 32 regression-test cases. This document intentionally summarizes research rather than duplicating that specification.

## 7. Open questions and verification priorities

R04 was judged sufficient to proceed, not universally verified. Remaining tests:

1. Train a higher rank and verify resolution and UI refresh without reload; confirm event timing.
2. Unlearn and relearn an ability; verify preservation and restoration, including specialization/form changes and genuine overrides.
3. Test actual distinct learned same-name abilities if encountered; verify conservative ambiguity handling. A unique name match is not proof of family identity.
4. Verify current/obsolete Warrior range checks individually with a valid hostile target.
5. Test Mind Vision, dual-purpose Holy Shock/Penance, low-level friendly target restrictions, Hunter minimum range and temporary range modifiers where practical.
6. Measure CPU and memory after caching; check that no new work is performed in the polling loop.
7. Verify incomplete spell data and refresh timing; consider `SPELL_TEXT_UPDATE` or `LEARNED_SPELL_IN_SKILL_LINE` only if a real need is demonstrated.

Use mocked tests for resolution, migration compatibility, duplicates, availability, color synchronization, events and existing range semantics. Mocks verify the addon logic, not Blizzard's live API behavior.

## 8. Sources and traceability

- [Forever generated Spell API documentation, build 71139](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellDocumentation.lua)
- [Forever generated SpellBook API documentation, build 71139](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellBookDocumentation.lua)
- [Blizzard spellbook UI: low-rank filtering](https://github.com/Gethe/wow-ui-source/blob/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns/Blizzard_PlayerSpells/SpellBook/Blizzard_SpellBookFrame.lua#L555-L593)
- [WoWSims class spell exports](https://github.com/wowsims/gamedata/tree/main/spells) and [snapshot state](https://github.com/wowsims/gamedata/blob/main/state.json). These are moving links; the survey recorded the build and date above, not a pinned export commit.
- [Mind Vision / Priest shadow data](https://github.com/wowsims/gamedata/blob/main/spells/priest/shadow.txt); [Warlock pet data](https://github.com/wowsims/gamedata/blob/main/spells/warlock/pets.txt); [Earth Shock / Shaman elemental data](https://github.com/wowsims/gamedata/blob/main/spells/shaman/elemental.txt); [Holy Shock / Paladin holy data](https://github.com/wowsims/gamedata/blob/main/spells/paladin/holy.txt); [Penance / Priest discipline data](https://github.com/wowsims/gamedata/blob/main/spells/priest/discipline.txt).
- MinimalRange baseline: [spell rules](https://github.com/jongedav/minimalrange/blob/a839d5752dd7052d2bb61d8cd81b9d69ca298649/Settings/SpellRules.lua), [range evaluator](https://github.com/jongedav/minimalrange/blob/a839d5752dd7052d2bb61d8cd81b9d69ca298649/Range.lua), [core](https://github.com/jongedav/minimalrange/blob/a839d5752dd7052d2bb61d8cd81b9d69ca298649/Core.lua), [configuration](https://github.com/jongedav/minimalrange/blob/a839d5752dd7052d2bb61d8cd81b9d69ca298649/Config.lua).
- Live test results: developer's in-game `/dump` and `/run` outputs reported during R04, 2 December 2026.

**Research status:** R01–R03 complete; R04 sufficient to proceed with documented limitations; R05 approved; R06 implementation brief complete. R07 remains to be implemented and verified under that brief.
