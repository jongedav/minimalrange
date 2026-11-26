local _, addon = ...

local display = {}
addon.Display = display

local indicator = CreateFrame("Frame", nil, UIParent)

indicator:SetFrameStrata("HIGH")
indicator:Hide()

local texture = indicator:CreateTexture(nil, "ARTWORK")
texture:SetAllPoints(indicator)

local currentPlate
local lastR, lastG, lastB

function display.ApplyAppearance(db)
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

function display.SetPlate(plate, db)
    if plate ~= currentPlate then
        currentPlate = plate
        if plate then
            display.ApplyAppearance(db)
        end
    end
end

function display.Hide()
    if indicator:IsShown() then
        indicator:Hide()
    end
end

function display.Show(color)
    local r, g, b = color[1], color[2], color[3]
    if r ~= lastR or g ~= lastG or b ~= lastB then
        texture:SetColorTexture(r, g, b, 1)
        lastR, lastG, lastB = r, g, b
    end

    if not indicator:IsShown() then
        indicator:Show()
    end
end
