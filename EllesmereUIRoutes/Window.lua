if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local E = EllesmereUI
local view
if not (E.IS_FOREVER and E.RegisterPlugin) then return end
local frame, search, list, steps, status, header, eta, flightButton, serviceButton
local target, nearby, noFlight, pending, indexing, currentMap, serviceReady
local serviceFilter
local path
local dock, standalone, sidebar
local Map = C_Map

local function Duration(seconds)
    return ("%d:%02d"):format(math.floor(seconds / 60), math.floor(seconds % 60))
end

local function Label(owner, x, y, width, size)
    local fs = owner:CreateFontString(nil, "OVERLAY")
    if view then view:Font(fs, size) else E.ApplyModuleFont(fs, E.GetFontPath("essentials"), size, "essentials") end
    fs:SetPoint("TOPLEFT", x, -y)
    fs:SetWidth(width)
    fs:SetWordWrap(false)
    fs:SetJustifyH("LEFT")
    return fs
end

local function Button(x, y, w, text, click, parent)
    local b = CreateFrame("Button", nil, parent or frame)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(w, 26)
    local _, _, label = E.MakeStyledButton(b, text, 12, E.WB_COLOURS, click, true)
    return label, b
end

local icons = E.MEDIA_PATH .. "icons\\"
local symbols = {
    zone = icons .. "coordinates.png", instance = icons .. "overrides\\override-dungeons.png",
    service = icons .. "eui-person.png", flight = icons .. "eui-arrow-up3.png",
    road = icons .. "eui-arrow-long-right.png", hearth = icons .. "housing-teleport.png",
    arrival = icons .. "eui-star-filled.png",
}

local function Paint(pane, offset)
    local n = #pane.items
    pane.offset = math.max(0, math.min(offset, n - #pane.rows))
    if E.UpdatePluginPager then
        E.UpdatePluginPager(pane.prev, pane.next, pane.offset, #pane.rows, n)
    end
    for i, b in ipairs(pane.rows) do
        local row = pane.items[pane.offset + i]
        b.row = row
        b:SetShown(row ~= nil)
        if row then
            b.icon:SetTexture(symbols[row.kind or row.point.kind or "zone"] or E.DIRECTIONS_ICON)
            b.name:SetText(pane == steps and ((pane.offset + i) .. ". " .. row.title) or row.title)
            b.detail:SetText(row.detail)
            if row.point == target or (pane == steps and pane.offset + i == 1) then
                b.name:SetTextColor(E.GetAccentColor())
                b.icon:SetVertexColor(E.GetAccentColor())
            else
                b.name:SetTextColor(.94, .94, .94)
                b.icon:SetVertexColor(.72, .78, .82)
            end
        end
    end
    pane.count:SetText(n > #pane.rows and ("%d - %d  /  %d"):format(pane.offset + 1, math.min(n, pane.offset + #pane.rows), n) or "")
    pane.empty:SetShown(n == 0)
end

local function Pane(x, width, click)
    local p = CreateFrame("Frame", nil, frame)
    local size = dock and 6 or 8
    local bottom = dock and 251 or 336
    p:SetPoint("TOPLEFT", x, dock and -66 or -102)
    p:SetSize(width, size * 41 - 4)
    p.rows, p.items, p.offset = {}, {}, 0
    local function Choose(self) click(self.row.point) end
    local function Hover(self)
        E.ShowWidgetTooltip(self, self.row.title .. "\n" .. self.row.detail)
    end
    for i = 1, size do
        local b = CreateFrame("Button", nil, p)
        b:SetSize(width, 39)
        b:SetPoint("TOPLEFT", 0, -(i - 1) * 41)
        local bg = b:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.15, .16, .18, .6)
        local glow = b:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, .10)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(18, 18)
        b.icon:SetPoint("LEFT", 7, 0)
        b.name = Label(b, 32, 4, width - 40, 13)
        b.detail = Label(b, 32, 21, width - 40, 11)
        b.detail:SetTextColor(.72, .78, .82)
        b:SetScript("OnEnter", Hover)
        b:SetScript("OnLeave", E.HideWidgetTooltip)
        b:SetScript("OnClick", Choose)
        p.rows[i] = b
    end
    p.count = Label(p, 5, bottom + 8, width - 100, 12)
    p.empty = Label(p, 0, 5, width, 12)
    p.empty:SetWordWrap(true)
    p.empty:SetTextColor(.72, .78, .82)
    p.empty:SetText(EllesmereUI.L("No matches"))
    local _, prev = Button(width - 78, bottom, 36, "<", function() Paint(p, p.offset - size) end, p)
    local _, nextPage = Button(width - 36, bottom, 36, ">", function() Paint(p, p.offset + size) end, p)
    p.prev, p.next = prev, nextPage
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, d) Paint(p, p.offset - d * 3) end)
    return p
