ID  | Finding | Severity  | Confidence
-|-|-|-|
A01 |	Spell rank upgrades |	Medium |	Implemented; mocked tests pass, pending live event and range checks
A02 |	Missed nameplate registration |	Medium |	Conditional
A03 |	Restricted unit information |	Medium |	Requires testing
A04 |	Extreme preview dimensions |	Low |	Potentially resolved by adaptive magnification; pending in-game verification
A05 |	Spellbook changes while editing rules |	Low |	Implemented; mocked editor refresh and stale-add tests pass, pending live UI checks
A06 |	Settings memory allocation |	Low |	Previously observed
A07 |	Unnecessary nameplate reconciliation |	Low |	Confirmed behavior
A08 |	Automated regression coverage |	Low |	Spell resolution and lifecycle covered by mocked tests; broader coverage remains open
C01 |	Generated changelog consistency |	Low |	Resolved for manual and tagged release runs; not checked automatically on pull requests or ordinary branch pushes


## Ideas
- Blizzard styled indicator, matching default Nameplates
- Per spell visiblity override (target only or all nameplates)
- Party-only visibility for friendly indicators (deferred due to testing limitations)
- Spell icon as fill color
- Melee in spell list - Potentially not possible with API.
- Frame strata
- Tracking pet abilities


## 0.1.0 features
- [x] Static indicator borders
- [x] Compact Appearance preview with adaptive magnification
- [x] In-game changelog

## 0.2.0 features
- [x] Follow the highest learned rank without changing saved rules.
- [x] Keep unavailable abilities editable and retain their preferences.
- [x] Refresh the open spell picker and rule list after spellbook changes.
- [x] Remember removed spell colors per character and restore them when the ability is re-added.

### Forever beta checks

- Train a new rank while playing, including rank replacement (Rend) and ranks learned alongside one another (Earth Shock). Confirm `SPELLS_CHANGED` sees the updated book immediately, including with the picker open; check that mode, scroll position, and rule priority are retained.
- Remove and relearn a talent. Swap specializations and Druid forms or trigger a temporary override; verify that the resolved spell, icon, and range update when appropriate.
- Check distinct learned abilities with identical names if encountered. Verify exact matches still work and uncertain name-based matches remain unavailable.
- Check different friendly/hostile ranges (Holy Shock and Penance), rank-dependent target-level restrictions, and Mind Vision's rank-dependent range.
- Measure in-game CPU and memory use with representative spellbooks and multiple nameplates. Mocked tests check that polling performs no spellbook work but do not measure client performance.
