if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local E = EllesmereUI
-- Each consumer includes this file in its own TOC, even without Essentials enabled.
if E._WorldData then ns.WorldData = E._WorldData; return end

local Blizzard = {}
local World = { Blizzard = Blizzard }
E._WorldData, ns.WorldData = World, World

function Blizzard.RequestOffers(map, info)
    if not (C_QuestLine and C_QuestLine.RequestQuestLinesForMap and MapUtil and MapUtil.ShouldMapTypeShowQuests) then return end
    info = info or C_Map.GetMapInfo(map)
    if info and MapUtil.ShouldMapTypeShowQuests(info.mapType) then
        C_QuestLine.RequestQuestLinesForMap(map)
    end
end

-- Player state is always live. Never cache quest progress or eligibility.
function Blizzard.MapQuests(map, add, supplement)
    local log = C_QuestLog
    for _, point in ipairs(log.GetQuestsOnMap(map) or {}) do
        local id = point.questID
        if id and log.IsOnQuest(id) then
            add(id, point.x, point.y, log.IsComplete(id) and "?" or "*")
        end
    end
    for i = 1, log.GetNumQuestLogEntries() do
        local info = log.GetInfo(i)
        if info and not info.isHeader and not info.isHidden and info.questID then
            local id = info.questID
            local done = log.IsComplete(id)
            local x, y = log.GetNextWaypointForMap(id, map)
            local full = add(id, x, y, done and "?" or "*", info.title)
            if supplement and not full then supplement(id, done) end
        end
    end
    if C_QuestLine and C_QuestLine.GetAvailableQuestLines then
        for _, offer in ipairs(C_QuestLine.GetAvailableQuestLines(map) or {}) do
            if not offer.isHidden and not log.IsOnQuest(offer.questID) then
                add(offer.questID, offer.x, offer.y, "!", offer.questName)
            end
        end
    end
end

function Blizzard.DungeonQuests(list)
    local header
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local q = C_QuestLog.GetInfo(i)
        if q and q.isHeader then
            header = q.title
        elseif q and not q.isHidden and q.questID then
            local tag = C_QuestLog.GetQuestTagInfo(q.questID)
            if tag and (tag.tagID == 81 or tag.tagID == 62) then
                list[#list + 1] = { key = q.questID, name = q.title, header = header,
                    search = (header or "") .. " " .. q.title }
            end
        end
    end
end

function Blizzard.Waypoint(id, fallbackMap)
    local map, x, y = C_QuestLog.GetNextWaypoint(id)
    if issecretvalue(map) or issecretvalue(x) or issecretvalue(y) then return end
    if map and x and y then return map, x, y end
    map = map or fallbackMap
    if not map then return end
    x, y = C_QuestLog.GetNextWaypointForMap(id, map)
    if issecretvalue(x) or issecretvalue(y) then return end
    if x and y then return map, x, y end
    for _, point in ipairs(C_QuestLog.GetQuestsOnMap(map) or {}) do
        if point.questID == id then return map, point.x, point.y end
    end
end

-- Share a soft 1 ms allowance across quest, item and service workers.
-- GetTime is constant within a frame. Check after each record, never mid-read.
local frame, spent
local function StartWork()
    local now = GetTime()
    if frame ~= now then frame, spent = now, 0 end
    if spent < 1 then return debugprofilestop() end
end

-- GetAllIds is one indivisible provider call. Charge it before decoding rows.
function World.StartIndex(entity)
    local start = StartWork()
    if not start then return end
    local ids = entity.GetAllIds()
    spent = spent + math.max(0, debugprofilestop() - start)
    return ids
end