end

local function Page(showSteps)
    if not dock then return end
    if showSteps then search:ClearFocus() end
    for _, widget in ipairs(frame.places) do widget:SetShown(not showSteps) end
    for _, widget in ipairs(frame.directions) do widget:SetShown(showSteps) end
    frame.placesTab:SetAlpha(showSteps and .65 or 1)
    frame.stepsTab:SetAlpha(showSteps and 1 or .65)
end

local function Location(p)
    return ("%s    %.1f, %.1f"):format(ns.Zone(p.map), p.x * 100, p.y * 100)
end

local function Browse(reset)
    local player = ns.Player()
    local items = list.items
    wipe(items)
    local query = strlower(search:GetText())
    local from = nearby and player and ns.Services(player.map) or not nearby and ns.Network().destinations
    for _, p in ipairs(from or {}) do
        if not serviceFilter and query ~= "" and not p.search then
            p.search = strlower(p.name .. " " .. ns.Zone(p.map))
        end
        if (serviceFilter and bit.band(p.flags, serviceFilter) ~= 0)
            or (not serviceFilter and (query == "" or p.search:find(query, 1, true))) then
            local distance = player and ns.Distance(player, p)
            local detail = Location(p)
            if distance then detail = EllesmereUI.Lf("~%d yd", distance) .. "    " .. detail end
            local name = p.name
            if p.kind == "flight" then
                name = (p.unknown and EllesmereUI.L("Undiscovered") or EllesmereUI.L("Flight")) .. " - " .. name
            elseif p.instance then name = EllesmereUI.L("Entrance") .. " - " .. name end
            items[#items + 1] = { point = p, title = name, detail = detail, distance = distance or math.huge }
        end
    end
    table.sort(items, function(a, b)
        if a.distance ~= b.distance then return a.distance < b.distance end
        if a.title == b.title then return a.detail < b.detail end
        return a.title < b.title
    end)
    Paint(list, reset and 0 or list.offset)
end

local function Track(p)
    if p and p.hearth then
        status:SetText(EllesmereUI.L("Use your Hearthstone manually, then replan on arrival."))
        return
    end
    if not p or InCombatLockdown() or not Map.CanSetUserWaypointOnMap(p.map) then
        status:SetText(EllesmereUI.L("Waypoints unavailable here or in combat."))
        return
    end
    if Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(p.map, p.x, p.y)) then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        status:SetText(EllesmereUI.Lf("Tracking %s", Location(p)))
    else status:SetText(EllesmereUI.L("Could not place a waypoint here.")) end
end

local modes = { road = "Road", flight = "Fly", boat = "Boat", tram = "Tram", skycutter = "Skycutter", zeppelin = "Zeppelin", hearth = "Hearthstone" }

local function ReadyHome()
    if view and view:Prefs().ignoreHome then return end
    local home = E.CharData("routeHome")
    if not home or not home.bind or InCombatLockdown() or home.bind ~= E.PlainString(GetBindLocation()) then return end
    local count = C_Item.GetItemCount(6948)
    if issecretvalue(count) or not count or count < 1 then return end
    local _, duration, enabled = C_Item.GetItemCooldown(6948)
    if issecretvalue(duration) or issecretvalue(enabled) or not enabled or duration ~= 0 then return end
    local p = ns.Point(home.map, home.x, home.y, home.bind)
    if p then p.hearth = true end
    return p
end

