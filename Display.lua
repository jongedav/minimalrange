local addonName, addon = ...

local display = {}
addon.Display = display

local pool = {}

local texturePath = "Interface\\AddOns\\" .. addonName .. "\\Textures\\"
local shapeTextures = {
    ellipse = texturePath .. "Ellipse.tga",
    diamond = texturePath .. "Diamond.tga",
}

local anchorPoints = {
    left = {"RIGHT", "LEFT"},
    right = {"LEFT", "RIGHT"},
    top = {"BOTTOM", "TOP"},
    bottom = {"TOP", "BOTTOM"},
}

local function ApplyColor(indicator, r, g, b)
    if shapeTextures[indicator.shape] then
        indicator.texture:SetVertexColor(r, g, b, 1)
    else
        indicator.texture:SetColorTexture(r, g, b, 1)
    end
end

local function CreateIndicator()
    local frame = CreateFrame("Frame", nil, UIParent)
    -- Stay above gameplay nameplates without competing with HIGH-strata Settings.
    frame:SetFrameStrata("MEDIUM")
    frame:Hide()

    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(frame)

    return {frame = frame, texture = texture}
end

function display.ApplyAppearance(indicator, db)
    local frame = indicator.frame
    if indicator.shape ~= db.shape then
        local texture = indicator.texture
        local asset = shapeTextures[db.shape]
        indicator.shape = db.shape
        if asset then
            texture:SetTexture(asset)
        else
            texture:SetVertexColor(1, 1, 1, 1)
        end
        ApplyColor(indicator, indicator.r or 1, indicator.g or 1, indicator.b or 1)
    end
    if indicator.width ~= db.width or indicator.height ~= db.height then
        frame:SetSize(db.width, db.height)
        indicator.width, indicator.height = db.width, db.height
    end
    if indicator.anchor ~= indicator.plate
        or indicator.anchorSide ~= db.anchor
        or indicator.offsetX ~= db.offsetX or indicator.offsetY ~= db.offsetY
    then
        local points = anchorPoints[db.anchor] or anchorPoints.right
        frame:ClearAllPoints()
        frame:SetPoint(points[1], indicator.plate, points[2], db.offsetX, db.offsetY)
        indicator.anchor = indicator.plate
        indicator.anchorSide = db.anchor
        indicator.offsetX, indicator.offsetY = db.offsetX, db.offsetY
    end
    if indicator.opacity ~= db.opacity then
        frame:SetAlpha(db.opacity / 100)
        indicator.opacity = db.opacity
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
        ApplyColor(indicator, r, g, b)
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
