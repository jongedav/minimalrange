local _, addon = ...
local ui = addon.Settings
local display = addon.Display

local function CreatePreview(db)
    local preview = CreateFrame("Frame")
    preview:Hide()

    local function CreateSample(x, label)
        local caption = preview:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        caption:SetPoint("CENTER", preview, "TOP", x, -15)
        caption:SetText(label)
        local plate = preview:CreateTexture(nil, "ARTWORK")
        plate:SetPoint("CENTER", preview, "TOP", x - 20, -80)
        plate:SetSize(64, 9)
        plate:SetColorTexture(0.36, 0.41, 0.46, 1)

        -- Use the same size, anchor and color logic as live indicators, but
        -- keep the sample frames local to Settings and out of the live pool.
        local frame = CreateFrame("Frame", nil, preview)
        local texture = frame:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints()
        return {frame = frame, texture = texture, plate = plate}
    end

    local inRange = CreateSample(-100, "In range")
    local outOfRange = CreateSample(100, "Out of range")
    local defaultColor = {1, 1, 1}
    local function UpdatePreview()
        local color = defaultColor
        for _, rule in ipairs(db.spellRules) do
            if rule.enabled then
                color = rule.color
                break
            end
        end
        display.ApplyAppearance(inRange, db)
        display.ApplyAppearance(outOfRange, db)
        display.SetColor(inRange, color)
        display.SetColor(outOfRange, db.outOfRangeColor)
    end

    preview:SetScript("OnShow", UpdatePreview)
    return preview, UpdatePreview
end

function ui.RegisterAppearance(category, layout, db, OnAppearanceChanged)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Indicator preview"))
    local preview, UpdatePreview = CreatePreview(db)
    layout:AddInitializer(Settings.CreateElementInitializer("MinimalRangePreviewSectionTemplate", {
        name = "Indicator preview",
        content = preview,
    }))

    local function AddSlider(key, name, min, max, tooltip)
        local setting = ui.RegisterSetting(category, db, key, name, function()
            OnAppearanceChanged()
            UpdatePreview()
        end)
        local options = Settings.CreateSliderOptions(min, max, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        Settings.CreateSlider(category, setting, options, tooltip)
    end

    AddSlider("width", "Indicator width", 2, 40, "Width of the range indicator.")
    AddSlider("height", "Indicator height", 2, 40, "Height of the range indicator.")
    AddSlider("offsetX", "Horizontal offset", -40, 40, "Horizontal distance from the nameplate.")
    AddSlider("offsetY", "Vertical offset", -40, 40, "Vertical distance from the nameplate.")

    return UpdatePreview
end
