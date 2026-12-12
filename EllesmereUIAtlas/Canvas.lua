if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local Map = C_Map

local function Fraction(size)
    local file = 16
    while file < size do file = file * 2 end
    return size / file
end

function ns.CreateCanvas(view, navigate, waypoint)
    local canvas = CreateFrame("Frame", nil, view)
    local width, height = view:GetSize()
    local tiles, used = {}, 0
    local zoom, left, top = 1, 0, 0
    local map, art, moving
    view:SetClipsChildren(true)
    canvas:EnableMouse(true)
    canvas:EnableMouseWheel(true)
    canvas:SetMovable(true)
    canvas:RegisterForDrag("LeftButton")

    local function Position(x, y)
        left = math.max(0, math.min(width * (zoom - 1), x))
        top = math.max(0, math.min(height * (zoom - 1), y))
        canvas:ClearAllPoints()
        canvas:SetPoint("TOPLEFT", view, "TOPLEFT", -left, top)
    end

    local function Layout()
        local w, h = width * zoom, height * zoom
        canvas:SetSize(w, h)
        for i = 1, used do
            local t = tiles[i]
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", t.x * w, -t.y * h)
            t:SetSize(t.w * w, t.h * h)
        end
        for _, pin in ipairs(canvas.pins) do
            if pin:IsShown() then
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", canvas, "TOPLEFT", pin.x * w, -pin.y * h)
            end
        end
    end

    local function Paint(files, x, y, w, h, overlay)
        local tw, th = art.tileWidth, art.tileHeight
        local cols = math.ceil(w / tw)
        for i, file in ipairs(files) do
            local dx, dy = (i - 1) % cols * tw, math.floor((i - 1) / cols) * th
            local pw, ph = math.min(tw, w - dx), math.min(th, h - dy)
            if pw > 0 and ph > 0 then
                used = used + 1
                local t = tiles[used] or canvas:CreateTexture()
                tiles[used] = t
                t.x, t.y = (x + dx) / art.layerWidth, (y + dy) / art.layerHeight
                t.w, t.h = pw / art.layerWidth, ph / art.layerHeight
                t:SetDrawLayer(overlay and "ARTWORK" or "BACKGROUND")
                t:SetTexture(file, nil, nil, "TRILINEAR")
                t:SetTexCoord(0, overlay and Fraction(pw) or pw / tw, 0, overlay and Fraction(ph) or ph / th)
                t:Show()
            end
        end
    end

    local function Stop()
        if not moving then return end
        moving = false
        canvas:StopMovingOrSizing()
        Position(view:GetLeft() - canvas:GetLeft(), canvas:GetTop() - view:GetTop())
    end

    canvas.pins = {}
    function canvas:Visit(id)
        local layers = Map.GetMapArtLayers(id)
        local files = layers and layers[1] and Map.GetMapArtLayerTextures(id, 1)
        if not files or not files[1] then return false end
        Stop()
        map, art, zoom = id, layers[1], 1
        for i = 1, used do tiles[i]:Hide() end
        used = 0
        Paint(files, 0, 0, art.layerWidth, art.layerHeight)
        for _, tile in ipairs(C_MapExplorationInfo.GetExploredMapTextures(id) or {}) do
            if not tile.isShownByMouseOver then
                Paint(tile.fileDataIDs, tile.offsetX, tile.offsetY, tile.textureWidth, tile.textureHeight, true)
            end
        end
        Layout()
        Position(0, 0)
        return true
    end

    function canvas:Focus(x, y)
        zoom = math.max(zoom, 2)
        Layout()
        canvas.updatePlayer()
        Position(width * (x * zoom - 0.5), height * (y * zoom - 0.5))
    end

    local function Cursor()
        local x, y = GetCursorPosition()
        local s = canvas:GetEffectiveScale()
        return (x / s - canvas:GetLeft()) / canvas:GetWidth(), (canvas:GetTop() - y / s) / canvas:GetHeight()
    end
    canvas:SetScript("OnMouseWheel", function(_, delta)
        if moving then return end
        local x, y = Cursor()
        local old = zoom
        zoom = math.max(1, math.min(5, zoom + delta * 0.5))
        Layout()
        if map then canvas.updatePlayer() end
        Position(left + x * width * (zoom - old), top + y * height * (zoom - old))
    end)
    canvas:SetScript("OnDragStart", function()
        if zoom > 1 then
            moving = true
            canvas:StartMoving()
        end
    end)
    canvas:SetScript("OnDragStop", Stop)
    canvas:SetScript("OnHide", Stop)
    canvas:SetScript("OnMouseUp", function(_, button)
        if moving or not map then return end
        local x, y = Cursor()
        if x < 0 or y < 0 or x > 1 or y > 1 then return end
        if button == "RightButton" then
            navigate(Map.GetMapInfo(map).parentMapID)
        elseif IsShiftKeyDown() or (button == "LeftButton" and EllesmereUI.PlanTravelRoute and IsAltKeyDown()) then
            waypoint(x, y)
        else
            local child = Map.GetMapInfoAtPosition(map, x, y)
            if child and child.mapID ~= map then navigate(child.mapID) end
        end
    end)
    return canvas
end
