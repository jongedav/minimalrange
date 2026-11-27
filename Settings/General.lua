local _, addon = ...
local ui = addon.Settings

function ui.RegisterGeneral(category, accountDB, characterDB, UpdateRange, OnDisplayModeChanged)
    Settings.CreateCheckbox(
        category,
        ui.RegisterSetting(category, characterDB, "enabled", "Enable indicator", UpdateRange, addon.DEFAULT_ENABLED),
        "Show range indicators on eligible nameplates."
    )

    local function GetModeOptions()
        local modes = Settings.CreateControlTextContainer()
        modes:Add("disabled", "Disabled", "Never show indicators for these units.")
        modes:Add("target", "Target only", "Show an indicator only on your selected target.")
        modes:Add("all", "All nameplates", "Show indicators on all eligible visible nameplates.")
        modes:Add("untargeted", "Untargeted nameplates", "Show indicators on eligible visible nameplates other than your selected target.")
        return modes:GetData()
    end

    local hostileMode = ui.RegisterSetting(category, accountDB, "hostileDisplayMode", "Hostile units", OnDisplayModeChanged)
    local hostileInitializer = Settings.CreateDropdown(category, hostileMode, GetModeOptions,
        "Choose when to show indicators on attackable units, including attackable neutrals.")
    local friendlyMode = ui.RegisterSetting(category, accountDB, "friendlyDisplayMode", "Friendly units", OnDisplayModeChanged)
    Settings.CreateDropdown(category, friendlyMode, GetModeOptions,
        "Choose when to show indicators on friendly units.")

    local neutralInitializer = Settings.CreateCheckbox(
        category,
        ui.RegisterSetting(category, accountDB, "includeUntargetedNeutrals", "Include untargeted neutral mobs", UpdateRange),
        "Show indicators on attackable neutral mobs you aren't targeting when the hostile mode includes untargeted nameplates."
    )
    neutralInitializer:SetParentInitializer(hostileInitializer, function()
        local mode = hostileMode:GetValue()
        return mode == "all" or mode == "untargeted"
    end)
end
