if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local Map = C_Map
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max

local function Fraction(size)
    local file = 16
    while file < size do file = file * 2 end
    return size / file
end

function ns.CreateCanvas(view, navigate, waypoint)
    local canvas = CreateFrame("Frame", nil, view)
    local width, height = view:GetSize()
    local tiles, used, terrain, shown = {}, 0, {}, 0
    local zoom, left, top = 1, 0, 0
    local map, art, files, moving, grid, gx, gy, gw, gh
    local start, goal, focusX, focusY, cursorX, cursorY
    local animation = canvas:CreateAnimationGroup()
    local motion = animation and animation:CreateAnimation("Animation")
    canvas.pins = {}
    view:SetClipsChildren(true)
    canvas:EnableMouse(true)
    canvas:EnableMouseWheel(true)
    canvas:RegisterForDrag("LeftButton")

    -- Only materialize the visible minimap tiles. At continent scale the
    -- painted map remains visible until an individual tile is discernible.
    local function Landscape()
        local n = 0
        if grid and canvas.terrain and gw * gh <= 240 * zoom * zoom then
            local tw, th = width * zoom / gw, height * zoom / gh
            local x0, y0 = gx + left / tw, gy + top / th
            for y = floor(y0), ceil(y0 + height / th) - 1 do
                for x = floor(x0), ceil(x0 + width / tw) - 1 do
                    local file = grid[y * 64 + x]
                    if file and x >= 0 and x < 64 then
                        n = n + 1
                        local tile = terrain[n]
                        if not tile then
                            tile = canvas:CreateTexture(nil, "OVERLAY")
                            tile:SetSnapToPixelGrid(false)
                            tile:SetTexelSnappingBias(0)
                            terrain[n] = tile
                        end
                        if tile.file ~= file then
                            tile:SetTexture(file, nil, nil, "TRILINEAR")
                            tile.file = file
                        end
                        tile:SetSize(tw + .15, th + .15)
                        tile:ClearAllPoints()
                        tile:SetPoint("TOPLEFT", (x - gx) * tw, -(y - gy) * th)
                        tile:Show()
                    end
                end
            end
        end
        for i = n + 1, shown do terrain[i]:Hide() end
        shown = n
    end

    local function Position(x, y)
        left = max(0, min(width * (zoom - 1), x))
        top = max(0, min(height * (zoom - 1), y))
        canvas:ClearAllPoints()
        canvas:SetPoint("TOPLEFT", view, "TOPLEFT", -left, top)
        Landscape()
        if canvas.onZoom then canvas.onZoom(zoom, shown > 0) end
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
        if canvas.route then canvas.route:Resize() end
        if canvas.waypoint and canvas.waypoint:IsShown() then
            local p = canvas.waypoint
            p:ClearAllPoints()
            p:SetPoint("BOTTOM", canvas, "TOPLEFT", p.x * w, -p.y * h)
        end
        if canvas.player and canvas.player.x then
            canvas.player:ClearAllPoints()
            canvas.player:SetPoint("CENTER", canvas, "TOPLEFT", canvas.player.x * w, -canvas.player.y * h)
        end
    end

    local function Paint(ids, x, y, w, h, first)
        local tw, th = art.tileWidth, art.tileHeight
        local cols = ceil(w / tw)
        for i = first or 1, #ids do
            local k = i - (first or 1)
            local dx, dy = k % cols * tw, floor(k / cols) * th
            local pw, ph = min(tw, w - dx), min(th, h - dy)
            if pw > 0 and ph > 0 then
                used = used + 1
                local t = tiles[used] or canvas:CreateTexture()
                tiles[used] = t
                t.x, t.y = (x + dx) / art.layerWidth, (y + dy) / art.layerHeight
                t.w, t.h = pw / art.layerWidth, ph / art.layerHeight
                t:SetDrawLayer(first and "ARTWORK" or "BACKGROUND")
                t:SetTexture(ids[i], nil, nil, "TRILINEAR")
                t:SetTexCoord(0, first and Fraction(pw) or pw / tw, 0, first and Fraction(ph) or ph / th)
                t:Show()
            end
        end
    end

    local function Stop()
        if animation then animation:Stop() end
        goal, moving = nil, nil
        canvas:SetScript("OnUpdate", nil)
    end

    function canvas:Redraw()
        if not map then return end
        for i = 1, used do tiles[i]:Hide() end
        used = 0
        Paint(files, 0, 0, art.layerWidth, art.layerHeight)
        local overlays = ns.MapRevealData and ns.MapRevealData[Map.GetMapArtID(map)]
        self.canReveal = overlays ~= nil
        local known = {}
        for _, t in ipairs(C_MapExplorationInfo.GetExploredMapTextures(map) or {}) do
            if not t.isShownByMouseOver and t.fileDataIDs[1] then
                known[t.fileDataIDs[1]] = true
                Paint(t.fileDataIDs, t.offsetX, t.offsetY, t.textureWidth, t.textureHeight, 1)
            end
        end
        if self.reveal and overlays then
            for _, t in ipairs(overlays) do
                if not known[t[5]] then Paint(t, t[3], t[4], t[1], t[2], 5) end
            end
        end
        Layout()
        Position(left, top)
    end

    function canvas:SetLandscape(enabled)
        self.terrain = enabled
        if enabled and grid and gw * gh > 240 * zoom * zoom then
            local p = self.player
            self:Focus(p.x or .5, p.y or .5, ceil(math.sqrt(gw * gh / 220)))
        else
            Position(left, top)
        end
    end

    function canvas:Visit(id)
        local layers = Map.GetMapArtLayers(id)
        local base = layers and layers[1] and Map.GetMapArtLayerTextures(id, 1)
        if not base or not base[1] then return false end
        Stop()
        map, art, files, zoom, left, top = id, layers[1], base, 1, 0, 0
        if ns.Terrain then grid, gx, gy, gw, gh = ns.Terrain(id) end
        self.canTerrain = grid ~= nil
        self:Redraw()
        return true
    end

    function canvas:Focus(x, y, factor)
        Stop()
        zoom = max(zoom, factor or 2)
        Layout()
        Position(width * (x * zoom - 0.5), height * (y * zoom - 0.5))
    end

    function canvas:Cursor()
        local x, y = GetCursorPosition()
        local s = canvas:GetEffectiveScale()
        return (x / s - canvas:GetLeft()) / canvas:GetWidth(), (canvas:GetTop() - y / s) / canvas:GetHeight()
    end

    local function Step(progress)
        zoom = start + (goal - start) * (1 - (1 - progress)^3)
        Layout()
        Position(focusX * width * zoom - cursorX, focusY * height * zoom - cursorY)
    end
    if motion then
        motion:SetDuration(.16)
        motion:SetScript("OnUpdate", function(self) Step(self:GetProgress()) end)
        animation:SetScript("OnFinished", function() Step(1); goal = nil end)
    end

    canvas:SetScript("OnMouseWheel", function(_, delta)
        if moving then return end
        if animation then animation:Stop() end
        focusX, focusY = canvas:Cursor()
        cursorX, cursorY = focusX * width * zoom - left, focusY * height * zoom - top
        start, goal = zoom, max(1, min(64, (goal or zoom) * 1.5 ^ delta))
        if motion then animation:Play() else Step(1); goal = nil end
    end)
    local function Drag()
        local x, y = GetCursorPosition()
        local scale = canvas:GetEffectiveScale()
        Position(left - (x - cursorX) / scale, top + (y - cursorY) / scale)
        cursorX, cursorY = x, y
    end
    canvas:SetScript("OnDragStart", function()
        if zoom <= 1 then return end
        Stop()
        moving = true
        cursorX, cursorY = GetCursorPosition()
        canvas:SetScript("OnUpdate", Drag)
    end)
    canvas:SetScript("OnDragStop", Stop)
    canvas:SetScript("OnHide", Stop)
    canvas:SetScript("OnMouseUp", function(_, button)
        if moving or not map then return end
        local x, y = canvas:Cursor()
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
