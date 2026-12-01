local _, addon = ...
local ui = addon.Settings
local display = addon.Display

local function CreatePreview(accountDB, spellRules)
    local preview = CreateFrame("Frame")
    preview:SetClipsChildren(true)
    preview:Hide()

    -- Magnify the whole plane relative to the live indicators' UIParent scale.
    local plane = CreateFrame("Frame", nil, preview)
    plane:SetSize(1, 1)
    plane:SetPoint("CENTER", preview, "CENTER")

    local halfPlateWidth, halfPlateHeight = 50, 6
    local padding = 4

    local function CreateSample(label)
        local caption = plane:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        caption:SetText(label)

        local bar = plane:CreateTexture(nil, "BACKGROUND")
        bar:SetSize(2 * halfPlateWidth, 2 * halfPlateHeight)
        bar:SetColorTexture(0.17, 0.17, 0.17, 1)

        local fill = plane:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("LEFT", bar, "LEFT")
        fill:SetSize(75, 2 * halfPlateHeight)
        fill:SetColorTexture(0.65, 0.20, 0.18, 1)

        local sample = display.CreateIndicator(plane)
        sample.plate, sample.caption = bar, caption
        return sample
    end

    local inRange = CreateSample("In range")
    local outOfRange = CreateSample("Out of range")
    local samples = {inRange, outOfRange}
    local defaultColor = {1, 1, 1}

    local function UpdatePreview()
        if not preview:IsVisible() then
            return
        end
        local columnCenter = preview:GetWidth() / 4
        local halfHeight = preview:GetHeight() / 2 - padding
        if columnCenter <= padding or halfHeight <= 0 then
            return
        end

        local left, right = accountDB.offsetX - accountDB.width / 2, accountDB.offsetX + accountDB.width / 2
        local bottom, top = accountDB.offsetY - accountDB.height / 2, accountDB.offsetY + accountDB.height / 2
        if accountDB.anchor == "left" then
            right = accountDB.offsetX - halfPlateWidth
            left = right - accountDB.width
        elseif accountDB.anchor == "right" then
            left = accountDB.offsetX + halfPlateWidth
            right = left + accountDB.width
        elseif accountDB.anchor == "top" then
            bottom = accountDB.offsetY + halfPlateHeight
            top = bottom + accountDB.height
        elseif accountDB.anchor == "bottom" then
            top = accountDB.offsetY - halfPlateHeight
            bottom = top - accountDB.height
        end
        local borderWidth = accountDB.showBorder and accountDB.borderWidth or 0
        local sampleHalfWidth = math.max(halfPlateWidth, borderWidth - left, right + borderWidth)
        bottom = math.min(-halfPlateHeight, bottom - borderWidth)
        top = math.max(halfPlateHeight, top + borderWidth)

        -- Put captions beside the bars, moving them out only to clear the indicator.
        local captionBelow = top > 10 and top > -bottom
        local point, relativePoint = "BOTTOM", "TOP"
        local offset = top - halfPlateHeight + padding
        local captionHeight = math.max(inRange.caption:GetStringHeight(), outOfRange.caption:GetStringHeight())
        if captionBelow then
            point, relativePoint = "TOP", "BOTTOM"
            offset = bottom + halfPlateHeight - padding
            bottom = bottom - padding - captionHeight
        else
            top = top + padding + captionHeight
        end
        for _, sample in ipairs(samples) do
            sample.caption:ClearAllPoints()
            sample.caption:SetPoint(point, sample.plate, relativePoint, 0, offset)
        end

        local scale = math.min(1.5 * UIParent:GetEffectiveScale() / preview:GetEffectiveScale(),
            (columnCenter - padding) / sampleHalfWidth, 2 * halfHeight / (top - bottom))
        if plane:GetScale() ~= scale then
            plane:SetScale(scale)
        end
        inRange.plate:SetPoint("CENTER", plane, "CENTER", -columnCenter / scale, 0)
        outOfRange.plate:SetPoint("CENTER", plane, "CENTER", columnCenter / scale, 0)

        local shift = math.max(-halfHeight / scale - bottom, math.min(0, halfHeight / scale - top))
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
    preview:SetScript("OnSizeChanged", UpdatePreview)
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
