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
        local name = names[db.Npc.name(npc)]
        if name then
            local list = drops[name] or {}
            drops[name] = list
            if list[#list] ~= id then list[#list + 1] = id end
        end
    end
end

local areas, linkCache, starterCache, locale
local function CheckLocale()
    local current = db.l10n and db.l10n.currentLocale
    if not linkCache or locale ~= current then
        locale, linkCache, starterCache = current, {}, {}
    end
end

function ns.IndexSources()
    if not db then
        db = GetLibQuestieDB and GetLibQuestieDB(6, addon)
        if not db then return EllesmereUI.L("QuestieDB unavailable") end
        quests, drops, names, areas = {}, {}, {}, Areas()
        CheckLocale()
        local aliases = locale and locale ~= GetLocale() and ns.BossNames and ns.BossNames(locale)
        for _, place in ipairs(ns.List("Dungeons")) do
            for _, boss in ipairs(place.bosses) do
                local en = boss[2]
                names[en] = en
                if boss.localized then names[boss.localized] = en end
                if boss.recorded then names[boss.recorded] = en end
                if aliases and aliases[boss[1]] then names[aliases[boss[1]]] = en end
            end
        end
        ids, index, phase = db.Quest.GetAllIds(), 1, "Quests"
    end
    if not ids then return EllesmereUI.L("QuestieDB loaded") end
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
            return EllesmereUI.L("QuestieDB loaded")
        end
        ids, index, phase = db.Item.GetAllIds(), 1, "Drops"
    end
    return ("%s   %d%%"):format(EllesmereUI.L(phase), 100 * (index - 1) / math.max(1, #ids)), true
end

function ns.Drops(name)
    if not drops or not drops[name] then return end
    CheckLocale()
    local links = linkCache[name] or {}
    linkCache[name] = links
    -- Indexing can append IDs between visible refreshes.
    for i = #links + 1, #drops[name] do
        local id = drops[name][i]
        links[#links + 1] = ("|Hitem:%d|h[%s]|h"):format(id, db.Item.name(id) or id)
    end
    return links
end

local starterMaps
local function Starter(entity, id)
    local name = entity.name(id) or ("#" .. id)
    if entity.spawns then
        if not starterMaps then
            starterMaps = {}
            for map, area in pairs(ns.Areas()) do starterMaps[area] = map end
        end
        local fallback
        for area, points in pairs(entity.spawns(id) or {}) do
            for _, p in ipairs(points) do
                local x, y = p[1], p[2]
                if x and y and x >= 0 and y >= 0 and x <= 100 and y <= 100 and (x > 0 or y > 0) then
                    local text = ("%s    %s %.1f, %.1f"):format(name, C_Map.GetAreaInfo(area) or area, x, y)
                    local zone = starterMaps[area]
                    if zone then return text, { zone = zone, x = x, y = y, text = text } end
                    fallback = fallback or text
                    break
                end
            end
        end
        if fallback then return fallback end
    end
    return name
end

function ns.HasQuestStarts(map)
    return quests and quests[map] ~= nil
end

local function Quest(id)
    if starterCache[id] then return starterCache[id] end
    local q = db.Quest
    local data = { name = q.name(id) or id }
    local starts = q.startedBy(id) or {}
    for group, entity in ipairs({ db.Npc, db.Object, db.Item }) do
        for _, key in ipairs(starts[group] or {}) do
            local text, pin = Starter(entity, key)
            data[#data + 1] = { text = "    " .. text, pin = pin }
        end
    end
    starterCache[id] = data
    return data
end

function ns.QuestStarts(map, line)
    if not ns.HasQuestStarts(map) then return end
    CheckLocale()
    line(EllesmereUI.L("QuestieDB   /   Dungeon quests (all factions)"), true)
    for _, id in ipairs(quests[map]) do
        local status = C_QuestLog.IsQuestFlaggedCompleted(id) and EllesmereUI.L("[Done]") .. " "
            or C_QuestLog.GetLogIndexForQuestID(id) and EllesmereUI.L("[Log]") .. " " or ""
        local quest = Quest(id)
        line(status .. quest.name, true)
        for _, start in ipairs(quest) do line(start.text, false, start.pin) end
    end
end