local function Plan()
    local start = ns.Player()
    path = nil
    currentMap = start and start.map
    local items = steps.items
    wipe(items)
    header:SetText(target and target.name or EllesmereUI.L("Choose a destination"))
    eta:SetText("")
    steps.empty:SetText("")
    if not start then
        status:SetText(EllesmereUI.L("Position unavailable. Leave the instance or try Replan."))
    elseif not target then
        steps.empty:SetText(dock and EllesmereUI.L("Choose a destination")
            or EllesmereUI.L("Select a place on the left to preview the route. Only clicking a step changes your map pin."))
        status:SetText(EllesmereUI.L("Search zones, entrances and flights, or use your map pin."))
    else
        local ghost = UnitIsGhost("player")
        if issecretvalue(ghost) then ghost = true end
        local route, total = ns.Plan(start, target, not noFlight, ghost, not ghost and ReadyHome())
        if not route then
            status:SetText(EllesmereUI.L("No connected route. Check the destination or try flights."))
        else
            path = route
            local walk = 0
            for _, edge in ipairs(route) do
                if edge.kind == "walk" then
                    walk = walk + edge.seconds
                else
                    local hearth = edge.kind == "hearth"
                    local dest = (hearth or edge.kind == "flight") and edge.to.name or ns.Zone(edge.to.map)
                    local departure = hearth and EllesmereUI.L("Use your Hearthstone manually") or Location(edge.from)
                    if edge.kind == "flight" then departure = edge.from.name .. "   " .. departure end
                    items[#items + 1] = {
                        kind = edge.kind,
                        title = E.L(modes[edge.kind]) .. "  -  " .. dest,
                        detail = departure .. "    ~" .. Duration(walk + edge.seconds),
                        point = hearth and edge.to or edge.from,
                    }
                    walk = 0
                end
            end
            items[#items + 1] = { point = target, kind = "arrival", title = EllesmereUI.Lf("Arrive at %s", target.name),
                detail = Location(target) .. "    ~" .. Duration(walk) }
            eta:SetText("~" .. Duration(total))
            status:SetText(total < 4 and EllesmereUI.L("Near destination.") or
                EllesmereUI.L("Click a step to replace your map pin. Estimates ignore terrain and use average waits."))
        end
    end
    Paint(steps, 0)
    if ns.UpdateNavigation then ns.UpdateNavigation(items, path) end
    if dock and frame:IsShown() then ns.PreviewRoute(items, path) end
end

local function Navigate(show)
    if not steps.items[1] then
        status:SetText(EllesmereUI.L("Choose a destination"))
        return false
    end
    if ns.StartNavigation(steps.items, path, Plan, show) then
        frame:Hide()
        return true
    end
end

local function Follow()
    if target or nearby then
        frame:RegisterEvent("PLAYER_STOPPED_MOVING")
    else
        frame:UnregisterEvent("PLAYER_STOPPED_MOVING")
    end
    if target then frame:RegisterEvent("PLAYER_ALIVE")
    else frame:UnregisterEvent("PLAYER_ALIVE") end
end

local function CancelIndexing()
    if not indexing then return end
    indexing = nil
    serviceButton:SetText(EllesmereUI.L("Nearby"))
end

local function Choose(p, message)
    local candidate = ns.Destination(p)
    if not candidate then
        status:SetText(message or EllesmereUI.L("Location unavailable. Select a place or set a map pin."))
        return false
    end
    CancelIndexing()
    if ns.StopNavigation then ns.StopNavigation() end
    target = candidate
    Follow()
    search:ClearFocus()
    Paint(list, list.offset)
    Plan()
    Page(true)
    return true
end

local function Pin()
    local p = Map.GetUserWaypoint()
    if issecretvalue(p) or not p or issecretvalue(p.position) or not p.position then return Choose(nil) end
    Choose(ns.Point(p.uiMapID, p.position.x, p.position.y, EllesmereUI.L("Map pin")))
end

local function QuestPoint(id)
    if issecretvalue(id) or type(id) ~= "number" or id <= 0 then return end
    local player = ns.Player()
    local map, x, y = ns.WorldData.Blizzard.Waypoint(id, player and player.map)
    if map then return ns.Point(map, x, y, C_QuestLog.GetTitleForQuestID(id) or EllesmereUI.L("Quest")) end
end

local function Quest()
    Choose(QuestPoint(C_SuperTrack.GetSuperTrackedQuestID()))
end

local function Corpse()
    local start = ns.Player()
    local position = start and C_DeathInfo.GetCorpseMapPosition(start.map)
    if issecretvalue(position) then return Choose(nil) end
    Choose(position and ns.Point(start.map, position.x, position.y, EllesmereUI.L("Corpse")))
end

