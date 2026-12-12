if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local E = EllesmereUI
local layer, ticker, pending, map, useDB, points, pins, mark, tip
local limit = 32

local function Hover(self)
    tip(self)
end

local function Draw()
    local used = 0
    local pos = map and Minimap:IsVisible() and C_Map.GetPlayerMapPosition(map, "player")
    if not issecretvalue(pos) and pos and not issecretvalue(pos.x) and not issecretvalue(pos.y) then
        local radius = C_Minimap.GetViewRadius()
        local w, h = C_Map.GetMapWorldSize(map)
        local facing = 0
        if C_CVar.GetCVarBool("rotateMinimap") and not C_Minimap.IsRotateMinimapIgnored() then facing = GetPlayerFacing() end
        if radius and radius > 0 and w and h and not issecretvalue(facing) and facing then
            local cos, sin = math.cos(facing), math.sin(facing)
            local scale = (math.min(Minimap:GetWidth(), Minimap:GetHeight()) / 2 - 9) / radius
            for _, p in ipairs(points) do
                local dx, dy = (p.x - pos.x) * w, (pos.y - p.y) * h
                if dx * dx + dy * dy <= radius * radius then
                    used = used + 1
                    local b = pins[used]
                    if not b then
                        b = CreateFrame("Frame", nil, layer)
                        b:SetSize(15, 15)
                        b:SetMouseMotionEnabled(true)
                        b:SetScript("OnEnter", Hover)
                        b:SetScript("OnLeave", E.HideWidgetTooltip)
                        b.icon = b:CreateTexture(nil, "ARTWORK")
                        b.icon:SetAllPoints()
                        pins[used] = b
                    end
                    if b.entry ~= p then
                        b.entry, b.x, b.y, b.targetName = p, p.x, p.y, p.target
                        mark(b.icon, p.kind)
                    end
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", layer, "CENTER", (dx * cos + dy * sin) * scale, (dy * cos - dx * sin) * scale)
                    b:Show()
                    if used == limit then break end
                end
            end
        end
    end
    for i = used + 1, #pins do pins[i]:Hide() end
end

local function Refresh()
    pending = nil
    if not layer:IsShown() then return end
    map = C_Map.GetBestMapForUnit("player")
    wipe(points)
    if issecretvalue(map) then map = nil end
    if map then
        ns.Collect(map, useDB, function(id, x, y, kind, name, target)
            if #points >= 160 or (kind ~= "*" and kind ~= "?") then return true end
            if issecretvalue(x) or issecretvalue(y) or not x or not y then return end
            points[#points + 1] = { id=id, x=x, y=y, kind=kind, target=target, title=name or ns.Title(id, useDB) }
            return #points >= 160
        end, true)
    end
    Draw()
    if #points == 0 then
        if ticker then ticker:Cancel(); ticker = nil end
    elseif not ticker then
        ticker = C_Timer.NewTicker(.2, Draw)
    end
end

function ns.Minimap(enabled, db, paint, hover)
    if not enabled then
        if layer then
            layer:UnregisterAllEvents()
            layer:Hide()
            if ticker then ticker:Cancel(); ticker = nil end
        end
        return
    end
    if not layer then
        pins, points, mark, tip = {}, {}, paint, hover
        layer = CreateFrame("Frame", nil, Minimap)
        layer:SetAllPoints()
        layer:SetScript("OnEvent", function()
            if pending then return end
            pending = true
            RunNextFrame(Refresh)
        end)
    end
    useDB = db
    layer:RegisterEvent("PLAYER_ENTERING_WORLD")
    layer:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    layer:RegisterEvent("QUEST_LOG_UPDATE")
    layer:RegisterEvent("QUEST_POI_UPDATE")
    layer:Show()
    Refresh()
end
