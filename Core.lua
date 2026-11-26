local ADDON_NAME, addon = ...

local display = addon.Display
local db

local function ApplyAppearance()
    display.ApplyAppearance(db)
end

local function UpdateRange()
    if not db.enabled then
        display.Hide()
        return
    end

    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if not plate then
        display.SetPlate(nil, db)
        display.Hide()
        return
    end

    display.SetPlate(plate, db)

    local color = addon.GetRangeColor("target", db.spellRules, db.outOfRangeColor)
    if color then
        display.Show(color)
    else
        display.Hide()
    end
end

local function Initialize()
    db = addon.InitializeDB()

    ApplyAppearance()
    addon.RegisterSettings(db, ApplyAppearance, UpdateRange)

    C_Timer.NewTicker(addon.UPDATE_INTERVAL, UpdateRange)
end

-- Wait until saved variables are loaded
local events = CreateFrame("Frame")

events:RegisterEvent("ADDON_LOADED")

events:SetScript("OnEvent", function(self, event, addonName)
    if addonName == ADDON_NAME then
        Initialize()
        self:UnregisterEvent("ADDON_LOADED")
    end
end)
