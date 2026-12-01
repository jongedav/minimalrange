local _, addon = ...
local ui = addon.Settings
local display = addon.Display

local function CreatePreview(accountDB, spellRules)
    local preview = CreateFrame("Frame")
    preview:SetClipsChildren(true)
    preview:Hide()

    -- Live indicators inherit UIParent's scale. Match it once for both samples.
    local plane = CreateFrame("Frame", nil, preview)
    plane:SetSize(1, 1)
    plane:SetPoint("CENTER", preview, "CENTER")

    local function CreateSample(x, label)
        local caption = plane:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        caption:SetText(label)

        local bar = plane:CreateTexture(nil, "BACKGROUND")
        bar:SetPoint("CENTER", plane, "CENTER", x, 0)
        bar:SetSize(100, 12)
        bar:SetColorTexture(0.17, 0.17, 0.17, 1)

        local fill = plane:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("LEFT", bar, "LEFT")
        fill:SetSize(75, 12)
        fill:SetColorTexture(0.65, 0.20, 0.18, 1)

        local sample = display.CreateIndicator(plane)
        sample.plate, sample.caption = bar, caption
        return sample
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

        -- Keep the captions next to the bars, on the side with more room.
        -- Move both samples together only when the indicator needs extra space.
        local bottom, top = accountDB.offsetY - accountDB.height / 2, accountDB.offsetY + accountDB.height / 2
        if accountDB.anchor == "top" then
            bottom, top = accountDB.offsetY + 6, accountDB.offsetY + 6 + accountDB.height
        elseif accountDB.anchor == "bottom" then
            bottom, top = accountDB.offsetY - 6 - accountDB.height, accountDB.offsetY - 6
        end
        local borderWidth = accountDB.showBorder and accountDB.borderWidth or 0
        bottom, top = bottom - borderWidth, top + borderWidth
        local captionBelow = top > 10 and top > -bottom
        local point, relativePoint = "BOTTOM", "TOP"
        local offset = math.max(0, top - 6) + 4
        local captionHeight = math.max(inRange.caption:GetStringHeight(), outOfRange.caption:GetStringHeight())
        if captionBelow then
            point, relativePoint = "TOP", "BOTTOM"
            offset = -math.max(0, -bottom - 6) - 4
            bottom = -6 + offset - captionHeight
        else
            top = 6 + offset + captionHeight
        end
        for _, sample in ipairs({inRange, outOfRange}) do
            sample.caption:ClearAllPoints()
            sample.caption:SetPoint(point, sample.plate, relativePoint, 0, offset)
        end
        bottom, top = math.min(bottom, -6), math.max(top, 6)
        local halfHeight = math.max(preview:GetHeight() / (2 * scale) - 4, (top - bottom) / 2)
        local shift = math.max(-halfHeight - bottom, math.min(0, halfHeight - top))
        plane:SetPoint("CENTER", preview, "CENTER", 0, shift)

        local inRangeColor = defaultColor
        for _, rule in ipairs(spellRules) do
            if rule.enabled then
                inRangeColor = rule.color
                break
            end
        end
        display.ApplyAppearance(inRange, accountDB)
        display.ApplyAppearance(outOfRange, accountDB)
        display.SetColor(inRange, inRangeColor)
        display.SetColor(outOfRange, accountDB.outOfRangeColor)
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

function ui.RegisterAppearance(category, layout, accountDB, characterDB, OnAppearanceChanged)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Indicator preview"))
    local preview, UpdatePreview = CreatePreview(accountDB, characterDB.spellRules)
    layout:AddInitializer(Settings.CreateElementInitializer("MinimalRangePreviewSectionTemplate", {
        name = "Indicator preview",
        content = preview,
    }))

    local function OnChanged()
        OnAppearanceChanged()
        UpdatePreview()
    end

    local function AddDropdown(key, name, choices, tooltip)
        local setting = ui.RegisterSetting(category, accountDB, key, name, OnChanged)
        Settings.CreateDropdown(category, setting, function()
            local options = Settings.CreateControlTextContainer()
            for _, choice in ipairs(choices) do
                options:Add(choice[1], choice[2])
            end
            return options:GetData()
        end, tooltip)
    end

    local function AddSlider(key, name, min, max, tooltip, formatValue)
        local setting = ui.RegisterSetting(category, accountDB, key, name, OnChanged)
        local options = Settings.CreateSliderOptions(min, max, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatValue)
        return Settings.CreateSlider(category, setting, options, tooltip)
    end

    AddDropdown("shape", "Shape", {
        {"rectangle", "Rectangle"}, {"ellipse", "Ellipse"}, {"diamond", "Diamond"},
    }, "Choose the indicator shape. Width and height stay the same.")
    AddSlider("width", "Width", 2, 40, "Width of the range indicator.")
    AddSlider("height", "Height", 2, 40, "Height of the range indicator.")
    AddDropdown("anchor", "Anchor", {
        {"left", "Left"}, {"right", "Right"}, {"top", "Top"}, {"bottom", "Bottom"},
    }, "Choose which side of the nameplate the indicator attaches to.")
    AddSlider("offsetX", "Horizontal offset", -40, 40, "Positive values move the indicator right; negative values move it left.")
    AddSlider("offsetY", "Vertical offset", -40, 40, "Positive values move the indicator up; negative values move it down.")
    AddSlider("opacity", "Opacity", 0, 100, "Adjust how visible the indicator is. At 0%, range checks still run.",
        function(value) return ("%d%%"):format(value) end)

    local showBorder = ui.RegisterSetting(category, accountDB, "showBorder", "Show border", OnChanged)
    local borderToggle = Settings.CreateCheckbox(category, showBorder, "Draw an outline outside the indicator.")
    local function IsBorderEnabled()
        return showBorder:GetValue()
    end

    local function ToHex(color)
        return CreateColor(color[1], color[2], color[3], 1):GenerateHexColor()
    end
    local borderColor = Settings.RegisterProxySetting(
        category, "MinimalRange_borderColor", "string", "Border color", ToHex(addon.defaults.borderColor),
        function() return ToHex(accountDB.borderColor) end,
        function(value)
            accountDB.borderColor = {CreateColorFromHexString(value):GetRGB()}
            OnChanged()
        end
    )
    local colorControl = Settings.CreateControlInitializer("MinimalRangeBorderColorSwatchTemplate", borderColor, nil,
        "Set a fixed outline color, independent of spell range.")
    colorControl:SetParentInitializer(borderToggle, IsBorderEnabled)
    layout:AddInitializer(colorControl)

    local widthControl = AddSlider("borderWidth", "Border width", 1, 3,
        "Set how far the outline extends beyond the fill, in UI units.")
    widthControl:SetParentInitializer(borderToggle, IsBorderEnabled)

    return UpdatePreview
end
