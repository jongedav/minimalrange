local _, addon = ...

local function HasSpell(rules, spellID)
    for _, rule in ipairs(rules) do
        if rule.spellID == spellID then
            return true
        end
    end
    return false
end

local function GetSpellOptions()
    local bank = Enum.SpellBookSpellBank.Player

    local spells = {}
    local seen = {}

    for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local line = C_SpellBook.GetSpellBookSkillLineInfo(i)

        if line then
            local first = line.itemIndexOffset + 1
            local last = line.itemIndexOffset
                + line.numSpellBookItems

            for slot = first, last do
                local itemType, actionID, spellID =
                    C_SpellBook.GetSpellBookItemType(slot, bank)

                if itemType == Enum.SpellBookItemType.Spell then
                    local id = spellID or actionID

                    if id and not seen[id]
                        and C_SpellBook.SpellBookItemHasRange(slot, bank)
                    then
                        local name, rank =
                            C_SpellBook.GetSpellBookItemName(slot, bank)

                        if name then
                            local label = name

                            if rank and rank ~= "" then
                                label = name .. " (" .. rank .. ")"
                            end

                            table.insert(spells, {
                                id = id,
                                name = label,
                                lowRank = C_SpellBook.IsSpellBookItemLowRank(slot, bank),
                            })

                            seen[id] = true
                        end
                    end
                end
            end
        end
    end

    table.sort(spells, function(a, b)
        return a.name < b.name
    end)

    return spells
end


local function OpenColorPicker(owner, key, OnChanged)
    local color = owner[key]

    local previousColor = {
        color[1],
        color[2],
        color[3],
    }

    local function OnColorChanged()
        local r, g, b = ColorPickerFrame:GetColorRGB()

        owner[key] = {r, g, b}
        OnChanged()
    end

    local function OnCancel()
        owner[key] = previousColor
        OnChanged()
    end

    ColorPickerFrame:SetupColorPickerAndShow({
        r = color[1],
        g = color[2],
        b = color[3],

        hasOpacity = false,

        swatchFunc = OnColorChanged,
        cancelFunc = OnCancel,
    })
end


local function CreateButton(parent, text, width, OnClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetText(text)
    button:SetScript("OnClick", OnClick)
    return button
end

local function SetSwatch(swatch, color)
    swatch:SetColorTexture(color[1], color[2], color[3], 1)
end

local function CreateIndicatorPreview(parent, db)
    local preview = CreateFrame("Frame", nil, parent)
    preview:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 24)
    preview:SetSize(342, 228)
    preview:SetClampedToScreen(true)
    preview:SetFrameStrata("HIGH")
    preview:SetFrameLevel(parent:GetFrameLevel() + 50)
    preview:EnableMouse(true)
    preview:Hide()

    local background = preview:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.07, 0.07, 0.07, 0.98)

    local title = preview:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Indicator preview")
    local close = CreateButton(preview, "Close", 64, function() preview:Hide() end)
    close:SetPoint("TOPRIGHT", -12, -10)

    local function CreateSample(x, label)
        local caption = preview:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        caption:SetPoint("TOP", preview, "TOPLEFT", x, -43)
        caption:SetText(label)
        local plate = preview:CreateTexture(nil, "ARTWORK")
        plate:SetPoint("TOP", preview, "TOPLEFT", x - 20, -117)
        plate:SetSize(64, 9)
        plate:SetColorTexture(0.36, 0.41, 0.46, 1)
        return plate, preview:CreateTexture(nil, "OVERLAY")
    end

    local inPlate, inIndicator = CreateSample(80, "In range")
    local outPlate, outIndicator = CreateSample(248, "Out of range")
    local hint = preview:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("BOTTOMLEFT", 16, 12)
    hint:SetPoint("BOTTOMRIGHT", -16, 12)
    hint:SetJustifyH("LEFT")
    hint:SetText("Samples only. In game, use a visible nameplate and a spell that applies to the unit and your combat state.")

    local function UpdateSample(indicator, plate, color)
        indicator:SetSize(db.width, db.height)
        indicator:ClearAllPoints()
        indicator:SetPoint("LEFT", plate, "RIGHT", db.offsetX, db.offsetY)
        SetSwatch(indicator, color)
    end

    local defaultColor = {1, 1, 1}
    local function RefreshPreview()
        local color = defaultColor
        for _, rule in ipairs(db.spellRules) do
            if rule.enabled then
                color = rule.color
                break
            end
        end
        UpdateSample(inIndicator, inPlate, color)
        UpdateSample(outIndicator, outPlate, db.outOfRangeColor)
    end

    preview:SetScript("OnShow", RefreshPreview)
    preview:SetScript("OnHide", function(self) self:Hide() end)
    return preview, RefreshPreview