local function ServiceMode(value, key)
    nearby = value
    serviceFilter = key and ns.ServiceFlag(key)
    Follow()
    serviceButton:SetText(nearby and EllesmereUI.L("All places") or EllesmereUI.L("Nearby"))
    local label = key == "TRAINER" and EllesmereUI.L("Trainer") or key == "AUCTIONEER" and EllesmereUI.L("Auctioneer")
    search:SetText(label or "")
    Browse(true)
end

local function Nearby(key)
    Page(false)
    if nearby and not key then return ServiceMode(false) end
    if serviceReady then return ServiceMode(true, key) end
    if indexing then indexing.key = key; return end
    local token = { key = key }
    indexing = token
    local function Batch()
        if indexing ~= token then return end
        local done, count, total = ns.ServiceBatch()
        if not done then
            serviceButton:SetText(("%d%%"):format(100 * count / math.max(1, total)))
            RunNextFrame(Batch)
            return
        end
        indexing = nil
        if total == 0 then
            serviceButton:SetText(EllesmereUI.L("Nearby"))
            status:SetText(EllesmereUI.L("Nearby requires QuestieDB API 6 and a known faction."))
            return
        end
        serviceReady = true
        ServiceMode(true, token.key)
    end
    Batch()
end

local function Replan()
    Browse(false)
    Plan()
end

local function RememberHome(clear)
    if clear then
        local saved = E.CharData("routeHome")
        if saved then wipe(saved) end
        Plan()
        status:SetText(EllesmereUI.L("Hearthstone shortcut removed."))
        return
    end
    local p = ns.Player()
    local bind = E.PlainString(GetBindLocation())
    if not bind or not p or not IsResting() or bind ~= E.PlainString(GetMinimapZoneText()) then
        status:SetText(EllesmereUI.L("Stand inside your bound inn to record its position."))
        return
    end
    local saved = E.CharData("routeHome", true)
    if not saved then return end
    saved.map, saved.x, saved.y, saved.bind = p.map, p.x, p.y, bind
    Plan()
    status:SetText(EllesmereUI.Lf("Saved Hearthstone location: %s", bind))
end

local function FlightMode()
    if not E._FlightTimerRoutes then
        flightButton:SetText(dock and EllesmereUI.L("Flights off") or EllesmereUI.L("No flight data"))
    else
        flightButton:SetText(noFlight and EllesmereUI.L("Flights off") or EllesmereUI.L("Flights on"))
    end
end

local function ToggleFlights()
    if not E._FlightTimerRoutes then
        status:SetText(EllesmereUI.L("Enable Forever Essentials to plan flights."))
        return
    end
    noFlight = not noFlight
    FlightMode()
    Plan()
end

local function StopGuide()
    ns.StopNavigation()
    status:SetText(EllesmereUI.L("Navigation stopped."))
end

local function BuildWindow()
    frame:SetSize(750, 542)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.035, .045, .055, .98)
    if E.SkinPluginWindow then
        E.SkinPluginWindow(frame, bg)
    else
        E.PP.CreateBorder(frame, .25, .28, .3, 1)
    end
    local title = Label(frame, 16, 15, 140, 17)
    title:SetText(EllesmereUI.L("Routes"))
    if view then view:Accent(title) else title:SetTextColor(E.GetAccentColor()) end
    Button(156, 11, 94, "Map pin", Pin)
    Button(256, 11, 98, "Quest", Quest)
    Button(360, 11, 88, "Corpse", Corpse)
    flightButton = Button(454, 11, 118, "Flights on", ToggleFlights)
    Button(578, 11, 100, "Replan", Replan)
    Button(690, 11, 44, "X", function() frame:Hide() end)
    serviceButton = Button(232, 59, 98, "Nearby", Nearby)
    header = Label(frame, 348, 64, 305, 14)
    eta = Label(frame, 658, 64, 76, 14)
    status = Label(frame, 16, 478, 718, 12)
    list, steps = Pane(16, 314, Choose), Pane(348, 386, Track)
    if ns.StartNavigation then
        Button(16, 502, 178, "Start navigation", function() Navigate(false) end)
        Button(202, 502, 178, "Route on map", function() Navigate(true) end)
        Button(388, 502, 170, "Stop navigation", StopGuide)
        Button(566, 502, 168, "Save inn", function() RememberHome(false) end)
    end
end

