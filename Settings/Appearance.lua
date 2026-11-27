local _, addon = ...
local ui = addon.Settings
local display = addon.Display

local function CreatePreview(db)
    local preview = CreateFrame("Frame")
    preview:SetClipsChildren(true)
    preview:Hide()

    -- Live indicators inherit UIParent's scale. Match it once for both samples.
    local plane = CreateFrame("Frame", nil, preview)
    plane:SetSize(1, 1)
    plane:SetPoint("CENTER", preview, "CENTER")

    local function CreateSample(x, label)
        local caption = plane:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        caption:SetPoint("BOTTOM", plane, "CENTER", x, 90)
        caption:SetText(label)

        local name = plane:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        name:SetPoint("BOTTOM", plane, "CENTER", x, 76)
        name:SetText("Training Dummy")

        -- Anchor directly to the visible bar. The text sits above the full
        -- vertical reach of a 40-unit indicator with a 40-unit offset.
        local bar = plane:CreateTexture(nil, "BACKGROUND")
        bar:SetPoint("CENTER", plane, "CENTER", x, -13)
        bar:SetSize(100, 12)
        bar:SetColorTexture(0.17, 0.17, 0.17, 1)

        local fill = plane:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("LEFT", bar, "LEFT")
        fill:SetSize(75, 12)
        fill:SetColorTexture(0.65, 0.20, 0.18, 1)

        local frame = CreateFrame("Frame", nil, plane)
        local texture = frame:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints(frame)
        return {frame = frame, texture = texture, plate = bar}
    end

    local inRange = CreateSample(-107, "In range")
    local outOfRange = CreateSample(107, "Out of range")
    local defaultColor = {1, 1, 1}

    local function UpdatePreview()
        if not preview:IsVisible() then
            return
        end
        local scale = UIParent:GetEffectiveScale() / preview:GetEffectiveScale()
        if plane:GetScale() ~= scale then
            plane:SetScale(scale)
        end
        local inRangeColor = defaultColor
        for _, rule in ipairs(db.spellRules) do
            if rule.enabled then
                inRangeColor = rule.color
                break
            end
        end
        display.ApplyAppearance(inRange, db)
        display.ApplyAppearance(outOfRange, db)
        display.SetColor(inRange, inRangeColor)
        display.SetColor(outOfRange, db.outOfRangeColor)
    end

    preview:SetScript("OnShow", function(self)
        self:RegisterEvent("UI_SCALE_CHANGED")
        UpdatePreview()
    end)
    preview:SetScript("OnHide", function(self)
        self:UnregisterEvent("UI_SCALE_CHANGED")
    end)
    preview:SetScript("OnEvent", UpdatePreview)
    return preview, UpdatePreview
end

function ui.RegisterAppearance(category, layout, db, OnAppearanceChanged)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Indicator preview"))
    local preview, UpdatePreview = CreatePreview(db)
    layout:AddInitializer(Settings.CreateElementInitializer("MinimalRangePreviewSectionTemplate", {
        name = "Indicator preview",
        content = preview,
    }))

    local function OnChanged()
        OnAppearanceChanged()
        UpdatePreview()
    end

    local function AddDropdown(key, name, choices, tooltip)
        local setting = ui.RegisterSetting(category, db, key, name, OnChanged)
        Settings.CreateDropdown(category, setting, function()
            local options = Settings.CreateControlTextContainer()
            for _, choice in ipairs(choices) do
                options:Add(choice[1], choice[2])
            end
            return options:GetData()
        end, tooltip)
    end

    local function AddSlider(key, name, min, max, tooltip, formatValue)
        local setting = ui.RegisterSetting(category, db, key, name, OnChanged)
        local options = Settings.CreateSliderOptions(min, max, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatValue)
        Settings.CreateSlider(category, setting, options, tooltip)
    end

    AddDropdown("shape", "Shape", {
        {"rectangle", "Rectangle"}, {"ellipse", "Ellipse"}, {"diamond", "Diamond"},
    }, "Choose the indicator shape. Width and height stay the same.")
    AddSlider("width", "Indicator width", 2, 40, "Width of the range indicator.")
    AddSlider("height", "Indicator height", 2, 40, "Height of the range indicator.")
    AddDropdown("anchor", "Anchor", {
        {"left", "Left"}, {"right", "Right"}, {"top", "Top"}, {"bottom", "Bottom"},
    }, "Choose which side of the nameplate the indicator attaches to.")
    AddSlider("offsetX", "Horizontal offset", -40, 40, "Positive values move the indicator right; negative values move it left.")
    AddSlider("offsetY", "Vertical offset", -40, 40, "Positive values move the indicator up; negative values move it down.")
    AddSlider("opacity", "Opacity", 0, 100, "Adjust how visible the indicator is. At 0%, range checks still run.",
        function(value) return ("%d%%"):format(value) end)

    return UpdatePreview
end
