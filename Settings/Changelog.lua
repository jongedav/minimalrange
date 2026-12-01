local addonName, addon = ...

local function PopulateChangelog(page)
    local installedVersion = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    installedVersion:SetPoint("TOPLEFT", 25, -12)
    local version = C_AddOns.GetAddOnMetadata(addonName, "Version") or UNKNOWN
    installedVersion:SetText("Installed version: " .. version)

    local scroll = CreateFrame("ScrollFrame", nil, page)
    scroll:SetPoint("TOPLEFT", 25, -38)
    scroll:SetPoint("BOTTOMRIGHT", -28, 12)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)

    local scrollBar = CreateFrame("EventFrame", nil, page, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 8, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 8, 0)
    ScrollUtil.InitScrollFrameWithScrollBar(scroll, scrollBar)

    local rows = {}
    local function AddRow(text, font, indent, gap)
        local label = content:CreateFontString(nil, "ARTWORK", font)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(true)
        label:SetText(text)
        rows[#rows + 1] = {label = label, indent = indent, gap = gap}
        return label
    end

    for index, release in ipairs(addon.Changelog) do
        AddRow(release.version, "GameFontNormal", 0, index == 1 and 0 or 12)
        for _, change in ipairs(release) do
            local label = AddRow(change, "GameFontHighlight", 12, 4)
            local bullet = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            bullet:SetPoint("TOPRIGHT", label, "TOPLEFT", -5, 0)
            bullet:SetText("•")
        end
    end

    local function Layout(_, width, height)
        if width <= 12 or height <= 0 then
            return
        end
        content:SetWidth(width)
        local y = 0
        for _, row in ipairs(rows) do
            y = y + row.gap
            local label = row.label
            label:SetWidth(width - row.indent)
            label:SetPoint("TOPLEFT", content, "TOPLEFT", row.indent, -y)
            y = y + label:GetStringHeight()
        end
        local contentHeight = y + 4
        content:SetHeight(math.max(height, contentHeight))
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()))
        scrollBar:SetShown(contentHeight > height)
    end

    scroll:SetScript("OnSizeChanged", Layout)
    Layout(scroll, scroll:GetSize())
end

function addon.Settings.RegisterChangelog(root)
    local page = CreateFrame("Frame")
    page:Hide()
    page:SetScript("OnShow", function(self)
        self:SetScript("OnShow", nil)
        PopulateChangelog(self)
    end)
    Settings.RegisterCanvasLayoutSubcategory(root, page, "Changelog")
end
