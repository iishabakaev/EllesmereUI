if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local World = ns.WorldData
local db, drops, names, ids, processed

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

local linkCache, starterCache, locale
local function CheckLocale()
    local current = db.l10n and db.l10n.currentLocale
    if not linkCache or locale ~= current then
        locale, linkCache, starterCache = current, {}, {}
    end
end

function ns.IndexSources()
    if not db then
        db = World.Questie(addon)
        if not db then return EllesmereUI.L("QuestieDB unavailable") end
        drops, names = {}, {}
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
    end
    local ready, count, total = World.IndexQuests()
    if not ready then
        return ("%s   %d%%"):format(EllesmereUI.L("Quests"), 100 * count / math.max(1, total)), true
    end
    if not ids and names then
        ids, processed = World.StartIndex(db.Item), 0
        if not ids then return EllesmereUI.L("Drops") .. "   0%", true end
    end
    if ids then
        processed = World.Batch(ids, processed, IndexItem)
        if processed < #ids then
            return ("%s   %d%%"):format(EllesmereUI.L("Drops"), 100 * processed / #ids), true
        end
        ids, names = nil, nil
    end
    return EllesmereUI.L("QuestieDB loaded")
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
            for map, area in pairs(World.Areas()) do starterMaps[area] = map end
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
    return db and World.DungeonStarts(map) ~= nil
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
    for _, id in ipairs(World.DungeonStarts(map)) do
        local status = C_QuestLog.IsQuestFlaggedCompleted(id) and EllesmereUI.L("[Done]") .. " "
            or C_QuestLog.GetLogIndexForQuestID(id) and EllesmereUI.L("[Log]") .. " " or ""
        local quest = Quest(id)
        line(status .. quest.name, true)
        for _, start in ipairs(quest) do line(start.text, false, start.pin) end
    end
end
