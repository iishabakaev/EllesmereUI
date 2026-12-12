if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local EUI = EllesmereUI
local view
if not (EUI and EUI.RegisterPlugin) then return end
local frame, canvas, title, status, search, source, map
local rows, entries, filtered, selected, offset
local useDB, indexing, indexed, pending, activeOnly
local parentButton, resetButton, filterButton
local count = 14
local colors = { ["?"] = "75eb9e", ["*"] = "80cfff", ["!"] = "ffd15b", ["~"] = "efab78" }

local function Text(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if view then view:Font(fs, size) else EUI.ApplyModuleFont(fs, EUI.GetFontPath("essentials"), size, "essentials") end
    fs:SetWordWrap(false)
    return fs
end

local function Fill(parent, r, g, b)
    local tex = parent:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints()
    tex:SetColorTexture(r, g, b, 0.97)
    return tex
end

local function Button(parent, label, w, h, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    if parent == frame then
        local _, _, text = EUI.MakeStyledButton(b, label, 12, EUI.WB_COLOURS, click, true)
        b.text = text
        return b
    end
    b.bg = Fill(b, 0.11, 0.14, 0.16)
    local highlight = b:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.12)
    b.text = Text(b, 13)
    b.text:SetPoint("LEFT", 4, 0)
    b.text:SetPoint("RIGHT", -4, 0)
    b.text:SetText(label)
    b:SetScript("OnClick", click)
    return b
end

local function Waypoint(x, y, title)
    if map and EUI.PlanTravelRoute and IsAltKeyDown() then
        local id = map
        frame:Hide()
        return EUI.PlanTravelRoute(id, x, y, title or EllesmereUI.L("Atlas pin"))
    end
    if not map or InCombatLockdown() or not C_Map.CanSetUserWaypointOnMap(map) then
        status:SetText(EllesmereUI.L("Waypoints unavailable here or in combat."))
        return
    end
    if C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y)) then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        status:SetText(EllesmereUI.Lf("Tracking waypoint at %.1f, %.1f", x * 100, y * 100))
    end
end

local function Tip(b)
    local e = b.entry
    if not e then return end
    local text = e.title .. "  #" .. e.id
    if e.kind == "~" then text = text .. "\n" .. EllesmereUI.L("Possible start. Check requirements in game.") end
    if b.name then text = text .. "\n" .. b.name end
    if b.x then text = text .. ("\n%.1f, %.1f"):format(b.x * 100, b.y * 100) end
    if EUI.PlanTravelRoute then
        text = text .. "\n" .. (b.x and EllesmereUI.L("Alt-click to plan a route.")
            or EllesmereUI.L("Alt-click to route to the first location."))
    end
    if C_QuestLog.IsOnQuest(e.id) then
        for _, obj in ipairs(C_QuestLog.GetQuestObjectives(e.id) or {}) do
            text = text .. "\n" .. (obj.finished and "+ " or "- ") .. (obj.text or "")
        end
    end
    EUI.ShowWidgetTooltip(b, text)
end

local function Player()
    local pos = C_Map.GetPlayerMapPosition(map, "player")
    local pin = canvas.player
    if issecretvalue(pos) or not pos or issecretvalue(pos.x) or issecretvalue(pos.y) then
        pin:Hide()
        return
    end
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", pos.x * canvas:GetWidth(), -pos.y * canvas:GetHeight())
    pin:Show()
end

