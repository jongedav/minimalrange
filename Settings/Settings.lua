local _, addon = ...

local ui = {}
addon.Settings = ui

function ui.RegisterSetting(category, db, key, name, OnChanged, default)
    if default == nil then
        default = addon.defaults[key]
    end
    local setting = Settings.RegisterAddOnSetting(
        category, "MinimalRange_" .. key, key, db, type(default), name, default
    )
    if OnChanged then
        setting:SetValueChangedCallback(OnChanged)
    end
    return setting
end

-- Blizzard's settings list recycles its rows. The embedded controls belong
-- to the page, not to a particular recycled host frame.
MinimalRangeSettingsSectionMixin = {}

-- The native swatch row evaluates its enabled state but leaves the button enabled.
MinimalRangeBorderColorSwatchMixin = {}

function MinimalRangeBorderColorSwatchMixin:SetButtonState(enabled)
    self.ColorSwatch:SetEnabled(enabled)
end

function MinimalRangeSettingsSectionMixin:Init(initializer)
    local data = initializer:GetData()
    local content = data.content
    self.minimalRangeContent = content
    content:SetParent(self)
    content:SetAllPoints(self)
    content:Show()
end

function MinimalRangeSettingsSectionMixin:Release()
    local content = self.minimalRangeContent
    if content then
        content:Hide()
        content:ClearAllPoints()
        content:SetParent(nil)
        self.minimalRangeContent = nil
    end
end

function addon.RegisterSettings(accountDB, characterDB, ApplyAppearance, UpdateRange, OnRulesChanged, OnDisplayModeChanged)
    local root = Settings.RegisterVerticalLayoutCategory("MinimalRange")
    ui.RegisterGeneral(root, accountDB, characterDB, UpdateRange, OnDisplayModeChanged)

    local spellRules, spellLayout = Settings.RegisterVerticalLayoutSubcategory(root, "Spell Rules")
    local appearance, appearanceLayout = Settings.RegisterVerticalLayoutSubcategory(root, "Appearance")

    local UpdatePreview = ui.RegisterAppearance(appearance, appearanceLayout, accountDB, characterDB, function()
        ApplyAppearance()
        UpdateRange()
    end)
    local RefreshSpellRulesEditor = ui.RegisterSpellRules(spellRules, spellLayout, accountDB, characterDB, function()
        OnRulesChanged()
        UpdatePreview()
    end, function()
        UpdateRange()
        UpdatePreview()
    end)

    ui.RegisterChangelog(root)
    Settings.RegisterAddOnCategory(root)

    SLASH_MINIMALRANGE1 = "/mr"
    SLASH_MINIMALRANGE2 = "/minimalrange"
    SlashCmdList["MINIMALRANGE"] = function()
        Settings.OpenToCategory(root:GetID())
    end
    return RefreshSpellRulesEditor
end
