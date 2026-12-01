local addonName, addon = ...

local display = {}
addon.Display = display

local pool = {}

local texturePath = "Interface\\AddOns\\" .. addonName .. "\\Textures\\"
local shapeTextures = {
    ellipse = texturePath .. "Ellipse.tga",
    diamond = texturePath .. "Diamond.tga",
}
local borderCutouts = {
    ellipse = texturePath .. "EllipseCutout.tga",
    diamond = texturePath .. "DiamondCutout.tga",
}

-- Each strip uses two fill corners plus offsets in multiples of the border width.
-- The top and bottom own the corners; the sides span only the fill height.
local borderStrips = {
    {"TOPLEFT", -1, 1, "TOPRIGHT", 1, 0},
    {"BOTTOMLEFT", -1, 0, "BOTTOMRIGHT", 1, -1},
    {"TOPLEFT", -1, 0, "BOTTOMLEFT", 0, 0},
    {"TOPRIGHT", 0, 0, "BOTTOMRIGHT", 1, 0},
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

function display.CreateIndicator(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:Hide()

    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(frame)

    return {frame = frame, texture = texture}
end

local function ApplyBorder(indicator, db)
    local frame = indicator.frame
    local outline, strips = indicator.outline, indicator.strips
    local asset = db.showBorder and shapeTextures[indicator.shape]
    if outline and not asset then
        outline:Hide()
    end
    if strips and (not db.showBorder or asset) then
        for _, strip in ipairs(strips) do
            strip:Hide()
        end
    end
    if not db.showBorder then
        return
    end

    local width = db.borderWidth
    local r, g, b = unpack(db.borderColor)
    if asset then
        local cutout = indicator.cutout
        if not outline then
            outline = frame:CreateTexture(nil, "BACKGROUND")
            cutout = frame:CreateMaskTexture()
            cutout:SetPoint("CENTER", frame)
            outline:SetPoint("CENTER", frame)
            outline:AddMaskTexture(cutout)
            indicator.outline, indicator.cutout = outline, cutout
        end
        if indicator.outlineShape ~= indicator.shape then
            outline:SetTexture(asset)
            cutout:SetTexture(borderCutouts[indicator.shape], "CLAMP", "CLAMP")
            indicator.outlineShape = indicator.shape
        end
        outline:SetSize(db.width + 2 * width, db.height + 2 * width)
        -- The inverse fill occupies the middle half of each axis in the mask.
        -- Opaque padding lets the outline extend past the edges of the fill.
        cutout:SetSize(2 * db.width, 2 * db.height)
        outline:SetVertexColor(r, g, b, 1)
        outline:Show()
    else
        if not strips then
            strips = {}
            for i = 1, #borderStrips do
                strips[i] = frame:CreateTexture(nil, "BACKGROUND")
            end
            indicator.strips = strips
        end
        for i, placement in ipairs(borderStrips) do
            local strip = strips[i]
            local from, x1, y1, to, x2, y2 = unpack(placement)
            strip:ClearAllPoints()
            strip:SetPoint("TOPLEFT", frame, from, x1 * width, y1 * width)
            strip:SetPoint("BOTTOMRIGHT", frame, to, x2 * width, y2 * width)
            strip:SetColorTexture(r, g, b, 1)
            strip:Show()
        end
    end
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
    ApplyBorder(indicator, db)
end

function display.Acquire(_, plate, db)
    local indicator = table.remove(pool)
    if not indicator then
        indicator = display.CreateIndicator(UIParent)
        -- Stay above gameplay nameplates without competing with HIGH-strata Settings.
        indicator.frame:SetFrameStrata("MEDIUM")
    end
    indicator.plate = plate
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
    indicator.plate, indicator.anchor = nil, nil
    indicator.r, indicator.g, indicator.b = nil, nil, nil
    pool[#pool + 1] = indicator
end
