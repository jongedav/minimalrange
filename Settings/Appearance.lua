local _, addon = ...
local ui = addon.Settings
local display = addon.Display

local fallbackWidth, fallbackHeight, fallbackBarWidth, fallbackBarHeight = 124, 36, 100, 12

local function IsReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function IsUsable(region)
    if not IsReadable(region) or not region or region:IsForbidden() then
        return false
    end
    local visible = region:IsVisible()
    return IsReadable(visible) and visible == true
end

local function ReadRect(region, liveScale)
    if not IsUsable(region) then
        return
    end
    local x, y, width, height = region:GetRect()
    local scale = region:GetEffectiveScale()
    if not (IsReadable(x) and IsReadable(y) and IsReadable(width) and IsReadable(height) and IsReadable(scale))
        or not x or not y or not width or not height or not scale
        or width <= 0 or height <= 0 or scale <= 0
    then
        return
    end
    local ratio = scale / liveScale
    return (x + width / 2) * ratio, (y + height / 2) * ratio, width * ratio, height * ratio
end

local function GetPreviewGeometry(liveScale)
    local function ReadPlate(plate)
        local x, y, width, height = ReadRect(plate, liveScale)
        if not x then
            return
        end
        local unitFrame = plate.UnitFrame
        if IsReadable(unitFrame) and unitFrame and not unitFrame:IsForbidden() then
            local bars = unitFrame.HealthBarsContainer
            local bar
            if IsReadable(bars) and bars and not bars:IsForbidden() then
                bar = bars.healthBar
            end
            if IsReadable(bar) and not bar then
                bar = unitFrame.healthBar
            end
            local barX, barY, barWidth, barHeight = ReadRect(bar, liveScale)
            if barX then
                return width, height, barWidth, barHeight, barX - x, barY - y
            end
        end
        return width, height, math.max(1, width - 24), math.min(12, height), 0, 0
    end

    local width, height, barWidth, barHeight, x, y = ReadPlate(addon.Nameplates.GetPlate("target"))
    if width then
        return width, height, barWidth, barHeight, x, y
    end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        width, height, barWidth, barHeight, x, y = ReadPlate(plate)
        if width then
            return width, height, barWidth, barHeight, x, y
        end
    end
    return fallbackWidth, fallbackHeight, fallbackBarWidth, fallbackBarHeight, 0, 0
end

