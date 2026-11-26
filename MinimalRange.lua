
-- Configuration
local SPELL = "Charge"
local UPDATE_INTERVAL = 0.1

-- Create indicator
local indicator = CreateFrame("Frame", nil, UIParent)

indicator:SetSize(40, 6)
indicator:SetPoint("CENTER", UIParent, "CENTER", 0, -100)
indicator:Hide()

-- Create indicator texture
local texture = indicator:CreateTexture(nil, "ARTWORK")
texture:SetAllPoints(indicator)

-- Update indicator
local function UpdateRange()
    local inRange = C_Spell.IsSpellInRange(SPELL, "target")

    if issecretvalue and issecretvalue(inRange) then
        indicator:Hide()
        return
    end

    if inRange == nil then
        indicator:Hide()
        return
    end

    if inRange then
        texture:SetColorTexture(1, 1, 1, 1)
    else
        texture:SetColorTexture(0.27, 0.27, 0.27, 1)
    end

    indicator:Show()
end

-- Start polling
C_Timer.NewTicker(UPDATE_INTERVAL, UpdateRange)
