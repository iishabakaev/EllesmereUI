if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local db, quests, drops, names, ids, index, phase

-- AreaTable and Map, WoW Forever 1.60.1.71346. Quest zones use area IDs.
local function Areas()
    return {
        [209] = 33, [491] = 47, [717] = 34, [718] = 43, [719] = 48, [721] = 90,
        [722] = 129, [796] = 189, [1176] = 209, [1337] = 70, [1417] = 109,
        [1477] = 109, [1581] = 36, [1583] = 229, [1584] = 230, [2017] = 329,
        [2057] = 289, [2100] = 349, [2159] = 249, [2437] = 389, [2557] = 429,
        [16544] = 2959, [16560] = 2959, [16611] = 2999, [16732] = 2998,
        [16919] = 3065, [17803] = 230, [17804] = 229, [16550] = 2970,
        [16554] = 2974, [16620] = 2994, [16667] = 3001, [16842] = 3039,
    }
end

local function IndexItem(id)
    local sources = db.Item.npcDrops(id)
    if not sources then return end
    for _, npc in ipairs(sources) do
        local name = db.Npc.name(npc)
        if names[name] then
            local list = drops[name] or {}
            drops[name] = list
            if list[#list] ~= id then list[#list + 1] = id end
        end
    end
end

local areas
function ns.IndexSources()
    if not db then
        db = GetLibQuestieDB and GetLibQuestieDB(6, addon)
        if not db then return "QuestieDB unavailable" end
        quests, drops, names, areas = {}, {}, {}, Areas()
        for _, place in ipairs(ns.List("Dungeons")) do
            for _, boss in ipairs(place.bosses) do names[boss[2]] = true end
        end
        ids, index, phase = db.Quest.GetAllIds(), 1, "Quests"
    end
    if not ids then return "QuestieDB loaded" end
    local last = math.min(index + 63, #ids)
    for i = index, last do
        local id = ids[i]
        if phase == "Quests" then
            local map = areas[db.Quest.zoneOrSort(id)]
            if map then
                local list = quests[map] or {}
                quests[map] = list
                list[#list + 1] = id
            end
        else
            IndexItem(id)
        end
    end
    index = last + 1
    if index > #ids then
        if phase == "Drops" then
            ids, names, areas = nil, nil, nil
            return "QuestieDB loaded"
        end
        ids, index, phase = db.Item.GetAllIds(), 1, "Drops"
    end
    return ("%s   %d%%"):format(phase, 100 * (index - 1) / math.max(1, #ids)), true
end

function ns.Drops(name)
    if not drops or not drops[name] then return end
    local links = {}
    for _, id in ipairs(drops[name]) do
        links[#links + 1] = ("|Hitem:%d|h[%s]|h"):format(id, db.Item.name(id) or id)
    end
    return links
end

local function Starter(entity, id)
    local name = entity.name(id) or ("#" .. id)
    if entity.spawns then
        for area, points in pairs(entity.spawns(id) or {}) do
            local p = points[1]
            if p and p[1] >= 0 and p[2] >= 0 then
                return ("%s    %s %.1f, %.1f"):format(name, C_Map.GetAreaInfo(area) or area, p[1], p[2])
            end
        end
    end
    return name
end

function ns.QuestStarts(map, line)
    if not quests or not quests[map] then return end
    local q = db.Quest
    line("QuestieDB   /   Dungeon quests (all factions)", true)
    for _, id in ipairs(quests[map]) do
        local status = C_QuestLog.IsQuestFlaggedCompleted(id) and "[Done] "
            or C_QuestLog.GetLogIndexForQuestID(id) and "[Log] " or ""
        line(status .. (q.name(id) or id), true)
        local starts = q.startedBy(id) or {}
        for group, entity in ipairs({ db.Npc, db.Object, db.Item }) do
            for _, key in ipairs(starts[group] or {}) do
                line("    " .. Starter(entity, key))
            end
        end
    end
end