local function BuildSidebar()
    frame:SetAllPoints()
    local _, placesTab = Button(0, 0, 120, "Places", function() Page(false) end)
    local _, stepsTab = Button(126, 0, 120, "Steps", function() Page(true) end)
    frame.placesTab, frame.stepsTab = placesTab, stepsTab
    local nearbyButton
    serviceButton, nearbyButton = Button(154, 33, 92, "Nearby", Nearby)
    header = Label(frame, 3, 39, 177, 13)
    eta = Label(frame, 182, 39, 64, 13)
    status = Label(frame, -630, 422, 874, 12)
    list, steps = Pane(0, 246, Choose), Pane(0, 246, Track)
    frame.places = { search, nearbyButton, list }
    frame.directions = { header, eta, steps }
    local function Action(group, x, y, w, text, click)
        local label, b = Button(x, y, w, text, click)
        group[#group + 1] = b
        return label
    end
    Action(frame.places, 0, 351, 92, "Map pin", Pin)
    Action(frame.places, 98, 351, 80, "Quest", Quest)
    Action(frame.places, 184, 351, 62, "Corpse", Corpse)
    flightButton = Action(frame.places, 0, 384, 108, "Flights on", ToggleFlights)
    Action(frame.places, 114, 384, 132, "Save inn", function() RememberHome(false) end)
    Action(frame.directions, 0, 351, 153, "Start navigation", function() Navigate(false) end)
    Action(frame.directions, 159, 351, 87, "Map", function() Navigate(true) end)
    Action(frame.directions, 0, 384, 120, "Stop", StopGuide)
    Action(frame.directions, 126, 384, 120, "Replan", Replan)
end

local function Build()
    frame = CreateFrame("Frame", nil, dock or UIParent)
    frame:Hide()
    search = CreateFrame("EditBox", nil, frame)
    search:SetPoint("TOPLEFT", dock and 0 or 16, dock and -32 or -58)
    search:SetSize(dock and 148 or 206, 28)
    if view then view:Font(search, 13) else search:SetFont(E.GetFontPath(), 13, "") end
    search:SetTextInsets(7, 7, 0, 0)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    E.PP.CreateBorder(search, .26, .29, .31, 1)
    local hint = Label(search, 7, 6, dock and 134 or 190, 12)
    hint:SetText(EllesmereUI.L("Search places"))
    hint:SetTextColor(.65, .71, .76)
    search:SetScript("OnTextChanged", function(self, user)
        hint:SetShown(self:GetText() == "")
        if user then
            CancelIndexing()
            serviceFilter = nil
            Browse(true)
        end
    end)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    if dock then BuildSidebar() else BuildWindow() end
    eta:SetTextColor(E.GetAccentColor())
    frame:SetScript("OnEvent", function(_, event)
        if pending then
            if event == "TAXI_NODE_STATUS_CHANGED" then pending.taxi = true end
            return
        end
        local token = {}
        token.taxi = event == "TAXI_NODE_STATUS_CHANGED"
        pending = token
        RunNextFrame(function()
            if token ~= pending then return end
            pending = nil
            local player = ns.Player()
            if token.taxi then ns.Network(true) end
            local changed = (player and player.map) ~= currentMap
            if changed or token.taxi or nearby then Browse(changed) end
            Plan()
        end)
    end)
    frame:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        indexing, pending = nil, nil
        search:ClearFocus()
        search:SetText("")
        E.HideWidgetTooltip()
        if dock then
            ns.PreviewRoute()
            dock:Close()
        end
    end)
    if not dock then
        if view then view:Attach(frame) end
        E.RegisterEscapeClose(frame)
    end
    frame.controls = { search, list, steps, status, header, eta, flightButton, serviceButton }
    if dock then sidebar = frame else standalone = frame end
end

function E.CloseTravelPlanner()
    if frame and frame:IsShown() then frame:Hide() end
end

