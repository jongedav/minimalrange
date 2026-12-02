-- Generated from CHANGELOG.md by docs/generate-changelog.lua. Do not edit.
local _, addon = ...

addon.Changelog = {
    {version = "v0.2.0",
        "Configure an ability once: spell rules now follow the highest learned rank automatically.",
        "Unavailable abilities stay editable and resume range checks when they become available again.",
        "The Add Spell picker refreshes when your spellbook changes and prevents new duplicate ability rules without merging existing rules.",
        "Re-adding a removed ability restores its last used color for that character, even after a rank upgrade or reload.",
    },
    {version = "v0.1.0",
        "Added optional fixed-color borders with adjustable width for all indicator shapes.",
        "Improved the Appearance preview with a more compact layout and adaptive magnification.",
        "Added an in-game Changelog page showing the installed version and release notes.",
    },
    {version = "v0.0.9",
        "Initial public beta release (v0.0.9-beta.1).",
        "Customizable, prioritized spell range indicators with individual colors and combat conditions.",
        "Independent friendly and hostile visibility modes, including multiple and untargeted nameplates, with optional neutral filtering.",
        "Character-specific spell rules and enable switch, with account-wide display and appearance settings.",
        "Customizable indicator shapes, colors, dimensions, positioning and opacity.",
        "Native Blizzard settings integration.",
    },
}
