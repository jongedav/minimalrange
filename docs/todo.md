ID  | Finding | Severity  | Confidence
-|-|-|-|
A01 |	Spell rank upgrades |	Medium |	Requires testing
A02 |	Missed nameplate registration |	Medium |	Conditional
A03 |	Restricted unit information |	Medium |	Requires testing
A04 |	Extreme preview dimensions |	Low |	Potentially resolved by adaptive magnification; pending in-game verification
A05 |	Spellbook changes while editing rules |	Low |	Confirmed code limitation
A06 |	Settings memory allocation |	Low |	Previously observed
A07 |	Unnecessary nameplate reconciliation |	Low |	Confirmed behavior
A08 |	No automated regression tests in repository |	Low |	Confirmed
C01 |	Generated changelog consistency is not automatically checked during CI |	Low |	Confirmed


## Ideas
- Blizzard styled indicator, matching default Nameplates
- Per spell visiblity override (target only or all nameplates)
- Party-only visibility for friendly indicators (deferred due to testing limitations)
- Spell icon as fill color
- Melee in spell list
- Frame strata
- always use highest spell rank
- save color of spell even when spell is not used
- if spell rank disappears from spell book, look for higher rank

## 0.1.0 features
- [x] Static indicator borders
- [x] Compact Appearance preview with adaptive magnification
- [x] In-game changelog

## 0.2.0 features
- better spell rank handling
