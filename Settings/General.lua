local _, addon = ...
local ui = addon.Settings

function ui.RegisterGeneral(category, accountDB, characterDB, UpdateRange, OnDisplayModeChanged)
    Settings.CreateCheckbox(
        category,
        ui.RegisterSetting(category, characterDB, "enabled", "Enable indicator", UpdateRange, addon.DEFAULT_ENABLED),
        "Show range indicators on eligible nameplates."
    )

    local displayMode = ui.RegisterSetting(category, accountDB, "displayMode", "Display mode", OnDisplayModeChanged)
    local displayModeInitializer = Settings.CreateDropdown(
        category,
        displayMode,
        function()
            local modes = Settings.CreateControlTextContainer()
            modes:Add("target", "Target only", "Show the indicator on your selected target if a spell applies.")
            modes:Add("all", "Target + other attackable units", "Show indicators on your target (including friendlies) and other attackable units.")
            modes:Add("untargeted", "Untargeted attackable units", "Show indicators on attackable units other than your target.")
            return modes:GetData()
        end,
        "Choose your target only, your target plus other attackable units, or only attackable units you aren't targeting."
    )

    local neutralInitializer = Settings.CreateCheckbox(
        category,
        ui.RegisterSetting(category, accountDB, "includeUntargetedNeutrals", "Include untargeted neutral mobs", UpdateRange),
        "Show indicators on attackable neutral mobs you aren't targeting. Not used in Target only mode."
    )
    neutralInitializer:SetParentInitializer(displayModeInitializer, function()
        return displayMode:GetValue() ~= "target"
    end)
end
