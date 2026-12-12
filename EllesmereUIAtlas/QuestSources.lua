if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local Log = C_QuestLog
local db, areas, ids, starts, index

-- Build only on request, in bounded batches. Pause while hidden.
function ns.LoadSources()
    if not EllesmereUI.IS_FOREVER or not GetLibQuestieDB then return false end
    db = db or GetLibQuestieDB(6, addon)
    if not db then return false end
    if not starts then
        areas, ids, starts, index = ns.Areas(), db.Quest.GetAllIds(), {}, 1
    end
    return true
end

function ns.IndexBatch()
    if not ids then return true end
    local last = math.min(index + 63, #ids)
    for i = index, last do
        local id = ids[i]
        local area = db.Quest.zoneOrSort(id)
        if area and area > 0 then
            local bucket = starts[area] or {}
            starts[area] = bucket
            bucket[#bucket + 1] = id
        end
    end
    index = last + 1
    if index > #ids then ids = nil end
    return not ids
end

local function Matches(mask, flag)
    return not mask or mask == 0 or (flag and math.floor(mask / flag) % 2 == 1)
end

local function Met(id)
    if id < 0 then return Log.IsOnQuest(-id) end
    return Log.IsQuestFlaggedCompleted(id)
end

local function Candidate(q, id, level, race, class)
    if Log.IsOnQuest(id) or Log.IsQuestFlaggedCompleted(id) then return false end
    if (q.requiredLevel(id) or 0) > level then return false end
    local max = q.requiredMaxLevel(id)
    if max and max > 0 and max < level then return false end
    if not Matches(q.requiredRaces(id), race) or not Matches(q.requiredClasses(id), class) then return false end
    local group = q.preQuestGroup(id)
    if group then
        for _, pre in ipairs(group) do if not Met(pre) then return false end end
    end
    local any = q.preQuestSingle(id)
    if not any or #any == 0 then return true end
    for _, pre in ipairs(any) do if Met(pre) then return true end end
    return false
end

local function Locations(area, id, targets, kind, add)
    if not targets then return end
    local function Spawn(entity, key)
        local zones = entity.spawns(key)
        local points = zones and zones[area]
        if not points then return end
        local name = entity.name(key)
        -- Sample spread-out points for dense creature spawns.
        for i = 1, #points, math.max(1, math.ceil(#points / 5)) do
            local p = points[i]
            if add(id, p[1] / 100, p[2] / 100, kind, nil, name) then return true end
        end
    end
    for group = 1, 3 do
        local list = targets[group]
        if list then
            for _, value in ipairs(list) do
                local key = type(value) == "table" and value[1] or value
                if group == 3 then
                    for _, mob in ipairs(db.Item.npcDrops(key) or {}) do
                        if Spawn(db.Npc, mob) then return end
                    end
                    for _, obj in ipairs(db.Item.objectDrops(key) or {}) do
                        if Spawn(db.Object, obj) then return end
                    end
                elseif Spawn(group == 1 and db.Npc or db.Object, key) then
                    return
                end
            end
        end
    end
end

function ns.Collect(map, useDB, add)
    local area = useDB and areas[map]
    local q = area and db.Quest
    for _, point in ipairs(Log.GetQuestsOnMap(map) or {}) do
        local id = point.questID
        if id and Log.IsOnQuest(id) then
            add(id, point.x, point.y, Log.IsComplete(id) and "?" or "*")
        end
    end
    for i = 1, Log.GetNumQuestLogEntries() do
        local info = Log.GetInfo(i)
        if info and not info.isHeader and not info.isHidden and info.questID then
            local id = info.questID
            local done = Log.IsComplete(id)
            local x, y = Log.GetNextWaypointForMap(id, map)
            local full = add(id, x, y, done and "?" or "*", info.title)
            if q and not full then
                if done then Locations(area, id, q.finishedBy(id), "?", add)
                else Locations(area, id, q.objectives(id), "*", add) end
            end
        end
    end
    if C_QuestLine and C_QuestLine.GetAvailableQuestLines then
        for _, offer in ipairs(C_QuestLine.GetAvailableQuestLines(map) or {}) do
            if not offer.isHidden and not Log.IsOnQuest(offer.questID) then
                add(offer.questID, offer.x, offer.y, "!", offer.questName)
            end
        end
    end
    if not q or ids or not starts[area] then return end
    local _, _, raceID = UnitRace("player")
    local _, _, classID = UnitClass("player")
    local level = UnitLevel("player")
    if issecretvalue(raceID) or issecretvalue(classID) or issecretvalue(level) then return end
    if not raceID or not classID or not level or level < 1 then return end
    local race = db.Enum.raceMaskById[raceID]
    if not race then return end
    local class = 2 ^ (classID - 1)
    for _, id in ipairs(starts[area]) do
        if Candidate(q, id, level, race, class) then
            Locations(area, id, q.startedBy(id), "~", add)
        end
    end
end

function ns.Title(id)
    return Log.GetTitleForQuestID(id) or (db and db.Quest.name(id)) or ("Quest " .. id)
end