local function CreatePreview(db)
    local preview = CreateFrame("Frame")
    preview:SetClipsChildren(true)
    preview:Hide()

    -- Both the outer sample plate and the indicator use gameplay UI units.
    local plane = CreateFrame("Frame", nil, preview)
    plane:SetSize(1, 1)
    plane:SetPoint("CENTER", preview, "CENTER")

    local function CreateSample(label)
        local sample = CreateFrame("Frame", nil, plane)
        sample:SetSize(1, 1)
        sample:SetPoint("CENTER", plane, "CENTER")
        local caption = sample:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        caption:SetText(label)
        local plate = CreateFrame("Frame", nil, sample)
        plate:SetPoint("CENTER", sample, "CENTER")
        local bar = sample:CreateTexture(nil, "BACKGROUND")
        bar:SetColorTexture(0.17, 0.17, 0.17, 1)
        local fill = sample:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("LEFT", bar, "LEFT")
        fill:SetColorTexture(0.65, 0.20, 0.18, 1)
        local name = sample:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        name:SetText("Training Dummy")

        local frame = CreateFrame("Frame", nil, sample)
        local texture = frame:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints()
        return {
            sample = sample, caption = caption, name = name, bar = bar, fill = fill,
            frame = frame, texture = texture, plate = plate,
        }
    end

    local inRange = CreateSample("In range")
    local outOfRange = CreateSample("Out of range")
    local samples = {inRange, outOfRange}
    local defaultColor = {1, 1, 1}
    local plateWidth, plateHeight, barWidth, barHeight, barX, barY

    local function LayoutSamples(ratio, width, height, healthWidth, healthHeight, healthX, healthY, useFallback)
        for _, sample in ipairs(samples) do
            sample.plate:SetSize(width, height)
            sample.bar:ClearAllPoints()
            sample.bar:SetPoint("CENTER", sample.sample, "CENTER", healthX, healthY)
            sample.bar:SetSize(healthWidth, healthHeight)
            sample.fill:SetSize(healthWidth * 0.75, healthHeight)
            display.ApplyAppearance(sample, db)
        end

        -- Measure the renderer's result rather than implementing its anchor
        -- rules a second time. These are our own unrestricted Settings frames.
        local centerX, centerY = inRange.sample:GetCenter()
        local x, y, indicatorWidth, indicatorHeight = inRange.frame:GetRect()
        if not (centerX and centerY and x and y and indicatorWidth and indicatorHeight) then
            return
        end
        local left, right = x - centerX, x - centerX + indicatorWidth
        local bottom, top = y - centerY, y - centerY + indicatorHeight
        local nameWidth, nameHeight = inRange.name:GetStringWidth(), inRange.name:GetStringHeight()
        local nameBottom = healthY + healthHeight / 2 + 3
        if left < healthX + nameWidth / 2 + 2 and right > healthX - nameWidth / 2 - 2
            and bottom < nameBottom + nameHeight + 2 and top > nameBottom - 2
        then
            nameBottom = top + 3
        end

        local captionHeight = math.max(inRange.caption:GetStringHeight(), outOfRange.caption:GetStringHeight())
        local captionBottom = math.max(top, nameBottom + nameHeight) + 7
        local textHalf = math.max(inRange.caption:GetStringWidth(), outOfRange.caption:GetStringWidth()) / 2
        local minX = math.min(left, healthX - math.max(healthWidth, nameWidth) / 2, -textHalf)
        local maxX = math.max(right, healthX + math.max(healthWidth, nameWidth) / 2, textHalf)
        local minY = math.min(bottom, healthY - healthHeight / 2)
        local maxY = captionBottom + captionHeight
        local usableWidth, usableHeight = preview:GetWidth() / ratio - 16, preview:GetHeight() / ratio - 8
        local span = maxX - minX
        if not useFallback and (span * 2 + 12 > usableWidth or maxY - minY > usableHeight) then
            return false
        end
        local spacing = math.max(span + 12, math.min(200, usableWidth - span))
        local groupX = -(minX + maxX) / 2
        local groupY = -(minY + maxY) / 2

        for index, sample in ipairs(samples) do
            sample.sample:ClearAllPoints()
            sample.sample:SetPoint("CENTER", plane, "CENTER", groupX + (index - 1.5) * spacing, groupY)
            sample.name:ClearAllPoints()
            sample.name:SetPoint("BOTTOM", sample.sample, "CENTER", healthX, nameBottom)
            sample.caption:ClearAllPoints()
            sample.caption:SetPoint("BOTTOM", sample.sample, "CENTER", 0, captionBottom)
        end
        return true
    end

    local function UpdatePreview()
        if not preview:IsVisible() then
            return
        end
        local ratio = UIParent:GetEffectiveScale() / preview:GetEffectiveScale()
        plane:SetScale(ratio)
        -- Use representative geometry if a sampled layout is too large for
        -- this panel. Never shrink the indicator to fit.
        local laidOut = LayoutSamples(ratio, plateWidth, plateHeight, barWidth, barHeight, barX, barY)
        if laidOut == false then
            laidOut = LayoutSamples(ratio, fallbackWidth, fallbackHeight, fallbackBarWidth, fallbackBarHeight, 0, 0, true)
        end
        local color = defaultColor
        for _, rule in ipairs(db.spellRules) do
            if rule.enabled then
                color = rule.color
                break
            end
        end
        display.SetColor(inRange, color)
        display.SetColor(outOfRange, db.outOfRangeColor)
        return laidOut
    end

    local function RefreshGeometry()
        plateWidth, plateHeight, barWidth, barHeight, barX, barY = GetPreviewGeometry(UIParent:GetEffectiveScale())
        return UpdatePreview()
    end
    preview:SetScript("OnShow", function(self)
        self:RegisterEvent("UI_SCALE_CHANGED")
        self:RegisterEvent("DISPLAY_SIZE_CHANGED")
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        if not RefreshGeometry() then
            -- The settings list may not have resolved anchors in its first layout pass.
            C_Timer.After(0, UpdatePreview)
        end
    end)
    preview:SetScript("OnHide", function(self) self:UnregisterAllEvents() end)
    preview:SetScript("OnEvent", RefreshGeometry)
    preview:SetScript("OnSizeChanged", function()
        if plateWidth then
            UpdatePreview()
        end
    end)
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
