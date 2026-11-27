local _, addon = ...

local display = {}
addon.Display = display

local pool = {}

local function CreateIndicator()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("HIGH")
    frame:Hide()

    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(frame)

    return {frame = frame, texture = texture}
end

function display.ApplyAppearance(indicator, db)
    local frame = indicator.frame
    if indicator.width ~= db.width or indicator.height ~= db.height then
        frame:SetSize(db.width, db.height)
        indicator.width, indicator.height = db.width, db.height
    end
    if indicator.anchor ~= indicator.plate
        or indicator.offsetX ~= db.offsetX or indicator.offsetY ~= db.offsetY
    then
        frame:ClearAllPoints()
        frame:SetPoint("LEFT", indicator.plate, "RIGHT", db.offsetX, db.offsetY)
        indicator.anchor = indicator.plate
        indicator.offsetX, indicator.offsetY = db.offsetX, db.offsetY
    end
end

function display.Acquire(unit, plate, db)
    local indicator = table.remove(pool) or CreateIndicator()
    indicator.unit, indicator.plate = unit, plate
    display.ApplyAppearance(indicator, db)
    return indicator
end

function display.SetColor(indicator, color)
    local frame = indicator.frame
    if not color then
        if frame:IsShown() then
            frame:Hide()
        end
        return
    end

    local r, g, b = color[1], color[2], color[3]
    if r ~= indicator.r or g ~= indicator.g or b ~= indicator.b then
        indicator.texture:SetColorTexture(r, g, b, 1)
        indicator.r, indicator.g, indicator.b = r, g, b
    end
    if not frame:IsShown() then
        frame:Show()
    end
end

function display.Release(indicator)
    display.SetColor(indicator, nil)
    indicator.frame:ClearAllPoints()
    indicator.unit, indicator.plate, indicator.anchor = nil, nil, nil
    indicator.r, indicator.g, indicator.b = nil, nil, nil
    pool[#pool + 1] = indicator
end
