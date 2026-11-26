local _, addon = ...

local function HasSpell(rules, spellID)
    for _, rule in ipairs(rules) do
        if rule.spellID == spellID then
            return true
        end
    end
    return false
end

local function GetSpellOptions(rules)
    local bank = Enum.SpellBookSpellBank.Player

    local spells = {}
    local seen = {}
    for _, rule in ipairs(rules) do
        seen[rule.spellID] = true
    end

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
    scroll:SetPoint("TOPLEFT", 16, -66)
    scroll:SetSize(rowWidth, 238)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(rowWidth, 238)
    scroll:SetScrollChild(content)

    local slider = CreateFrame("Slider", nil, editor)
    slider:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, 0)
    slider:SetSize(12, 238)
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
    local ruleScroll = 0
    local rowHeight = 34
    local Refresh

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
                options = nil
                RulesChanged(math.max(0, #rules * rowHeight - scroll:GetHeight()))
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
            options = GetSpellOptions(rules)
            Refresh(0)
        end
    end)
    action:SetPoint("BOTTOMLEFT", 16, 12)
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
                row.label:SetText(C_Spell.GetSpellName(spellID) or ("Spell ID " .. spellID))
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

        if options then
            title:SetText("Add Spell")
            hint:SetText(#options > 0 and "Choose a spell from your spellbook." or "No additional ranged spells found.")
            action:SetText("Back")
        else
            title:SetText("Spell Rules")
            hint:SetText(#rules > 0 and "Highest priority first. Check a rule to enable it." or "No rules. Add a spell to show the indicator.")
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
        Refresh(0)
    end)
    editor:SetScript("OnHide", function(self)
        self:Hide()
    end)
    return editor
end

-- Settings
function addon.RegisterSettings(db, ApplyAppearance, UpdateRange, OnRulesChanged)
    local defaults = addon.defaults
    local category, layout =
    Settings.RegisterVerticalLayoutCategory("MinimalRange")

    local function OnSettingChanged()
        ApplyAppearance()
        UpdateRange()
    end

    -- Helper for registering settings
    local function RegisterSetting(key, name)
        local setting = Settings.RegisterAddOnSetting(
            category,
            "MinimalRange_" .. key,
            key,
            db,
            type(defaults[key]),
            name,
            defaults[key]
        )

        setting:SetValueChangedCallback(OnSettingChanged)

        return setting
    end

    -- Enabled checkbox
    Settings.CreateCheckbox(
        category,
        RegisterSetting("enabled", "Enable indicator"),
        "Show the range indicator next to your target."
    )

    local editor
    layout:AddInitializer(CreateSettingsButtonInitializer(
        "Spell rules",
        "Manage Spell Rules",
        function()
            editor = editor or CreateRuleEditor(db, OnRulesChanged)
            editor:Show()
        end,
        "Choose which spells to track and set their priority and colors.",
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
    local function AddColorPicker(key, name, tooltip)
        local initializer = CreateSettingsButtonInitializer(
            name,
            "Choose color",
            function()
                OpenColorPicker(db, key, UpdateRange)
            end,
            tooltip,
            true
        )

        layout:AddInitializer(initializer)
    end

    AddColorPicker(
        "outOfRangeColor",
        "Out-of-range color",
        "Indicator color when the target is outside range."
    )
    Settings.RegisterAddOnCategory(category)

    -- Slash command for opening settings
    SLASH_MINIMALRANGE1 = "/mr"
    SLASH_MINIMALRANGE2 = "/minimalrange"

    SlashCmdList["MINIMALRANGE"] = function()
        Settings.OpenToCategory(category:GetID())
    end
end
