if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local Log = C_QuestLog
local World = ns.WorldData
local db, areas

function ns.LoadSources()
    db = World.Questie(addon)
    if not db then return false end
    areas = World.Areas()
    return true
end

ns.IndexBatch = World.IndexQuests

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
        local points = World.Points(entity, key, area)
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

function ns.Collect(map, useDB, add, activeOnly)
    local area = useDB and areas and areas[map]
    local q = area and db.Quest
    World.Blizzard.MapQuests(map, add, q and function(id, done)
        if done then Locations(area, id, q.finishedBy(id), "?", add)
        else Locations(area, id, q.objectives(id), "*", add) end
    end)
    if activeOnly then return end
    local starts = area and World.QuestsInArea(area)
    if not starts then return end
    local _, _, raceID = UnitRace("player")
    local _, _, classID = UnitClass("player")
    local level = UnitLevel("player")
    if issecretvalue(raceID) or issecretvalue(classID) or issecretvalue(level) then return end
    if not raceID or not classID or not level or level < 1 then return end
    local race = db.Enum.raceMaskById[raceID]
    if not race then return end
    local class = 2 ^ (classID - 1)
    for _, id in ipairs(starts) do
        if Candidate(q, id, level, race, class) then
            Locations(area, id, q.startedBy(id), "~", add)
        end
    end
end

function ns.Title(id, useDB)
    return Log.GetTitleForQuestID(id) or (useDB and db and db.Quest.name(id)) or ("Quest " .. id)
end
