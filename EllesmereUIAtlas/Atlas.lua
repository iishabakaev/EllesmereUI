if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local EUI = EllesmereUI
if not (EUI and EUI.RegisterPlugin) then return end
local frame, canvas, title, status, search, source, map
local rows, entries, filtered, selected, offset
local useDB, indexing, pending
local count = 14
local colors = { ["?"] = "75eb9e", ["*"] = "80cfff", ["!"] = "ffd15b", ["~"] = "efab78" }

local function Text(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    EUI.ApplyModuleFont(fs, EUI.GetFontPath("essentials"), size, "essentials")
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

local function Waypoint(x, y)
    if InCombatLockdown() or not C_Map.CanSetUserWaypointOnMap(map) then
        status:SetText("Waypoints unavailable here or in combat.")
        return
    end
    if C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y)) then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        status:SetFormattedText("Tracking waypoint at %.1f, %.1f", x * 100, y * 100)
    end
end

local function Tip(b)
    local e = b.entry
    if not e then return end
    local text = e.title .. "  #" .. e.id
    if e.kind == "~" then text = text .. "\nPossible start. Check requirements in game." end
    if b.name then text = text .. "\n" .. b.name end
    if b.x then text = text .. ("\n%.1f, %.1f"):format(b.x * 100, b.y * 100) end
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
    if not pos or issecretvalue(pos.x) or issecretvalue(pos.y) then
        pin:Hide()
        return
    end
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", pos.x * canvas:GetWidth(), -pos.y * canvas:GetHeight())
    pin:Show()
end

