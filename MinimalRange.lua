
local ADDON_NAME = ...

-- Configuration
local UPDATE_INTERVAL = 0.1

local defaults = {
    enabled = true,
    width = 6,
    height = 14,
    offsetX = 6,
    offsetY = 0,

    spellID = 100, -- Charge

    inRangeColor = {1, 1, 1},
    outOfRangeColor = {0.27, 0.27, 0.27},
}

local db

-- Create indicator
local indicator = CreateFrame("Frame", nil, UIParent)

indicator:SetFrameStrata("HIGH")
indicator:Hide()

local texture = indicator:CreateTexture(nil, "ARTWORK")
texture:SetAllPoints(indicator)

local currentPlate = nil

-- Apply appearance settings
local function ApplyAppearance()
    indicator:SetSize(db.width, db.height)

    indicator:ClearAllPoints()

    if currentPlate then
        indicator:SetPoint(
            "LEFT",
            currentPlate,
            "RIGHT",
            db.offsetX,
            db.offsetY
        )
    end
end

-- Range detection
local function UpdateRange()
    if not db.enabled then
        indicator:Hide()
        return
    end

    local plate = C_NamePlate.GetNamePlateForUnit("target")

    if not plate then
        currentPlate = nil
        indicator:Hide()
        return
    end

    if plate ~= currentPlate then
        currentPlate = plate
        ApplyAppearance()
    end

    local inRange = C_Spell.IsSpellInRange(db.spellID, "target")

    if issecretvalue and issecretvalue(inRange) then
        indicator:Hide()
        return
    end

    if inRange == nil then
        indicator:Hide()
        return
    end

    local color

    if inRange then
        color = db.inRangeColor
    else
        color = db.outOfRangeColor
    end

    texture:SetColorTexture(
        color[1],
        color[2],
        color[3],
        1
    )

    indicator:Show()
end


local function GetSpellOptions()
    local container = Settings.CreateControlTextContainer()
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

    -- Preserve the current selection if it is unavailable.
    if not seen[db.spellID] then
        local name = C_Spell.GetSpellName(db.spellID)
            or tostring(db.spellID)

        container:Add(db.spellID, name .. " (Unavailable)")
    end

    for _, spell in ipairs(spells) do
        container:Add(spell.id, spell.name)
    end

    return container:GetData()
end


local function OpenColorPicker(key)
    local color = db[key]

    local previousColor = {
        color[1],
        color[2],
        color[3],
    }

    local function OnColorChanged()
        local r, g, b = ColorPickerFrame:GetColorRGB()

        db[key] = {r, g, b}

        UpdateRange()
    end

    local function OnCancel()
        db[key] = previousColor

        UpdateRange()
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


-- Settings
local function RegisterSettings()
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

    Settings.CreateDropdown(
        category,
        RegisterSetting("spellID", "Tracked spell"),
        GetSpellOptions,
        "Select the spell whose range will be checked."
    )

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
                OpenColorPicker(key)
            end,
            tooltip,
            true
        )

        layout:AddInitializer(initializer)
    end

    AddColorPicker(
        "inRangeColor",
        "In-range color",
        "Indicator color when the target is within range."
    )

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

-- Initialization
local function Initialize()
    MinimalRangeDB = MinimalRangeDB or {}
    db = MinimalRangeDB

    -- Fill missing settings with defaults
    for key, value in pairs(defaults) do
        for key, value in pairs(defaults) do
            if db[key] == nil then
                if type(value) == "table" then
                    db[key] = CopyTable(value)
                else
                    db[key] = value
                end
            end
        end
    end

    ApplyAppearance()
    RegisterSettings()

    C_Timer.NewTicker(UPDATE_INTERVAL, UpdateRange)
end

-- Wait until saved variables are loaded
local events = CreateFrame("Frame")

events:RegisterEvent("ADDON_LOADED")

events:SetScript("OnEvent", function(self, event, addon)
    if addon == ADDON_NAME then
        Initialize()
        self:UnregisterEvent("ADDON_LOADED")
    end
end)
