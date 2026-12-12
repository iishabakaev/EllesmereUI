if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local E = EllesmereUI
if not E.IS_FOREVER then return end
local Map = C_Map
local sizes, names, data, network
local function Zone(id)
    if not names[id] then
        local info = Map.GetMapInfo(id)
        names[id] = info and info.name or ("#" .. id)
    end
    return names[id]
end
ns.Zone = Zone

function ns.Point(map, x, y, name)
    if issecretvalue(map) or issecretvalue(x) or issecretvalue(y) then return end
    if type(map) ~= "number" or map < 1 or map > 2147483647 or map % 1 ~= 0 then return end
    if type(x) ~= "number" or type(y) ~= "number" or not (x >= 0 and y >= 0 and x <= 1 and y <= 1) then return end
    return { map = map, x = x, y = y, name = name }
end

function ns.Player()
    local map = Map.GetBestMapForUnit("player")
    if issecretvalue(map) or not map then return end
    local pos = Map.GetPlayerMapPosition(map, "player")
    if not issecretvalue(pos) and pos then return ns.Point(map, pos.x, pos.y) end
end

function ns.Distance(a, b)
    if a.map ~= b.map then return end
    local size = sizes[a.map]
    if not size then
        local w, h = Map.GetMapWorldSize(a.map)
        if not w or w <= 0 or not h or h <= 0 then return end
        size = { w, h }
        sizes[a.map] = size
    end
    local dx, dy = (b.x - a.x) * size[1], (b.y - a.y) * size[2]
    return math.sqrt(dx * dx + dy * dy)
end

-- City sides of the zone gates, projected with UiMapAssignment 1.60.1.70338.
local function AddGates(exits)
    exits[1453] = { {74.7,94.1,1429} }
    exits[1454] = { {49.4,95.4,1411} }
    exits[1455] = { {15.1,83.5,1426} }
    exits[1456] = { {30.1,28.2,1412} }
    exits[1457] = { {59.1,43.6,1438} }
    exits[1458] = { {66.4,0.1,1420} }
end