end

local function CreateRuleEditor(db, OnRulesChanged)
    local rules = db.spellRules
    local rowWidth = 602
    local parent = SettingsPanel or UIParent
    local editor = CreateFrame("Frame", nil, parent)
    editor:Hide()
    editor:SetSize(rowWidth + 44, 352)
    editor:SetPoint("CENTER", UIParent, "CENTER")
    -- Above Settings content, but below the native DIALOG-strata color picker.
    editor:SetFrameStrata("HIGH")
    editor:SetFrameLevel(parent:GetFrameLevel() + 50)
    editor:EnableMouse(true)

    local background = editor:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.07, 0.07, 0.07, 0.98)

    local title = editor:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    local hint = editor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)

    local scroll = CreateFrame("ScrollFrame", nil, editor)
    scroll:SetPoint("TOPLEFT", 16, -84)
    scroll:SetSize(rowWidth, 220)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(rowWidth, 220)
    scroll:SetScrollChild(content)

    local slider = CreateFrame("Slider", nil, editor)
    slider:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, 0)
    slider:SetSize(12, 220)
    slider:SetOrientation("VERTICAL")
    slider:EnableMouse(true)
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(12, 24)
    thumb:SetColorTexture(0.65, 0.65, 0.65, 1)
    slider:SetThumbTexture(thumb)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0.22, 0.22, 0.22, 1)
    slider:SetScript("OnValueChanged", function(_, value)
        scroll:SetVerticalScroll(value)
    end)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        local _, maximum = slider:GetMinMaxValues()
        slider:SetValue(math.max(0, math.min(maximum, slider:GetValue() - delta * 68)))
    end)

    local ruleRows, spellRows = {}, {}
    local options
    local spellbook
    local spellLabels = {}
    local ruleScroll = 0
    local rowHeight = 34
    local Refresh

    local function RefreshSpellbook()
        spellbook = GetSpellOptions()
        for _, spell in ipairs(spellbook) do
            spellLabels[spell.id] = spell.name
        end
    end

    local function FilterSpellOptions()
        options = {}
        for _, spell in ipairs(spellbook) do
            if (not db.highestSpellRankOnly or not spell.lowRank) and not HasSpell(rules, spell.id) then
                options[#options + 1] = spell
            end
        end
    end

    local headings = CreateFrame("Frame", nil, editor)
    headings:SetPoint("BOTTOMLEFT", scroll, "TOPLEFT")
    headings:SetSize(rowWidth, 18)
    local function AddHeading(text, x, y)
        local heading = headings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        heading:SetPoint("CENTER", headings, "TOPLEFT", x, y)
        heading:SetText(text)
    end
    AddHeading("Enabled", 256, -9)
    AddHeading("Color", 295, -9)
    AddHeading("Combat", 384, -9)

    local function RulesChanged(position)
        Refresh(position)
        OnRulesChanged()
    end

    local function MoveRule(index, offset)
        local destination = index + offset
        if destination >= 1 and destination <= #rules then
            rules[index], rules[destination] = rules[destination], rules[index]
            RulesChanged()
        end
    end

    local function CreateRow(index)
        local row = CreateFrame("Frame", nil, content)
        row:SetSize(rowWidth, rowHeight)
        row:SetPoint("TOPLEFT", 0, -(index - 1) * rowHeight)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(24, 24)
        row.icon:SetPoint("LEFT", 4, 0)
        row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        return row
    end

    local function CreateRuleRow(index)
        local row = CreateRow(index)
        row.label:SetWidth(202)

        row.enabled = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.enabled:SetPoint("LEFT", 240, 0)
        row.enabled:SetScript("OnClick", function(self)
            rules[index].enabled = not not self:GetChecked()
            OnRulesChanged()
        end)

        local color = CreateButton(row, "", 34, function()
            local rule = rules[index]
            OpenColorPicker(rule, "color", function()
                if rules[index] == rule then
                    SetSwatch(row.swatch, rule.color)
                end
                OnRulesChanged()
            end)
        end)
        color:SetPoint("LEFT", 278, 0)
        row.swatch = color:CreateTexture(nil, "ARTWORK")
        row.swatch:SetPoint("CENTER")
        row.swatch:SetSize(18, 12)

        row.combat = CreateFrame("DropdownButton", nil, row, "WowStyle2DropdownTemplate")
        row.combat:SetSize(120, 25)
        row.combat:SetPoint("LEFT", 324, 0)
        local function IsSelected(condition)
            local rule = rules[index]
            return rule and rule.combat == condition
        end
        local function SetSelected(condition)
            local rule = rules[index]
            if rule and rule.combat ~= condition then
                rule.combat = condition
                OnRulesChanged()
            end
        end
        row.combat:SetupMenu(function(_, menu)
            menu:CreateRadio("Always", IsSelected, SetSelected, "always")
            menu:CreateRadio("Inside combat", IsSelected, SetSelected, "in_combat")
            menu:CreateRadio("Outside combat", IsSelected, SetSelected, "out_of_combat")
        end)

        row.up = CreateButton(row, "Up", 36, function() MoveRule(index, -1) end)
        row.up:SetPoint("LEFT", 452, 0)
        row.down = CreateButton(row, "Down", 49, function() MoveRule(index, 1) end)
        row.down:SetPoint("LEFT", 492, 0)
        local remove = CreateButton(row, "Remove", 57, function()
            table.remove(rules, index)
            RulesChanged()
        end)
        remove:SetPoint("LEFT", 545, 0)
        return row
    end

    local function CreateSpellRow(index)
        local row = CreateRow(index)
        row.label:SetWidth(366)
        local add = CreateButton(row, "Add", 48, function()
            local spell = options and options[index]
            if spell and not HasSpell(rules, spell.id) then
                rules[#rules + 1] = addon.NewSpellRule(spell.id)
                table.remove(options, index)
                ruleScroll = math.max(0, #rules * rowHeight - scroll:GetHeight())
                RulesChanged()
            end
        end)
        add:SetPoint("RIGHT")
        return row
    end

    local action = CreateButton(editor, "Add Spell", 104, function()
        if options then
            options = nil
            Refresh(ruleScroll)
        else
            ruleScroll = slider:GetValue()
            RefreshSpellbook()
            FilterSpellOptions()
            Refresh(0)
        end
    end)
    action:SetPoint("BOTTOMLEFT", 16, 12)

    local highestRank = CreateFrame("CheckButton", nil, editor, "UICheckButtonTemplate")
    highestRank:SetPoint("LEFT", action, "RIGHT", 16, 0)
    highestRank.Text:SetText("Highest known rank only")
    highestRank:SetScript("OnClick", function(self)
        db.highestSpellRankOnly = not not self:GetChecked()
        FilterSpellOptions()
        Refresh(0)
    end)

    local close = CreateButton(editor, "Close", 80, function() editor:Hide() end)
    close:SetPoint("BOTTOMRIGHT", -16, 12)

    Refresh = function(position)
        local entries = options or rules
        local rows = options and spellRows or ruleRows
        local inactiveRows = options and ruleRows or spellRows
        local CreateEntry = options and CreateSpellRow or CreateRuleRow
        for _, row in ipairs(inactiveRows) do
            row:Hide()
        end

        for index, entry in ipairs(entries) do
            local row = rows[index] or CreateEntry(index)
            rows[index] = row
            local spellID = entry.spellID or entry.id
            local icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)
            row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            if options then
                row.label:SetText(entry.name)
            else
                local label = spellLabels[spellID]
                if not label then
                    label = C_Spell.GetSpellName(spellID) or ("Spell ID " .. spellID)
                    local subtext = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(spellID)
                    if subtext and subtext ~= "" then
                        label = label .. " (" .. subtext .. ")"
                    end
                end
                row.label:SetText(label)
                row.enabled:SetChecked(entry.enabled)
                SetSwatch(row.swatch, entry.color)
                row.combat:Update()
                row.up:SetEnabled(index > 1)
                row.down:SetEnabled(index < #rules)
            end
            row:Show()
        end
        for index = #entries + 1, #rows do
            rows[index]:Hide()
        end

        headings:SetShown(not options and #rules > 0)
        highestRank:SetShown(options ~= nil)
        if options then
            highestRank:SetChecked(db.highestSpellRankOnly)
            title:SetText("Add Spell")
            if #options > 0 then
                hint:SetText("Add spells from your spellbook, then select Done.")
            elseif db.highestSpellRankOnly then
                hint:SetText("No matching spells. Uncheck Highest known rank only to see any lower ranks.")
            else
                hint:SetText("No more ranged spells to add. Select Done to edit your rules.")
            end
            action:SetText("Done")
        else
            title:SetText("Spell Rules")
            hint:SetText(#rules > 0 and "The first enabled spell in range that matches your combat state sets the color."
                or "No rules yet. Use Add Spell to choose a spell you know.")
            action:SetText("Add Spell")
        end

        local viewport = scroll:GetHeight()
        local height = math.max(viewport, #entries * rowHeight)
        local maximum = height - viewport
        position = math.min(position or slider:GetValue(), maximum)
        content:SetHeight(height)
        slider:SetMinMaxValues(0, maximum)
        slider:SetValue(position)
        scroll:SetVerticalScroll(position)
        slider:SetShown(maximum > 0)
    end

    editor:SetScript("OnShow", function()
        options = nil
        RefreshSpellbook()
        Refresh(0)
    end)
    editor:SetScript("OnHide", function(self)
        self:Hide()
    end)
    return editor
end

-- Settings
function addon.RegisterSettings(db, ApplyAppearance, UpdateRange, OnRulesChanged, OnDisplayModeChanged)
    local defaults = addon.defaults
    local category, layout =
        Settings.RegisterVerticalLayoutCategory("MinimalRange")

    local preview, RefreshPreview
    local function UpdatePreview()
        if preview and preview:IsVisible() then
            RefreshPreview()
        end
    end

    local function OnSettingChanged()
        ApplyAppearance()
        UpdateRange()
        UpdatePreview()
    end

    -- Helper for registering settings
    local function RegisterSetting(key, name, OnChanged)
        local setting = Settings.RegisterAddOnSetting(
            category,
            "MinimalRange_" .. key,
            key,
            db,
            type(defaults[key]),
            name,
            defaults[key]
        )

        setting:SetValueChangedCallback(OnChanged or OnSettingChanged)

        return setting
    end

    -- Enabled checkbox
    Settings.CreateCheckbox(
        category,
        RegisterSetting("enabled", "Enable indicator"),
        "Show range indicators on eligible nameplates."
    )

    local displayMode = RegisterSetting("displayMode", "Display Mode", OnDisplayModeChanged)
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
        RegisterSetting("includeUntargetedNeutrals", "Include untargeted neutral mobs", UpdateRange),
        "Show indicators on attackable neutral mobs you aren't targeting. Not used in Target only mode."
    )
    neutralInitializer:SetParentInitializer(displayModeInitializer, function()
        return displayMode:GetValue() ~= "target"
    end)

    local editor
    layout:AddInitializer(CreateSettingsButtonInitializer(
        "Spell rules",
        "Manage Spell Rules",
        function()
            editor = editor or CreateRuleEditor(db, function()
                OnRulesChanged()
                UpdatePreview()
            end)
            editor:Show()
        end,
        "Start by adding a spell you know, then select a unit with a visible nameplate. The first enabled spell in range that matches your combat state sets the color.",
        true
    ))

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Appearance"))
    layout:AddInitializer(CreateSettingsButtonInitializer(
        "Indicator preview",
        "Preview indicator",
        function()
            if not preview then
                preview, RefreshPreview = CreateIndicatorPreview(SettingsPanel, db)
            end
            preview:Show()
        end,
        "Preview size, offsets, and colors without needing a target. The in-range sample uses the first enabled rule, or white if none are enabled.",
        true
    ))

    -- Helper for creating sliders
    local function AddSlider(key, name, min, max, step, tooltip)
        local setting = RegisterSetting(key, name)

        local options = Settings.CreateSliderOptions(
            min,
            max,
            step
        )

        options:SetLabelFormatter(
            MinimalSliderWithSteppersMixin.Label.Right
        )

        Settings.CreateSlider(
            category,
            setting,
            options,
            tooltip
        )
    end

    AddSlider(
        "width", "Indicator width",
        2, 40, 1,
        "Width of the range indicator."
    )

    AddSlider(
        "height", "Indicator height",
        2, 40, 1,
        "Height of the range indicator."
    )

    AddSlider(
        "offsetX", "Horizontal offset",
        -40, 40, 1,
        "Horizontal distance from the nameplate."
    )

    AddSlider(
        "offsetY", "Vertical offset",
        -40, 40, 1,
        "Vertical distance from the nameplate."
    )
    local function ToHex(color)
        return CreateColor(color[1], color[2], color[3], 1):GenerateHexColor()
    end

    local outOfRangeColor = Settings.RegisterProxySetting(
        category, "MinimalRange_outOfRangeColor", "string", "Out-of-range color",
        ToHex(defaults.outOfRangeColor),
        function() return ToHex(db.outOfRangeColor) end,
        function(value)
            db.outOfRangeColor = {CreateColorFromHexString(value):GetRGB()}
            UpdateRange()
            UpdatePreview()
        end
    )
    Settings.CreateColorSwatch(
        category, outOfRangeColor,
        "Shown when at least one spell can be checked but none are in range. If no spell returns a usable result, no indicator is shown."
    )
    Settings.RegisterAddOnCategory(category)

    -- Slash command for opening settings
    SLASH_MINIMALRANGE1 = "/mr"
    SLASH_MINIMALRANGE2 = "/minimalrange"

    SlashCmdList["MINIMALRANGE"] = function()
        Settings.OpenToCategory(category:GetID())
    end
end