local function DrawRows()
    offset = math.max(0, math.min(offset, #filtered - count))
    for i, b in ipairs(rows) do
        local e = filtered[i + offset]
        b.entry = e
        if e then
            b.text:SetText(e.icon .. "  " .. e.title)
            if selected == e.id then
                local r, g, blue = EUI.GetAccentColor()
                b.bg:SetColorTexture(r, g, blue, 0.3)
            else
                b.bg:SetColorTexture(0.10, 0.12, 0.14)
            end
        end
        b:SetShown(e ~= nil)
    end
end

local function Draw()
    local pins, used = canvas.pins, 0
    local w, h = canvas:GetSize()
    local function Pin(x, y, label, entry, name)
        used = used + 1
        local b = pins[used]
        if not b then
            b = Button(canvas, "", 21, 21, function(self) Waypoint(self.x, self.y, self.entry.title) end)
            b:SetScript("OnEnter", Tip)
            b:SetScript("OnLeave", EUI.HideWidgetTooltip)
            pins[used] = b
        end
        b.x, b.y, b.entry, b.name = x, y, entry, name
        b.text:SetText(label)
        b:ClearAllPoints()
        b:SetPoint("CENTER", canvas, "TOPLEFT", x * w, -y * h)
        b:Show()
    end
    local limited
    for _, e in ipairs(filtered) do
        if not selected or selected == e.id then
            if #e.points == 20 then limited = true end
            for _, p in ipairs(e.points) do
                if used == 100 then limited = true; break end
                Pin(p.x, p.y, e.icon, e, p.name)
            end
        end
        if limited and used == 100 then break end
    end
    Player()
    for i = used + 1, #pins do pins[i]:Hide() end
    DrawRows()
    local legend = EllesmereUI.Lf("%d quests   /   * Objective     ? Turn-in     ! Offer     ~ Possible start     @ You", #filtered)
    status:SetText(limited and legend .. "   /   " .. EllesmereUI.L("Pin limit reached (20 per quest, 100 total)") or legend)
end

local function Filter()
    local query = strlower(search:GetText())
    local visible
    wipe(filtered)
    for _, e in ipairs(entries) do
        if (not activeOnly or e.kind == "*" or e.kind == "?")
            and (query == "" or strlower(e.title):find(query, 1, true) or tostring(e.id) == query) then
            filtered[#filtered + 1] = e
            if selected == e.id then visible = true end
        end
    end
    if not visible then selected = nil end
    Draw()
end

local function Refresh()
    if not map then return end
    local byID = {}
    wipe(entries)
    ns.Collect(map, useDB, function(id, x, y, kind, name, target)
        local e = byID[id]
        if e and #e.points >= 20 then return true end
        if not x or not y or x < 0 or y < 0 or x > 1 or y > 1 then return end
        if not e then
            e = { id = id, title = name or ns.Title(id, useDB), points = {}, kind = kind,
                icon = "|cff" .. colors[kind] .. kind .. "|r" }
            byID[id] = e
            entries[#entries + 1] = e
        end
        for _, p in ipairs(e.points) do
            if math.abs(p.x - x) + math.abs(p.y - y) < 0.005 then return end
        end
        e.points[#e.points + 1] = { x = x, y = y, name = target }
        return #e.points >= 20
    end)
    Filter()
end

local function MapControls(enabled)
    canvas:SetShown(enabled)
    parentButton:SetEnabled(enabled)
    resetButton:SetEnabled(enabled)
    filterButton:SetEnabled(enabled)
    search:SetEnabled(enabled)
    if source then source:SetEnabled(enabled) end
end

local function Visit(id)
    local info = id and id > 0 and C_Map.GetMapInfo(id)
    if not info or not canvas:Visit(id) then
        status:SetText(EllesmereUI.L("No map available here. Try My zone again."))
        return
    end
    map, selected, offset = id, nil, 0
    MapControls(true)
    title:SetText(info.name)
    ns.WorldData.Blizzard.RequestOffers(map, info)
    Refresh()
end

local function Index()
    if indexing or not useDB or not map or not frame:IsShown() then return end
    if ns.IndexBatch() then
        indexed = true
        source.text:SetText(EllesmereUI.L("QuestieDB on"))
        Refresh()
    else
        indexing = true
        source.text:SetText(EllesmereUI.L("Indexing..."))
        RunNextFrame(function()
            indexing = false
            Index()
        end)
    end
end

local function Home()
    map = nil
    Visit(C_Map.GetBestMapForUnit("player"))
    if map then
        if not indexed then Index() end
    else
        MapControls(false)
        title:SetText(EllesmereUI.L("Map unavailable"))
        wipe(entries)
        wipe(filtered)
        DrawRows()
    end
end

local function ToggleDB()
    if not map then return end
    if useDB then
        useDB = false
        source.text:SetText(EllesmereUI.L("QuestieDB off"))
        Refresh()
    elseif ns.LoadSources() then
        useDB = true
        Index()
    else
        status:SetText(EllesmereUI.L("Install QuestieDB with API contract 6 for extra locations."))
    end
end

local function Select(b)
    local e = b.entry
    local p = e.points[1]
    if IsShiftKeyDown() or (EUI.PlanTravelRoute and IsAltKeyDown()) then Waypoint(p.x, p.y, e.title) return end
    if selected == e.id then selected = nil
    else
        selected = e.id
        canvas:Focus(p.x, p.y)
    end
    Draw()
end

local function Build()
    rows, entries, filtered, offset = {}, {}, {}, 0
    frame = CreateFrame("Frame", "EllesmereUIAtlasWindow", UIParent)
    frame:SetSize(902, 510)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    Fill(frame, 0.035, 0.045, 0.055)
    title = Text(frame, 17)
    title:SetPoint("TOPLEFT", 14, -14)
    title:SetWidth(218)
    title:SetJustifyH("LEFT")
    if view then view:Accent(title) else title:SetTextColor(EUI.GetAccentColor()) end
    filterButton = Button(frame, "All quests", 115, 26, function()
        if not map then return end
        activeOnly, selected, offset = not activeOnly, nil, 0
        filterButton.text:SetText(activeOnly and EllesmereUI.L("Active only") or EllesmereUI.L("All quests"))
        Filter()
    end)
    filterButton:SetPoint("TOPLEFT", 244, -9)
    Button(frame, "My zone", 90, 26, Home):SetPoint("TOPLEFT", 368, -9)
    parentButton = Button(frame, "Parent", 78, 26, function()
        if map then Visit(C_Map.GetMapInfo(map).parentMapID) end
    end)
    parentButton:SetPoint("TOPLEFT", 464, -9)
    resetButton = Button(frame, "Reset", 78, 26, function() if map then Visit(map) end end)
    resetButton:SetPoint("TOPLEFT", 548, -9)
    if EUI.IS_FOREVER then
        source = Button(frame, "QuestieDB off", 126, 26, ToggleDB)
        source:SetPoint("TOPLEFT", 644, -9)
    end
    Button(frame, "Close", 74, 26, function() frame:Hide() end):SetPoint("TOPRIGHT", -12, -9)
    local viewport = CreateFrame("Frame", nil, frame)
    viewport:SetPoint("TOPLEFT", 12, -46)
    viewport:SetSize(620, 414)
    canvas = ns.CreateCanvas(viewport, Visit, Waypoint)
    canvas.player = Text(canvas, 20)
    canvas.player:SetText("@")
    canvas.player:Hide()
    canvas.updatePlayer = Player
    status = Text(frame, 12)
    status:SetPoint("BOTTOMLEFT", 14, 28)
    local hint = Text(frame, 12)
    hint:SetPoint("BOTTOMLEFT", 14, 9)
    hint:SetTextColor(0.70, 0.76, 0.80)
    local help = EllesmereUI.L("Wheel to zoom   /   Drag to pan   /   Right-click for parent   /   Click pin or Shift-click map for waypoint")
    if EUI.PlanTravelRoute then help = help .. "   /   " .. EllesmereUI.L("Alt-click to route") end
    hint:SetText(help)
    search = CreateFrame("EditBox", nil, frame)
    search:SetPoint("TOPLEFT", 644, -46)
    search:SetSize(246, 30)
    if view then view:Font(search, 13) else search:SetFontObject(ChatFontNormal) end
    search:SetAutoFocus(false)
    search:SetTextInsets(7, 7, 0, 0)
    Fill(search, 0.12, 0.15, 0.17)
    local placeholder = Text(search, 13)
    placeholder:SetPoint("LEFT", 7, 0)
    placeholder:SetText(EllesmereUI.L("Search by quest or ID"))
    placeholder:SetTextColor(0.68, 0.72, 0.76)
    search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    search:SetScript("OnTextChanged", function(self)
        placeholder:SetShown(self:GetText() == "")
        selected, offset = nil, 0
        if map then Filter() end
    end)
    local list = CreateFrame("Frame", nil, frame)
    list:SetPoint("TOPLEFT", 644, -82)
    list:SetSize(246, 378)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, d)
        offset = offset - d * 3
        if map then DrawRows() end
    end)
    for i = 1, count do
        local b = Button(list, "", 246, 25, Select)
        b:SetPoint("TOPLEFT", 0, -(i - 1) * 27)
        b.text:SetJustifyH("LEFT")
        b:SetScript("OnEnter", Tip)
        b:SetScript("OnLeave", EUI.HideWidgetTooltip)
        b:Hide()
        rows[i] = b
    end
    frame:SetScript("OnEvent", function(_, event, requestRequired)
        if event == "QUESTLINE_UPDATE" and requestRequired then
            if map then ns.WorldData.Blizzard.RequestOffers(map) end
            return
        end
        if event == "PLAYER_STOPPED_MOVING" then
            if map then Player() end
            return
        end
        if pending or not map then return end
        local token = {}
        pending = token
        RunNextFrame(function()
            if pending ~= token then return end
            pending = nil
            if frame:IsShown() and map then Refresh() end
        end)
    end)
    frame:SetScript("OnShow", function(self)
        self:SetScale(math.min(1, UIParent:GetWidth() / 920, UIParent:GetHeight() / 530))
        canvas.player:SetTextColor(EUI.GetAccentColor())
        title:SetTextColor(EUI.GetAccentColor())
        self:RegisterEvent("QUEST_LOG_UPDATE")
        self:RegisterEvent("QUEST_POI_UPDATE")
        if C_QuestLine and C_QuestLine.GetAvailableQuestLines then self:RegisterEvent("QUESTLINE_UPDATE") end
        self:RegisterEvent("PLAYER_STOPPED_MOVING")
        Home()
    end)
    frame:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        map, pending = nil, nil
        search:ClearFocus()
        search:SetText("")
        EUI.HideWidgetTooltip()
    end)
    if view then view:Attach(frame) end
    EUI.RegisterEscapeClose(frame)
end

local function Open()
    if not frame then Build() end
    if view then
        activeOnly = view:Prefs().activeOnly
        filterButton.text:SetText(activeOnly and EllesmereUI.L("Active only") or EllesmereUI.L("All quests"))
    end
    frame:Show()
end

function EUI.OpenQuestAtlas()
    if frame and frame:IsShown() then frame:Raise() else Open() end
end

function EUI.ShowAtlasQuest(id)
    if InCombatLockdown() or issecretvalue(id) or type(id) ~= "number" or id <= 0 then return end
    local zone = C_Map.GetBestMapForUnit("player")
    local destination, x, y = ns.WorldData.Blizzard.Waypoint(id, zone)
    destination = destination or zone
    EUI.OpenQuestAtlas()
    if destination and destination ~= map then Visit(destination) end
    if not map or (destination and map ~= destination) then return end
    search:SetText(tostring(id))
    -- GetNextWaypoint can resolve a destination before the zone POIs arrive.
    -- Keep this point only until the next live refresh.
    if #filtered == 0 and not issecretvalue(x) and not issecretvalue(y)
        and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        local kind = C_QuestLog.IsComplete(id) and "?" or "*"
        entries[#entries + 1] = { id = id, title = ns.Title(id, useDB), kind = kind,
            icon = "|cff" .. colors[kind] .. kind .. "|r", points = { { x = x, y = y } } }
    end
    selected = id
    Filter()
    if selected then
        for _, entry in ipairs(filtered) do
            if entry.id == id then
                local point = entry.points[1]
                canvas:Focus(point.x, point.y)
                break
            end
        end
    else
        status:SetText(EllesmereUI.L("No quest location on this map. Try another zone."))
    end
end
SLASH_ELLESMEREUIATLAS1 = "/euiatlas"
SlashCmdList.ELLESMEREUIATLAS = function()
    if frame and frame:IsShown() then frame:Hide() else Open() end
end

if EUI.NewPluginWindow then
    view = EUI.NewPluginWindow(addon, "Maps", "Explore", "Atlas",
        { activeOnly=false }, function()
        activeOnly = view:Prefs().activeOnly
        if frame then
            filterButton.text:SetText(activeOnly and EllesmereUI.L("Active only") or EllesmereUI.L("All quests"))
            if frame:IsShown() then selected, offset = nil, 0; Filter() end
        end
    end)
end

EUI.RegisterPlugin(addon, {
    label = "Atlas",
    modules = {{
        key = "Maps", title = "Quest Map", pages = { "Explore" },
        description = "Browse quest locations and set waypoints with /euiatlas.",
        buildPage = function(_, parent, y)
            local _, h = EUI.Widgets:DualRow(parent, y,
                { type = "labeledButton", text = "Quest Map", buttonText = "Open", width = 90, onClick = Open },
                view and view:Option("toggle", "activeOnly", "Active quests on open") or EUI.BlankRowCfg())
            if view then
                return view:Rows(parent, y - h)
            end
            return math.abs(y - h)
        end,
    }},
})