function World.Batch(ids, processed, visit)
    local start = StartWork()
    if not start then return processed end
    for i = processed + 1, math.min(processed + 64, #ids) do
        visit(ids[i])
        processed = i
        if spent + debugprofilestop() - start >= 1 then break end
    end
    spent = spent + math.max(0, debugprofilestop() - start)
    return processed
end

local makeAreas = ns.Areas
local db, areas, ids, processed, buckets, dungeons
function World.HasQuestie()
    return E.IS_FOREVER and (type(GetLibQuestieDB) == "function"
        or (C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist("QuestieDB")))
end

function World.Questie(addon)
    if not db and E.IS_FOREVER and type(GetLibQuestieDB) == "function" then db = GetLibQuestieDB(6, addon) end
    return db
end

-- Only an explicit source or service button may ask to enable the addon.
function World.RequestQuestie()
    if type(GetLibQuestieDB) == "function" then return true end
    if not World.HasQuestie() then
        E.Print(EllesmereUI.L("Install QuestieDB with API contract 6 for extra locations."))
        return false
    end
    if InCombatLockdown() then
        E.Print(EllesmereUI.L("Load QuestieDB outside combat."))
        return false
    end
    local guid = UnitGUID("player")
    if guid and C_AddOns.GetAddOnEnableState("QuestieDB", guid) == Enum.AddOnEnableState.None then
        E:ShowConfirmPopup({
            title = "QuestieDB",
            message = EllesmereUI.L("QuestieDB is installed but disabled. Enable it for this character and reload the interface?"),
            confirmText = "Enable & Reload", cancelText = "Cancel", reload = true,
            onConfirm = function() C_AddOns.EnableAddOn("QuestieDB", guid) end,
        })
        return false
    end
    if C_AddOns.IsAddOnLoadOnDemand("QuestieDB") then C_AddOns.LoadAddOn("QuestieDB") end
    if type(GetLibQuestieDB) == "function" then return true end
    E.Print(EllesmereUI.L("QuestieDB did not load. Check the AddOns list and reload the interface."))
    return false
end

function World.Areas()
    areas = areas or makeAreas()
    return areas
end

-- QuestieDB returns copies. Retain only small, read-only point lists in the
-- last requested zone. The service index itself never fills this cache.
local zone, points
function World.Points(entity, id, area)
    if zone ~= area then zone, points = area, {} end
    local slot = id % 128
    local entry = points[slot]
    if entry and entry.entity == entity and entry.id == id then return entry.list end
    local spawns = entity.spawns(id)
    local list = spawns and spawns[area]
    if not list or #list <= 64 then
        points[slot] = { entity = entity, id = id, list = list }
    end
    return list
end

-- AreaTable and Map, WoW Forever 1.60.1.71346. Quest zones use area IDs.
function World.DungeonAreas()
    return {
        [133] = 90, [978] = 209, [1517] = 70, [1717] = 47,
        [209] = 33, [491] = 47, [717] = 34, [718] = 43, [719] = 48, [721] = 90,
        [722] = 129, [796] = 189, [1176] = 209, [1337] = 70, [1417] = 109,
        [1477] = 109, [1581] = 36, [1583] = 229, [1584] = 230, [2017] = 329,
        [2057] = 289, [2100] = 349, [2159] = 249, [2437] = 389, [2557] = 429,
        [16544] = 2959, [16560] = 2959, [16611] = 2999, [16732] = 2998,
        [16919] = 3065, [17803] = 230, [17804] = 229, [16550] = 2970,
        [16554] = 2974, [16620] = 2994, [16667] = 3001, [16842] = 3039,
    }
end

local function IndexQuest(id)
    local bucket = buckets[db.Quest.zoneOrSort(id)]
    if bucket then bucket[#bucket + 1] = id end
end

-- Contract 6 exposes all quest IDs. Index once and resolve details per zone.
function World.IndexQuests()
    if not buckets then
        ids = World.StartIndex(db.Quest)
        if not ids then return false, 0, 0 end
        processed, buckets, dungeons = 0, {}, {}
        for _, area in pairs(World.Areas()) do buckets[area] = {} end
        -- Several dungeon areas can map to the same instance. Share one list.
        for area, instance in pairs(World.DungeonAreas()) do
            local bucket = dungeons[instance] or {}
            dungeons[instance], buckets[area] = bucket, bucket
        end
    end
    if ids then
        processed = World.Batch(ids, processed, IndexQuest)
        if processed == #ids then ids = nil end
    end
    return not ids, processed, ids and #ids or processed
end

function World.QuestsInArea(area)
    local list = not ids and buckets and buckets[area]
    if list and #list > 0 then return list end
end

function World.DungeonStarts(instance)
    local list = not ids and dungeons and dungeons[instance]
    if list and #list > 0 then return list end
end
