MinimalRange development guidelines

Product design

- MinimalRange communicates spell range through compact indicators that are understandable at a glance.
- Keep the addon strictly focused on range information. Cooldowns, resources, general spell usability and unrelated combat information are outside its scope.
- Complement existing interfaces rather than replacing them.
- Offer customization for meaningful gameplay preferences. Add features only when they address demonstrated needs.
- Prioritize low cognitive overhead, immediate readability and high information density over visual complexity.
- Keep MinimalRange independently usable. Do not introduce shared dependencies with other addons without a demonstrated need and explicit approval.

User interface

- Prefer native Blizzard settings and controls in the AddOns menu. Use custom components only where native controls are insufficient.
- Keep layouts compact, consistent and functional.
- Reserve colors, shapes and visual emphasis for meaningful information.
- Avoid decorative cards, gradients, excessive spacing and unnecessary branding.
- Prefer sensible automatic behavior over additional settings when a meaningful user choice is not required.
- Preserve existing user preferences when abilities or game states change.

API research and correctness

- Target World of Warcraft: Forever specifically. Do not assume Retail or Classic API behavior applies.
- Prefer native APIs over custom calculations, databases and heuristics.
- Consult relevant API documentation, Blizzard UI source and existing project research before introducing unfamiliar API behavior.
- Distinguish documented behavior, observed behavior, inferred behavior and unverified assumptions.
- Request targeted in-game verification when API behavior cannot be established reliably through research or mocked tests.
- Do not silently substitute uncertain spell or unit identities.
- Preserve the distinction between true, false, unavailable and restricted API results.

Code quality and architecture

- Favor simple, maintainable code with clear module responsibilities.
- Reuse existing mechanisms rather than introducing parallel implementations of the same behavior.
- Avoid premature abstractions, speculative defensive programming and unrelated refactoring.
- Keep persistent configuration separate from derived runtime state.
- Preserve saved-variable compatibility. Do not discard or rewrite user preferences unnecessarily.
- Avoid new runtime dependencies unless justified and approved.

Performance

- Preserve centralized polling and frame pooling.
- Prefer event-driven updates for information that does not require continuous polling.
- Cache derived information outside frequently executed code paths.
- Avoid unnecessary allocations, API calls and visual updates.
- Measure before optimizing. Keep the simpler implementation when measured performance is satisfactory.

Development workflow

- Read relevant research, implementation and roadmap documentation before making changes.
- Keep changes focused on the requested task or milestone.
- Distinguish confirmed defects from suspected problems.
- Make ordinary implementation decisions independently, but identify significant product, architectural or persistent-data decisions that require approval.
- Do not expand the requested feature scope without approval.
- Preserve existing functionality unless a change is intentional and documented.

Testing and verification

- Run relevant Lua syntax checks and existing regression tests after implementation.

- Add or extend regression tests when changing behavior covered by the test suite or fixing reproducible defects.

- Run the following verification commands before considering a release candidate complete:
  
  - "lua5.1 tests/spell-resolution.lua"
  - "lua5.1 tests/spell-lifecycle.lua"
  - "lua5.1 docs/generate-changelog.lua --check"

- Do not weaken existing tests merely to make them pass.

- Mocked tests verify addon logic, not actual Blizzard API behavior.

- Report verification results, known limitations and remaining in-game tests.

- Preserve automated verification as a mandatory gate before packaging and publication.

Documentation

- Keep README.md consistent with user-facing functionality.
- Record user-facing changes in CHANGELOG.md and regenerate Settings/ChangelogData.lua.
- Keep docs/todo.md consistent with implemented features, known defects and outstanding verification.
- Preserve significant API research and design rationale in docs/research/.
- Do not add internal development changes to the user-facing changelog unless they directly affect users.

Git and release safety

- Never commit credentials, local saved variables, downloaded release packages or unrelated files.
- Do not perform destructive Git operations without explicit authorization.
- Never merge release branches, create release tags or publish releases without explicit authorization.
- Report the files changed, verification performed and outstanding limitations when completing a task.