local function Draw()
    local pins, used = canvas.pins, 0
    local w, h = canvas:GetSize()
    local function Pin(x, y, label, entry, name)
        used = used + 1
        local b = pins[used]
        if not b then
            b = Button(canvas, "", 21, 21, function(self) Waypoint(self.x, self.y) end)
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
    for _, e in ipairs(filtered) do
        if not selected or selected == e.id then
            for _, p in ipairs(e.points) do
                Pin(p.x, p.y, e.icon, e, p.name)
                if used >= 100 then break end
            end
        end
        if used >= 100 then break end
    end
    Player()
    for i = used + 1, #pins do pins[i]:Hide() end
    offset = math.max(0, math.min(offset, #filtered - count))
    for i, b in ipairs(rows) do
        local e = filtered[i + offset]
        b.entry = e
        if e then
            b.text:SetText(e.icon .. "  " .. e.title)
            if selected == e.id then b.bg:SetColorTexture(0.06, 0.32, 0.27)
            else b.bg:SetColorTexture(0.10, 0.12, 0.14) end
        end
        b:SetShown(e ~= nil)
    end
    status:SetFormattedText("%d quests   /   * Objective     ? Turn-in     ! Offer     ~ Possible start     @ You", #filtered)
end

local function Filter()
    local query = strlower(search:GetText())
    wipe(filtered)
    for _, e in ipairs(entries) do
        if query == "" or strlower(e.title):find(query, 1, true) or tostring(e.id) == query then
            filtered[#filtered + 1] = e
        end
    end
    Draw()
end

local function Refresh()
    local byID = {}
    wipe(entries)
    ns.Collect(map, useDB, function(id, x, y, kind, name, target)
        if not x or not y or x < 0 or y < 0 or x > 1 or y > 1 then return end
        local e = byID[id]
        if not e then
            e = { id = id, title = name or ns.Title(id), points = {}, kind = kind,
                icon = "|cff" .. colors[kind] .. kind .. "|r" }
            byID[id] = e
            entries[#entries + 1] = e
        end
        if #e.points >= 20 then return end
        for _, p in ipairs(e.points) do
            if math.abs(p.x - x) + math.abs(p.y - y) < 0.005 then return end
        end
        e.points[#e.points + 1] = { x = x, y = y, name = target }
    end)
    if not byID[selected] then selected = nil end
    Filter()
end

local function Visit(id)
    local info = id and id > 0 and C_Map.GetMapInfo(id)
    if not info or not canvas:Visit(id) then
        status:SetText("No map available here.")
        return
    end
    map, selected, offset = id, nil, 0
    title:SetText(info.name)
    Refresh()
end

local function Home()
    Visit(C_Map.GetBestMapForUnit("player"))
end

local function Index()
    if indexing or not useDB or not map or not frame:IsShown() then return end
    if ns.IndexBatch() then
        source.text:SetText("QuestieDB on")
        Refresh()
    else
        indexing = true
        source.text:SetText("Indexing...")
        RunNextFrame(function()
            indexing = false
            Index()
        end)
    end
end

local function ToggleDB()
    if useDB then
        useDB = false
        source.text:SetText("QuestieDB off")
        Refresh()
    elseif ns.LoadSources() then
        useDB = true
        Index()
    else
        status:SetText("Install QuestieDB with API contract 6 for extra locations.")
    end
end

local function Select(b)
    local e = b.entry
    local p = e.points[1]
    if IsShiftKeyDown() then Waypoint(p.x, p.y) return end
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
    frame:SetScale(math.min(1, UIParent:GetWidth() / 920, UIParent:GetHeight() / 530))
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    UISpecialFrames[#UISpecialFrames + 1] = frame:GetName()
    Fill(frame, 0.035, 0.045, 0.055)
    title = Text(frame, 17)
    title:SetPoint("TOPLEFT", 14, -14)
    title:SetWidth(330)
    title:SetJustifyH("LEFT")
    title:SetTextColor(EUI.GetAccentColor())
    Button(frame, "My zone", 90, 26, Home):SetPoint("TOPLEFT", 368, -9)
    Button(frame, "Parent", 78, 26, function()
        if map then Visit(C_Map.GetMapInfo(map).parentMapID) end
    end):SetPoint("TOPLEFT", 464, -9)
    Button(frame, "Reset", 78, 26, function() Visit(map) end):SetPoint("TOPLEFT", 548, -9)
    if EUI.IS_FOREVER then
        source = Button(frame, "QuestieDB off", 126, 26, ToggleDB)
        source:SetPoint("TOPLEFT", 644, -9)
    end
    Button(frame, "Close", 74, 26, function() frame:Hide() end):SetPoint("TOPRIGHT", -12, -9)
    local view = CreateFrame("Frame", nil, frame)
    view:SetPoint("TOPLEFT", 12, -46)
    view:SetSize(620, 414)
    canvas = ns.CreateCanvas(view, Visit, Waypoint)
    canvas.player = Text(canvas, 20)
    canvas.player:SetText("|cff0cd29f@|r")
    canvas.player:Hide()
    canvas.updatePlayer = Player
    status = Text(frame, 12)
    status:SetPoint("BOTTOMLEFT", 14, 28)
    local hint = Text(frame, 12)
    hint:SetPoint("BOTTOMLEFT", 14, 9)
    hint:SetTextColor(0.70, 0.76, 0.80)
    hint:SetText("Wheel to zoom   /   Drag to pan   /   Click a zone or quest   /   Right-click for parent   /   Click pin or Shift-click map to navigate")
    search = CreateFrame("EditBox", nil, frame)
    search:SetPoint("TOPLEFT", 644, -46)
    search:SetSize(246, 30)
    search:SetFontObject(ChatFontNormal)
    search:SetAutoFocus(false)
    search:SetTextInsets(7, 7, 0, 0)
    Fill(search, 0.12, 0.15, 0.17)
    local placeholder = Text(search, 13)
    placeholder:SetPoint("LEFT", 7, 0)
    placeholder:SetText("Search by quest or ID")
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
        if map then Draw() end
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
    frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_STOPPED_MOVING" then
            if map then Player() end
            return
        end
        if pending then return end
        pending = true
        RunNextFrame(function()
            pending = false
            if frame:IsShown() and map then Refresh() end
        end)
    end)
    frame:SetScript("OnShow", function(self)
        self:RegisterEvent("QUEST_LOG_UPDATE")
        self:RegisterEvent("QUEST_POI_UPDATE")
        self:RegisterEvent("PLAYER_STOPPED_MOVING")
        Home()
        Index()
    end)
    frame:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        EUI.HideWidgetTooltip()
    end)
end

local function Open()
    if not frame then Build() end
    frame:Show()
end

SLASH_ELLESMEREUIATLAS1 = "/euiatlas"
SlashCmdList.ELLESMEREUIATLAS = function()
    if frame and frame:IsShown() then frame:Hide() else Open() end
end

EUI.RegisterPlugin(addon, {
    label = "Atlas",
    modules = {{
        key = "Maps", title = "Quest Map", pages = { "Explore" },
        description = "Browse quest locations and set waypoints with /euiatlas.",
        buildPage = function(_, parent, y)
            local _, h = EUI.Widgets:DualRow(parent, y,
                { type = "labeledButton", text = "Quest Map", buttonText = "Open", width = 90, onClick = Open },
                EUI.BlankRowCfg())
            return math.abs(y - h)
        end,
    }},
})
