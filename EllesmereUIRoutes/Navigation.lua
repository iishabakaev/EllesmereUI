if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local E = EllesmereUI
if not E.IS_FOREVER then return end

local hud, mini, ticker, active, steps, edges, replan, lastMap, taxi
local atlas, atlasMap, native, provider, attached
local preview, previewPath
local Map = C_Map

local function Project(p, id)
    if p.map == id then return p.x, p.y end
    local info = Map.GetMapInfo(id)
    if not info or info.mapType > Enum.UIMapType.Continent then return end
    local l, r, t, b = Map.GetMapRectOnMap(p.map, id)
    if not l or r <= l or b <= t then return end
    local x, y = l + p.x * (r - l), t + p.y * (b - t)
    if x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end

local function Hover(pin)
    E.ShowWidgetTooltip(pin, pin.step.title .. "\n" .. pin.step.detail)
end

local function NewLayer(canvas, blizzard)
    local layer = CreateFrame("Frame", nil, canvas)
    layer:SetAllPoints()
    if blizzard then
        layer:SetFrameLevel(WorldMapFrame:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_MAP_LINK"))
    else
        layer:SetFrameLevel(canvas:GetFrameLevel() + 5)
    end
    local pins, lines = {}, {}
    local first
    function layer:PlayerPosition(id, x, y)
        if not first or first.map ~= id or not self:IsVisible() then return end
        first.x, first.y = x, y
        first:SetStartPoint("TOPLEFT", layer, x * canvas:GetWidth(), -y * canvas:GetHeight())
    end
    function layer:Resize()
        local w, h = canvas:GetSize()
        local scale = blizzard and canvas:GetScale() or 1
        for _, b in ipairs(pins) do
            if b:IsShown() then
                b:SetScale(1 / scale)
                b:ClearAllPoints()
                b:SetPoint("CENTER", canvas, "TOPLEFT", b.x * w * scale, -b.y * h * scale)
            end
        end
        for _, l in ipairs(lines) do
            if l:IsShown() then
                l:SetThickness(2 / scale)
                l:SetStartPoint("TOPLEFT", layer, l.x * w, -l.y * h)
                l:SetEndPoint("TOPLEFT", layer, l.tx * w, -l.ty * h)
            end
        end
    end
    function layer:Draw(id)
        local items = active and steps or not blizzard and preview
        if not items or not id then self:Hide(); return end
        local r, g, b = E.GetAccentColor()
        local used = 0
        for index, step in ipairs(items) do
            local x, y = Project(step.point, id)
            if x then
                used = used + 1
                local pin = pins[used]
                if not pin then
                    pin = CreateFrame("Frame", nil, self)
                    pin:SetSize(22, 22)
                    pin:SetMouseMotionEnabled(true)
                    pin:SetScript("OnEnter", Hover)
                    pin:SetScript("OnLeave", E.HideWidgetTooltip)
                    local fill = pin:CreateTexture(nil, "BACKGROUND")
                    fill:SetAllPoints()
                    fill:SetColorTexture(.02, .04, .06, .94)
                    pin.border = pin:CreateTexture(nil, "BORDER")
                    pin.border:SetPoint("BOTTOMLEFT")
                    pin.border:SetPoint("BOTTOMRIGHT")
                    pin.border:SetHeight(3)
                    pin.number = pin:CreateFontString(nil, "OVERLAY")
                    E.ApplyModuleFont(pin.number, E.GetFontPath("essentials"), 13, "essentials")
                    pin.number:SetPoint("CENTER", 0, 1)
                    pins[used] = pin
                end
                pin.x, pin.y, pin.step = x, y, step
                pin.number:SetText(index)
                if step.kind == "arrival" then pin.border:SetColorTexture(1, .7, .2, 1)
                else pin.border:SetColorTexture(r, g, b, 1) end
                pin:Show()
            end
        end
        for i = used + 1, #pins do pins[i]:Hide() end
        used = 0
        first = nil
        for i, edge in ipairs(active and edges or previewPath) do
            local x, y = Project(edge.from, id)
            local tx, ty = Project(edge.to, id)
            if x and tx and (x ~= tx or y ~= ty) and edge.kind ~= "hearth" then
                used = used + 1
                local line = lines[used] or self:CreateLine(nil, "ARTWORK")
                lines[used] = line
                line.x, line.y, line.tx, line.ty = x, y, tx, ty
                if i == 1 and edge.kind == "walk" and edge.from.map == id then
                    first, line.map = line, id
                end
                if edge.kind == "walk" or edge.kind == "road" then line:SetColorTexture(r, g, b, .9)
                else line:SetColorTexture(1, .7, .2, .9) end
                line:Show()
            end
        end
        for i = used + 1, #lines do lines[i]:Hide() end
        self:Resize()
        self:Show()
    end
    return layer
end

function E.DrawTravelRoute(canvas, id)
    atlas, atlasMap = canvas, id
    if not atlas.route and (active or preview) then atlas.route = NewLayer(canvas, false) end
    if atlas.route then atlas.route:Draw(id) end
end

function ns.PreviewRoute(items, path)
    preview, previewPath = path and items, path
    if atlas then E.DrawTravelRoute(atlas, atlasMap) end
end

local function DrawNative()
    if native then native:Draw(WorldMapFrame:GetMapID()) end
end

local function Attach()
    if not active or attached then return end
    if not (WorldMapFrame and WorldMapFrame.ScrollContainer and MapCanvasDataProviderMixin) then
        hud:RegisterEvent("ADDON_LOADED")
        return
    end
    hud:UnregisterEvent("ADDON_LOADED")
    if not provider then
        native = NewLayer(WorldMapFrame.ScrollContainer.Child, true)
        provider = CreateFromMixins(MapCanvasDataProviderMixin)
        provider.OnMapChanged = DrawNative
        provider.RefreshAllData = DrawNative
        provider.RemoveAllData = function() native:Hide() end
        provider.OnCanvasScaleChanged = function() native:Resize() end
        provider.OnGlobalAlphaChanged = function(self) native:SetAlpha(self:GetMap():GetGlobalAlpha()) end
    end
    attached = true
    WorldMapFrame:AddDataProvider(provider)
    DrawNative()
end

local function DisplayMap()
    local nextStep = steps and steps[1]
    if not nextStep then return end
    local p = nextStep.point
    if E.ShowAtlasRoute then E.ShowAtlasRoute(p.map, p.x, p.y)
    elseif not InCombatLockdown() then OpenWorldMap(p.map) end
end

function ns.StopNavigation()
    if not active then return end
    active, steps, edges, replan, lastMap, taxi = nil, nil, nil, nil, nil, nil
    if ticker then ticker:Cancel(); ticker = nil end
    hud:UnregisterAllEvents()
    hud:Hide()
    mini:Hide()
    if atlas and atlas.route then atlas.route:Hide() end
    if attached then
        attached = false
        WorldMapFrame:RemoveDataProvider(provider)
        native:Hide()
    end
end

function ns.PlaceArrow()
    if not hud then return end
    local p = ns.Window and ns.Window:Load("arrowPosition")
    hud:ClearAllPoints()
    if p then hud:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
    else hud:SetPoint("TOP", UIParent, "TOP", -205, -52) end
end

local function BindPosition()
    local view = ns.Window
    ns.PlaceArrow()
    local moving
    hud:SetScript("OnDragStart", function()
        if view and view:Prefs().locked then return end
        moving = true
        hud:StartMoving()
    end)
    local function Stop()
        if not moving then return end
        moving = nil
        hud:StopMovingOrSizing()
        local a, _, b, x, y = hud:GetPoint(1)
        if view and a then view:Store(a, b or a, x, y, "arrowPosition") end
    end
    hud:SetScript("OnDragStop", Stop)
    hud:SetScript("OnHide", Stop)
    if not view or not E.RegisterUnlockElements then return end
    E:RegisterUnlockElements({ E.MakeUnlockElement({
        key = addon .. "_Guide", label = EllesmereUI.L("Waypoint Arrow"), group = "Routes", order = 2,
        getFrame = function() return hud end,
        getSize = function() return hud:GetSize() end,
        isHidden = function() return not active end,
        savePos = function(_, a, b, x, y) view:Store(a, b or a, x, y, "arrowPosition") end,
        loadPos = function() return view:Load("arrowPosition") end,
        clearPos = function() view:Store(nil, nil, nil, nil, "arrowPosition"); ns.PlaceArrow() end,
        applyPos = ns.PlaceArrow,
        noResize = true, noInitHook = true, noAnchorTo = true, noAnchorTarget = true,
        elementOptions = { module = E.GetPluginModuleKey(addon, "Travel"), page = "Travel" },
    }) }, addon)
end

local function Build()
    hud = CreateFrame("Button", nil, UIParent)
    hud:SetSize(238, 70)
    hud:SetFrameStrata("HIGH")
    hud:SetClampedToScreen(true)
    hud:SetMovable(true)
    hud:RegisterForDrag("LeftButton")
    BindPosition()
    hud:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    hud:SetScript("OnClick", function(_, key)
        if key == "RightButton" then ns.StopNavigation() else DisplayMap() end
    end)
    hud:SetScript("OnEnter", function(self)
        E.ShowWidgetTooltip(self, EllesmereUI.L("Click for the route map. Drag to move. Right-click to stop."))
    end)
    hud:SetScript("OnLeave", E.HideWidgetTooltip)
    hud:SetScript("OnEvent", function(_, event, addon)
        if event == "ADDON_LOADED" then
            if addon == "Blizzard_WorldMap" then Attach() end
        elseif event == "PLAYER_STOPPED_MOVING" then
            if active and not steps[1] then replan() end
        elseif active then replan() end
    end)
    hud.arrow = hud:CreateTexture(nil, "ARTWORK")
    hud.arrow:SetAtlas("Navigation-Tracked-Arrow")
    hud.arrow:SetSize(40, 40)
    hud.arrow:SetPoint("TOP")
    hud.title = hud:CreateFontString(nil, "OVERLAY")
    E.ApplyModuleFont(hud.title, E.GetFontPath("essentials"), 13, "essentials")
    hud.title:SetPoint("BOTTOM")
    hud.title:SetWidth(238)
    hud.title:SetWordWrap(false)
    hud.title:SetShadowOffset(1, -1)
    hud.range = hud:CreateFontString(nil, "OVERLAY")
    E.ApplyModuleFont(hud.range, E.GetFontPath("essentials"), 13, "essentials")
    hud.range:SetPoint("BOTTOM", 0, 15)
    hud.range:SetShadowOffset(1, -1)
    mini = CreateFrame("Frame", nil, Minimap)
    mini:SetSize(18, 18)
    mini.icon = mini:CreateTexture(nil, "OVERLAY")
    mini.icon:SetAllPoints()
    mini.icon:SetTexture(E.MEDIA_PATH .. "icons\\eui-star-filled.png")
end

local function Tick()
    if not active then return end
    local map = Map.GetBestMapForUnit("player")
    if issecretvalue(map) then map = nil end
    local flying = UnitOnTaxi("player")
    if issecretvalue(flying) then flying = nil end
    if not flying and (taxi or map ~= lastMap) then
        taxi, lastMap = nil, map
        replan()
    end
    taxi, lastMap = flying, map
    local step = steps[1]
    local p = step and step.point
    local pos
    if not flying and p and p.map == map and not p.hearth then pos = Map.GetPlayerMapPosition(map, "player") end
    local facing = GetPlayerFacing()
    if issecretvalue(pos) or not pos or issecretvalue(pos.x) or issecretvalue(pos.y)
        or issecretvalue(facing) or not facing then
        hud.last = nil
        hud.arrow:Hide()
        mini:Hide()
        hud.range:SetText(flying and EllesmereUI.L("In flight") or "")
        return
    end
    local w, h = Map.GetMapWorldSize(map)
    if not w or w <= 0 or not h or h <= 0 then hud.arrow:Hide(); mini:Hide(); return end
    local dx, dy = (p.x - pos.x) * w, (pos.y - p.y) * h
    if atlas and atlas.route then atlas.route:PlayerPosition(map, pos.x, pos.y) end
    if native then native:PlayerPosition(map, pos.x, pos.y) end
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance <= 6 and step.kind == "arrival" then
        E.Print(step.title)
        ns.StopNavigation()
        return
    end
    hud.arrow:SetShown(distance > 6)
    if distance > 6 then hud.arrow:SetRotation(-math.atan2(dx, dy) - facing) end
    local yards = math.floor(distance + .5)
    if hud.last ~= yards or not hud.arrow:IsShown() then
        hud.range:SetText(EllesmereUI.Lf("~%d yd", yards))
        hud.last = yards
    end
    local radius = C_Minimap.GetViewRadius()
    if not radius or radius <= 0 then mini:Hide(); return end
    local scale = (math.min(Minimap:GetWidth(), Minimap:GetHeight()) / 2 - 11) / math.max(distance, radius)
    if C_CVar.GetCVarBool("rotateMinimap") and not C_Minimap.IsRotateMinimapIgnored() then
        local cos, sin = math.cos(facing), math.sin(facing)
        dx, dy = dx * cos + dy * sin, dy * cos - dx * sin
    end
    mini:ClearAllPoints()
    mini:SetPoint("CENTER", Minimap, "CENTER", dx * scale, dy * scale)
    mini:Show()
end

function ns.UpdateNavigation(items, path)
    if not active then return end
    steps, edges = items, path or {}
    hud.last = nil
    hud.title:SetText(items[1] and items[1].title or EllesmereUI.L("Waiting for a route"))
    if atlas then E.DrawTravelRoute(atlas, atlasMap) end
    if attached then DrawNative() end
end

function ns.StartNavigation(items, path, refresh, show)
    if not items[1] then return false end
    if not hud then Build() end
    active, replan = true, refresh
    lastMap = Map.GetBestMapForUnit("player")
    if issecretvalue(lastMap) then lastMap = nil end
    ns.UpdateNavigation(items, path)
    hud.arrow:SetVertexColor(E.GetAccentColor())
    mini.icon:SetVertexColor(E.GetAccentColor())
    hud:RegisterEvent("PLAYER_ENTERING_WORLD")
    hud:RegisterEvent("PLAYER_UNGHOST")
    hud:RegisterEvent("PLAYER_DEAD")
    hud:RegisterEvent("PLAYER_ALIVE")
    hud:RegisterEvent("PLAYER_STOPPED_MOVING")
    hud:Show()
    Attach()
    if not ticker then ticker = C_Timer.NewTicker(.1, Tick) end
    if show then DisplayMap() end
    Tick()
    return true
end

function ns.Navigating()
    return active
end