local function Add(net, p)
    local group = net.zones[p.map] or {}
    net.zones[p.map] = group
    group[#group + 1] = p
    p.edges = {}
    return p
end

local function Link(from, to, kind, seconds)
    from.edges[#from.edges + 1] = { from = from, to = to, kind = kind, seconds = seconds }
end

-- Southshore, Auberdine and Menethil share a one-way circuit. Match the
-- arrival dock by its next departure rather than adding a reverse sailing.
local circuit = { [1424] = 1439, [1439] = 1437, [1437] = 1424 }

local function Crossings(net, source, roads, faction)
    local points = {}
    for map, rows in pairs(source) do
        for _, row in ipairs(rows) do
            points[row] = Add(net, ns.Point(map, row[1] / 100, row[2] / 100, Zone(map)))
        end
    end
    local times = { road = 4, tram = 90, boat = 150, zeppelin = 150, skycutter = 150 }
    for row, from in pairs(points) do
        local dest = roads and row[3] or row[4]
        local kind = roads and "road" or row[3]
        local allowed = roads or (kind == "zeppelin" and faction == "Horde")
            or (kind == "tram" and faction == "Alliance") or kind == "skycutter"
            or (kind == "boat" and (faction == "Alliance" or dest == 1413 or dest == 1434
                or dest == 1444 or dest == 2548 or dest == 1446))
        if allowed then
            local nextStop = kind == "boat" and circuit[from.map] == dest and circuit[dest] or from.map
            for _, back in ipairs(source[dest] or {}) do
                if row ~= back and ((roads and back[3] == from.map)
                    or (not roads and back[3] == kind and back[4] == nextStop)) then
                    Link(from, points[back], kind, times[kind])
                    break
                end
            end
        end
    end
end

function ns.Destination(p)
    if not p then return end
    local info = Map.GetMapInfo(p.map)
    if not info then return end
    if p.map == 1414 or p.map == 1415 or (Enum.UIMapType and info.mapType == Enum.UIMapType.Continent) then
        local zone = Map.GetMapInfoAtPosition(p.map, p.x, p.y)
        if not zone or not ns.Network().zones[zone.mapID] then return end
        local l, r, t, b = Map.GetMapRectOnMap(zone.mapID, p.map)
        if not l or r <= l or b <= t then return end
        p = ns.Point(zone.mapID, (p.x - l) / (r - l), (p.y - t) / (b - t), p.name)
        if not p then return end
    end
    p.name = E.PlainString(p.name) or Zone(p.map)
    return p
end

local function Flights(net, faction)
    local flags = Enum.FlightPathFaction
    local mine = flags[faction]
    if not mine then return end
    local known, nodes = {}, {}
    for map in pairs(net.zones) do
        for _, n in ipairs(C_TaxiMap.GetTaxiNodesForMap(map) or {}) do
            if (n.faction == flags.Neutral or n.faction == mine) and not n.name:find("^zz")
                and not issecretvalue(n.position) and n.position then
                local point = ns.Point(map, n.position.x, n.position.y, n.name)
                if point then
                    -- Overlapping zone rectangles can report the same flight master.
                    local score = (point.x - .5)^2 + (point.y - .5)^2
                    if map >= 1453 and map <= 1458 then score = score - 1 end
                    local old = nodes[n.nodeID]
                    if not old or score < old.score then
                        point.score, point.unknown = score, n.isUndiscovered
                        nodes[n.nodeID] = point
                    end
                end
            end
        end
    end
    for id, p in pairs(nodes) do
        p.kind = "flight"
        net.destinations[#net.destinations + 1] = p
        -- A selected destination may outlive this graph after taxi discovery.
        if not p.unknown then known[id] = Add(net, ns.Point(p.map, p.x, p.y, p.name)) end
    end
    if not E._FlightTimerRoutes then return end
    local timer = E._FlightTimer
    local estimate = timer and timer.HopEstimator and timer.HopEstimator()
    for key, yards in pairs(E._FlightTimerRoutes) do
        local a, b = math.floor(key / 10000), key % 10000
        if known[a] and known[b] then
            Link(known[a], known[b], "flight", 5 + (estimate and estimate(a, b, yards) or yards / 30.4))
        end
    end
end

function ns.Network(rebuild)
    if network and not rebuild then return network end
    if not data then
        sizes, names, data = {}, {}, ns.MapTravelData()
        AddGates(data.exits)
    end
    local net = { zones = {}, destinations = {} }
    local faction = UnitFactionGroup("player")
    if issecretvalue(faction) then faction = nil end
    Crossings(net, data.exits, true, faction)
    Crossings(net, data.transports, false, faction)
    Flights(net, faction)
    for map in pairs(net.zones) do
        net.destinations[#net.destinations + 1] = ns.Point(map, .5, .5, EllesmereUI.Lf("%s (zone center)", Zone(map)))
    end
    for map, rows in pairs(data.instances) do
        for _, v in ipairs(rows) do
            local name = E.PlainString(GetRealZoneText(v[3])) or ("#" .. v[3])
            if v[5] then name = name .. " - " .. E.L(v[5]) end
            local p = ns.Point(map, v[1] / 100, v[2] / 100, name)
            p.kind, p.instance = "instance", v[3]
            net.destinations[#net.destinations + 1] = p
        end
    end
    network = net
    return net
end

-- Dijkstra over a bounded set of gateways. Walking edges stay inside each zone.
-- The frontier holds each discovered node once, without building a dense graph.
local empty = {}
function ns.Plan(start, goal, flights, ghost, home)
    local net = ns.Network()
    local dist, prev, open = { [start] = 0 }, {}, { start }
    local function Relax(a, b, seconds, edge)
        local score = dist[a] + seconds
        if dist[b] and dist[b] <= score then return end
        if not dist[b] then open[#open + 1] = b end
        dist[b] = score
        prev[b] = edge or { from = a, to = b, kind = "walk", seconds = seconds }
    end
    local function Walk(a, b)
        if dist[b] and dist[b] <= dist[a] then return end
        local yards = ns.Distance(a, b)
        if yards then Relax(a, b, yards / 7) end
    end
    if home and not ghost then
        Relax(start, home, 10, { from = start, to = home, kind = "hearth", seconds = 10 })
    end
    while #open > 0 do
        local best = 1
        for i = 2, #open do
            if dist[open[i]] < dist[open[best]] then best = i end
        end
        local a = open[best]
        open[best] = open[#open]
        open[#open] = nil
        if a == goal then break end
        if a.map == goal.map then Walk(a, goal) end
        for _, b in ipairs(net.zones[a.map] or empty) do Walk(a, b) end
        for _, edge in ipairs(a.edges or empty) do
            if edge.kind == "road" or (not ghost and (edge.kind ~= "flight" or flights)) then
                Relax(a, edge.to, edge.seconds, edge)
            end
        end
    end
    if not dist[goal] then return end
    local steps, step = {}, prev[goal]
    while step do
        table.insert(steps, 1, step)
        step = prev[step.from]
    end
    return steps, dist[goal]
end
