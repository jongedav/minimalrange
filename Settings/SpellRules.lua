local _, addon = ...
local ui = addon.Settings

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

local function CreateRuleEditor(editor, rules, rankSetting, OnRulesChanged)
    local description = editor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", 12, -2)
    description:SetText("Spell rules are saved separately for each character.")

    local explanation = editor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    explanation:SetPoint("TOPLEFT", 12, -19)
    explanation:SetPoint("TOPRIGHT", -36, -19)
    explanation:SetJustifyH("LEFT")
    local hint = editor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 12, -77)
    hint:SetPoint("TOPRIGHT", -36, -77)
    hint:SetJustifyH("LEFT")

    local viewport = 204
    local rowHeight = 34
    local scroll = CreateFrame("ScrollFrame", nil, editor)
    scroll:SetPoint("TOPLEFT", 12, -97)
    scroll:SetPoint("TOPRIGHT", -36, -97)
    scroll:SetHeight(viewport)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, viewport)
    scroll:SetScrollChild(content)

    scroll:SetScript("OnSizeChanged", function(_, width)
        content:SetWidth(math.max(1, width))
    end)
    content:SetWidth(math.max(1, scroll:GetWidth()))

    local scrollBar = CreateFrame("EventFrame", nil, editor, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -2)
    scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 2)
    ScrollUtil.InitScrollFrameWithScrollBar(scroll, scrollBar)
    scroll:SetPanExtent(2 * rowHeight)

    local ruleRows, spellRows = {}, {}
    local options
    local spellbook
    local spellLabels = {}
    local ruleScroll = 0
    local Refresh

    local function RefreshSpellbook()
        spellbook = GetSpellOptions()
        wipe(spellLabels)
        for _, spell in ipairs(spellbook) do
            spellLabels[spell.id] = spell.name
        end
    end

    local function FilterSpellOptions()
        options = {}
        for _, spell in ipairs(spellbook) do
            if (not rankSetting:GetValue() or not spell.lowRank) and not HasSpell(rules, spell.id) then
                options[#options + 1] = spell
            end
        end
    end

    local headings = CreateFrame("Frame", nil, editor)
    headings:SetPoint("BOTTOMLEFT", scroll, "TOPLEFT")
    headings:SetPoint("BOTTOMRIGHT", scroll, "TOPRIGHT")
    headings:SetHeight(18)
    local function AddHeading(text, offset)
        local heading = headings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        heading:SetPoint("CENTER", headings, "RIGHT", offset, 0)
        heading:SetText(text)
    end
    AddHeading("Enabled", -246)
    AddHeading("Color", -206)
    AddHeading("Combat", -123)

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
        row:SetHeight(rowHeight)
        row:SetPoint("TOPLEFT", 0, -(index - 1) * rowHeight)
        row:SetPoint("TOPRIGHT", 0, -(index - 1) * rowHeight)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(24, 24)
        row.icon:SetPoint("LEFT", 4, 0)
        row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        row.label:SetMaxLines(1)
        return row
    end

    local function SetTooltip(frame, text, anchor)
        frame:EnableMouseMotion(true)
        frame:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
            GameTooltip:SetText(type(text) == "function" and text() or text)
            GameTooltip:Show()
        end)
        frame:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then
                GameTooltip:Hide()
            end
        end)
    end

    local function AddNameTooltip(row)
        local region = CreateFrame("Frame", nil, row)
        region:SetAllPoints(row.label)
        SetTooltip(region, function() return row.label:GetText() end)
    end

    local function CreateMoveButton(row, tooltip, direction, onClick)
        local button = CreateFrame("Button", nil, row)
        button:SetSize(19, 19)
        local atlas = "UI-ScrollBar-Scroll" .. direction .. "Button-"
        button:SetNormalAtlas(atlas .. "Up")
        button:SetPushedAtlas(atlas .. "Down")
        button:SetDisabledAtlas(atlas .. "Disabled")
        button:SetHighlightAtlas(atlas .. "Highlight", "ADD")
        button:SetScript("OnClick", onClick)
        SetTooltip(button, tooltip)
        return button
    end

    local function CreateRuleRow(index)
        local row = CreateRow(index)

        row.enabled = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.enabled:SetPoint("CENTER", row, "RIGHT", -246, 0)
        row.label:SetPoint("RIGHT", row.enabled, "LEFT", -6, 0)
        AddNameTooltip(row)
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
        color:SetPoint("CENTER", row, "RIGHT", -206, 0)
        SetTooltip(color, "Choose color")
        row.swatch = color:CreateTexture(nil, "ARTWORK")
        row.swatch:SetPoint("CENTER")
        row.swatch:SetSize(18, 12)

        row.combat = CreateFrame("DropdownButton", nil, row, "WowStyle2DropdownTemplate")
        row.combat:SetSize(126, 25)
        row.combat:SetPoint("CENTER", row, "RIGHT", -123, 0)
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

        row.up = CreateMoveButton(row, "Move up in priority", "Up", function() MoveRule(index, -1) end)
        row.up:SetPoint("CENTER", row, "RIGHT", -49, 0)
        row.down = CreateMoveButton(row, "Move down in priority", "Down", function() MoveRule(index, 1) end)
        row.down:SetPoint("CENTER", row, "RIGHT", -30, 0)
        local remove = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
        remove:SetSize(18, 18)
        remove:SetFrameLevel(row:GetFrameLevel() + 1)
        remove:SetPoint("RIGHT", 0, 0)
        SetTooltip(remove, "Remove spell rule")
        remove:SetScript("OnClick", function()
            table.remove(rules, index)
            RulesChanged()
        end)
        return row
    end

    local function CreateSpellRow(index)
        local row = CreateRow(index)
        local add = CreateButton(row, "Add", 48, function()
            local spell = options and options[index]
            if spell and not HasSpell(rules, spell.id) then
                rules[#rules + 1] = addon.NewSpellRule(spell.id)
                table.remove(options, index)
                ruleScroll = math.max(0, #rules * rowHeight - viewport)
                RulesChanged()
            end
        end)
        add:SetPoint("RIGHT")
        row.label:SetPoint("RIGHT", add, "LEFT", -6, 0)
        AddNameTooltip(row)
        return row
    end

    local action = CreateButton(editor, "Add Spell", 104, function()
        if options then
            options = nil
            Refresh(ruleScroll)
        else
            ruleScroll = scroll:GetVerticalScroll()
            RefreshSpellbook()
            FilterSpellOptions()
            Refresh(0)
        end
    end)
    action:SetPoint("TOPLEFT", 12, -49)

    local highestRank = CreateFrame("CheckButton", nil, editor, "UICheckButtonTemplate")
    highestRank:SetPoint("LEFT", action, "RIGHT", 16, 0)
    highestRank.Text:SetText("Highest known rank only")
    highestRank:SetScript("OnClick", function(self)
        rankSetting:SetValue(not not self:GetChecked())
    end)
    rankSetting:SetValueChangedCallback(function()
        if options then
            FilterSpellOptions()
            Refresh(0)
        end
    end)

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
            highestRank:SetChecked(rankSetting:GetValue())
            explanation:SetText("Add spells from your spellbook, then select Done.")
            if #options > 0 then
                hint:SetText("")
            elseif rankSetting:GetValue() then
                hint:SetText("No matching spells. Uncheck Highest known rank only to see any lower ranks.")
            else
                hint:SetText("No more ranged spells to add. Select Done to edit your rules.")
            end
            action:SetText("Done")
        else
            explanation:SetText("The first enabled spell in range that matches your combat state determines the indicator color.")
            hint:SetText(#rules == 0 and "No rules yet. Use Add Spell to choose a spell you know." or "")
            action:SetText("Add Spell")
        end

        local height = math.max(viewport, #entries * rowHeight)
        local maximum = height - viewport
        position = math.min(position or scroll:GetVerticalScroll(), maximum)
        content:SetHeight(height)
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(position)
        scrollBar:SetShown(maximum > 0)
    end

    local function ShowRuleList()
        options = nil
        RefreshSpellbook()
        Refresh(0)
    end
    editor:SetScript("OnShow", ShowRuleList)
    return ShowRuleList
end

function ui.RegisterSpellRules(category, layout, accountDB, characterDB, OnRulesChanged, OnFallbackChanged)
    local editor = CreateFrame("Frame")
    editor:Hide()
    -- The rank filter lives beside Add Spell, but is still registered so
    -- Blizzard's Defaults button resets it alongside the fallback color.
    local rankSetting = ui.RegisterSetting(category, accountDB, "highestSpellRankOnly", "Highest known rank only")
    local ShowRuleList = CreateRuleEditor(editor, characterDB.spellRules, rankSetting, OnRulesChanged)
    layout:AddInitializer(Settings.CreateElementInitializer("MinimalRangeSpellRulesSectionTemplate", {
        name = "Spell priority",
        content = editor,
    }))

    local function ToHex(color)
        return CreateColor(color[1], color[2], color[3], 1):GenerateHexColor()
    end

    local defaultColor = addon.defaults.outOfRangeColor
    local defaultHex = ToHex(defaultColor)
    local outOfRangeColor = Settings.RegisterProxySetting(
        category, "MinimalRange_outOfRangeColor", "string", "Out-of-range color", defaultHex,
        function() return ToHex(accountDB.outOfRangeColor) end,
        function(value)
            accountDB.outOfRangeColor = {CreateColorFromHexString(value):GetRGB()}
            OnFallbackChanged()
        end
    )
    Settings.CreateColorSwatch(
        category, outOfRangeColor,
        "Shown when at least one spell can be checked but none are in range. If no spell returns a usable result, no indicator is shown."
    )

    -- The spell array isn't a native setting. Reset it in place so the
    -- editor and live range logic keep referencing the same table.
    local function ResetRules()
        wipe(characterDB.spellRules)
        accountDB.outOfRangeColor = CopyTable(defaultColor)
        if editor:IsVisible() then
            ShowRuleList()
        end
        OnRulesChanged()
    end

    EventRegistry:RegisterCallback("Settings.CategoryDefaulted", function(_, defaultedCategory)
        if defaultedCategory == category then
            ResetRules()
        end
    end)
    EventRegistry:RegisterCallback("Settings.Defaulted", ResetRules)
end
