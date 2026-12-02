# MinimalRange

MinimalRange is a World of Warcraft: Forever addon that shows a compact spell-range indicator next to eligible unit nameplates.

## Installation

Download MinimalRange from [CurseForge](https://www.curseforge.com/wow/addons/minimalrange) and extract the ZIP into the Forever client's `Interface/AddOns` directory. The result should be `Interface/AddOns/MinimalRange/MinimalRange.toc`. Enable MinimalRange in the AddOns list, then type `/mr` or `/minimalrange` in game to open its settings. Indicators require visible nameplates.

## Settings

- **General:** Set friendly and hostile units independently to Disabled, Target only, All nameplates, or Untargeted nameplates. Attackable neutrals use the hostile setting and can be excluded when untargeted.
- **Spell Rules:** Add an ability from your spellbook once and order your rules by priority. MinimalRange automatically follows the highest learned rank. Unavailable abilities stay editable and resume when they become available again. The first enabled ability in range that matches your current combat state sets the indicator color. If none are in range but at least one returns a valid out-of-range result, the indicator uses the fallback color. If no ability returns a usable result, no indicator is shown.
- **Appearance:** Choose a rectangle, ellipse, or diamond and adjust its width, height, anchor side, offsets, and opacity. An optional border adds a fixed-color outline outside the fill, with a width of 1–3 UI units. It is off by default and shares the indicator’s opacity. The settings page includes a live preview.
- **Changelog:** View the installed version and release notes.

Spell rules, including their order, colors, and combat conditions, and the main enable switch are saved separately for each character. Display modes, neutral filtering, and appearance are shared across the account. Existing rules are preserved, even if several old rank-specific rules now track the same ability.

When you remove a spell rule, MinimalRange remembers its color for that character. Re-adding the same ability restores the color, including after a rank upgrade or reload; its enabled state, combat condition, and priority start fresh. Resetting Spell Rules or all addon settings also clears remembered colors.

## Verification

The [release workflow](.github/workflows/release.yml) installs Lua 5.1 and runs the checks below immediately after checkout for both manual runs and release tags. A failure blocks the manual test ZIP or tagged publication. The changelog check fails if the generated file is stale; it does not regenerate it. These checks do not run automatically on pull requests or ordinary branch pushes.

To run the same checks from the repository root on Linux:

```bash
set -eo pipefail
git ls-files -z -- '*.lua' | xargs -0 -r -n 1 luac5.1 -p --
lua5.1 tests/spell-resolution.lua
lua5.1 tests/spell-lifecycle.lua
lua5.1 docs/generate-changelog.lua --check
```

If your Lua 5.1 installation uses unversioned commands, use `lua` and `luac` instead. The tests mock game APIs; see [`docs/todo.md`](docs/todo.md) for Forever client checks.

## Maintaining release notes

Edit [`CHANGELOG.md`](CHANGELOG.md), which the packager uses for CurseForge. Add new `## vX.Y.Z` sections at the top and use one `- ` bullet per line for user-facing changes. From the repository root, run `lua docs/generate-changelog.lua` and check in `Settings/ChangelogData.lua` alongside the Markdown changes. Keeping the generated file in the repository makes the in-game changelog work in both development checkouts and packaged ZIPs. Run `lua docs/generate-changelog.lua --check` to verify it is up to date.

## License

MinimalRange is free to download, install, and use. Modification and redistribution rights are reserved; see [LICENSE](LICENSE) for the full terms.