local function Open(command)
    local host = E.AtlasTravelHost and E.AtlasTravelHost()
    if not frame or dock ~= host then
        E.CloseTravelPlanner()
        dock = host
        if dock then frame = sidebar else frame = standalone end
        if not frame then Build() end
        search, list, steps, status, header, eta, flightButton, serviceButton = unpack(frame.controls)
    end
    if not frame:IsShown() then
        if view and not (ns.Navigating and ns.Navigating()) then noFlight = view:Prefs().avoidFlights end
        if not dock then frame:SetScale(math.min(1, UIParent:GetWidth() / 770, UIParent:GetHeight() / 562)) end
        frame:Show()
        ns.Network(true)
        FlightMode()
        ServiceMode(false)
        Plan()
        Page(target ~= nil)
        frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        frame:RegisterEvent("PLAYER_ENTERING_WORLD")
        frame:RegisterEvent("PLAYER_UNGHOST")
        frame:RegisterEvent("PLAYER_DEAD")
        frame:RegisterEvent("TAXI_NODE_STATUS_CHANGED")
    end
    if command == "pin" then Pin()
    elseif command == "quest" then Quest()
    elseif command == "corpse" then Corpse()
    elseif command == "home" then RememberHome(false)
    elseif command == "forget" then RememberHome(true)
    elseif command == "go" then Navigate(false)
    elseif command == "map" then Navigate(true)
    elseif command == "nearby" then
        if not nearby then Nearby() end
    elseif command and command ~= "" then
        local id, x, y = command:match("^(%d+)%s+([%d%.]+)%s+([%d%.]+)$")
        id, x, y = tonumber(id), tonumber(x), tonumber(y)
        Choose(id and x and y and ns.Point(id, x / 100, y / 100),
            EllesmereUI.L("/euiroute pin | quest | corpse | nearby | home | forget | mapID x y"))
    end
end

function E.StartAtlasRoute(map, x, y, name)
    if InCombatLockdown() then return false end
    if not E.PlanTravelRoute(map, x, y, name) then return false end
    return Navigate(false)
end

-- The same normalized coordinates as C_Map. Only a step click places a pin.
function E.PlanTravelRoute(map, x, y, name)
    Open()
    frame:Raise()
    return Choose(ns.Point(map, x, y, name))
end

function E.OpenTravelPlanner()
    Open()
    frame:Raise()
end

function E.GetTravelGuidance()
    local step = frame and (frame:IsShown() or (ns.Navigating and ns.Navigating())) and steps.items[1]
    if step then return step.title .. "\n" .. step.detail end
end

function E.PlanQuestRoute(id)
    if InCombatLockdown() then return false end
    local point = QuestPoint(id)
    if not point then
        E.Print(EllesmereUI.L("No waypoint for this quest."))
        return false
    end
    E.OpenTravelPlanner()
    return Choose(point)
end

E.HasNearbyServices = ns.WorldData.HasQuestie

function E.OpenNearbyService(key)
    if key ~= "TRAINER" and key ~= "AUCTIONEER" then return end
    E.OpenTravelPlanner()
    Nearby(key)
end

SLASH_ELLESMEREUIROUTES1 = "/euiroute"
SlashCmdList.ELLESMEREUIROUTES = function(msg)
    if msg == "stop" and ns.StopNavigation then ns.StopNavigation()
    elseif msg == "" and frame and frame:IsShown() then frame:Hide() else Open(msg) end
end

if E.NewPluginWindow then
    view = E.NewPluginWindow(addon, "Travel", "Travel", "Routes",
        { avoidFlights=false, ignoreHome=false, arrowPosition="" }, function(key)
        if not key or key == "avoidFlights" then noFlight = view:Prefs().avoidFlights end
        if not key and ns.PlaceArrow then ns.PlaceArrow() end
        if frame and frame:IsShown() then FlightMode(); Plan() end
    end)
    ns.Window = view
    if view and E.RegisterSyncExclusions then E.RegisterSyncExclusions(view.db.folder, { "arrowPosition" }) end
end

E.RegisterPlugin(addon, {
    label = "Routes", modules = {{
        key = "Travel", title = "Route Planner", pages = { "Travel" },
        description = "Plan a journey with /euiroute. Click a step to track it.",
        buildPage = function(_, parent, y)
            local _, h = E.Widgets:DualRow(parent, y,
                { type = "button", text = "Open planner", onClick = function() Open() end },
                { type = "button", text = "Route to map pin", onClick = function() Open("pin") end })
            if view then
                y = y - h
                _, h = E.Widgets:DualRow(parent, y,
                    view:Option("toggle", "avoidFlights", "Avoid flights on open"),
                    view:Option("toggle", "ignoreHome", "Ignore Hearthstone"))
                return view:Rows(parent, y - h)
            end
            return math.abs(y - h)
        end,
    }},
})
