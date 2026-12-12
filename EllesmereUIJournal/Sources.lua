if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local World = ns.WorldData
local db, drops, names, ids, processed, sourcesByItem
local byMap, linked, rewards, areas, targets, cursor

local function Include(map, id)
    if not map then return end
    local maps = linked[id] or {}
    if maps[map] then return end
    linked[id], maps[map] = maps, true
    local list = byMap[map] or {}
    byMap[map], list[#list + 1] = list, id
end

-- A quest can be filed under its outdoor zone, class or profession. Only
-- infer a dungeon from targets confined to it, never from generic materials.
local function Location(entity, key)
    local map
    for area in pairs(entity.spawns(key) or {}) do
        if not areas[area] or (map and map ~= areas[area]) then return end
        map = areas[area]
    end
    return map
end

local function IndexTargets(id)
    local objectives = db.Quest.objectives(id)
    if not objectives then return end
    for _, row in ipairs(objectives[1] or {}) do Include(Location(db.Npc, row[1]), id) end
    for _, row in ipairs(objectives[2] or {}) do Include(Location(db.Object, row[1]), id) end
    for _, row in ipairs(objectives[5] or {}) do
        for _, key in ipairs(row[1]) do Include(Location(db.Npc, key), id) end
    end
    for _, row in ipairs(objectives[3] or {}) do
        local sources = db.Item.npcDrops(row[1]) or {}
        local objects = db.Item.objectDrops(row[1]) or {}
        local map
        for i = 1, #sources + #objects do
            local here = Location(i <= #sources and db.Npc or db.Object, sources[i] or objects[i - #sources])
            if not here or (map and map ~= here) then map = nil; break end
            map = here
        end
        Include(map, id)
    end
end

local function IndexItem(id)
    if db.Item.questRewards then
        for _, quest in ipairs(db.Item.questRewards(id) or {}) do
            if linked[quest] then
                local list = rewards[quest] or {}
                rewards[quest], list[#list + 1] = list, id
            end
        end
    end
    local sources = db.Item.npcDrops(id)
    if not sources then return end
    for _, npc in ipairs(sources) do
        local name = names[db.Npc.name(npc)]
        if name then
            local list = drops[name] or {}
            drops[name] = list
            if list[#list] ~= id then
                list[#list + 1] = id
                local bosses = sourcesByItem[id] or {}
                sourcesByItem[id], bosses[name] = bosses, true
            end
        end
    end
end

local linkCache, starterCache, locale, titles
local function CheckLocale()
    local current = db.l10n and db.l10n.currentLocale
    if not linkCache or locale ~= current then
        locale, linkCache, starterCache, titles = current, {}, {}, {}
    end
end

function ns.SourcesReady()
    return db and not names
end

function ns.IndexSources()
    if not db then
        db = World.Questie(addon)
        if not db then return EllesmereUI.L("QuestieDB unavailable") end
        drops, names, sourcesByItem = {}, {}, {}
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
    if not byMap then
        byMap, linked, rewards = {}, {}, {}
        areas = World.DungeonAreas()
        for _, map in pairs(areas) do
            for _, id in ipairs(World.DungeonStarts(map) or {}) do Include(map, id) end
        end
        if not db.Quest.objectives then areas = nil end
    end
    if areas then
        if not targets then targets, cursor = World.StartIndex(db.Quest), 0 end
        if not targets then return EllesmereUI.L("Objectives") .. "   0%", true end
        cursor = World.Batch(targets, cursor, IndexTargets)
        if cursor < #targets then
            return ("%s   %d%%"):format(EllesmereUI.L("Objectives"), 100 * cursor / #targets), true
        end
        areas, targets = nil, nil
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
        if ns.ResetCatalog then ns.ResetCatalog() end
        if ns.WishlistChanged then ns.WishlistChanged() end
    end
    return EllesmereUI.L("QuestieDB loaded")
end

function ns.DropIDs(name)
    return drops and drops[name]
end

function ns.DropSources(id)
    return sourcesByItem and sourcesByItem[id]
end

function ns.Drops(name)
    if not drops or not drops[name] then return end
    CheckLocale()
    local links = linkCache[name] or {}
    linkCache[name] = links
    -- Indexing can append IDs between visible refreshes.
    for i = #links + 1, #drops[name] do
        local id = drops[name][i]
        links[#links + 1] = ns.ItemLink(id)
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

local classicQuests, itemLinks, questNames, pendingItems, pendingQuests
local function InitClient()
    if classicQuests then return end
    classicQuests = ns.ClassicQuests and ns.ClassicQuests() or {}
    itemLinks, questNames, pendingItems, pendingQuests = {}, {}, {}, {}
end

function ns.HasQuestStarts(map)
    InitClient()
    return classicQuests[map] ~= nil or (byMap and byMap[map] ~= nil)
end

function ns.ClientLink(id)
    InitClient()
    if itemLinks[id] then return itemLinks[id] end
    if pendingItems[id] or not C_Item.GetItemInfo then return end
    local _, link = C_Item.GetItemInfo(id)
    if link then
        itemLinks[id] = link
    elseif C_Item.RequestLoadItemDataByID then
        pendingItems[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
    return link
end

function ns.QuestLoaded(id)
    return questNames and questNames[id] ~= nil
end

local questQueue
local function LoadQuests(queue)
    if questQueue ~= queue then return end
    for i = queue.first, math.min(queue.first + 7, #queue) do
        local id = queue[i]
        if pendingQuests[id] then C_QuestLog.RequestLoadQuestByID(id) end
        queue.first = i + 1
    end
    if queue.first <= #queue then
        RunNextFrame(function() LoadQuests(queue) end)
    else
        questQueue = nil
    end
end

local function ClientTitle(id)
    if questNames[id] then return questNames[id] end
    if pendingQuests[id] or not C_QuestLog.GetTitleForQuestID then return end
    local name = C_QuestLog.GetTitleForQuestID(id)
    if name and name ~= "" then
        questNames[id] = name
        return name
    end
    if C_QuestLog.RequestLoadQuestByID then
        pendingQuests[id] = true
        if not questQueue then
            local queue = { first = 1 }
            questQueue = queue
            RunNextFrame(function() LoadQuests(queue) end)
        end
        questQueue[#questQueue + 1] = id
    end
end

function ns.DataLoaded(event, id, success)
    if not classicQuests or issecretvalue(id) or issecretvalue(success) then return end
    local pending = event == "ITEM_DATA_LOAD_RESULT" and pendingItems or pendingQuests
    if not pending[id] or not success then return end
    pending[id] = nil
    if pending == pendingQuests then
        local title = C_QuestLog.GetTitleForQuestID(id)
        if title and title ~= "" then questNames[id] = title end
        return true, questNames[id]
    end
    return true
end

function ns.ClearRequests()
    if classicQuests then pendingItems, pendingQuests, questQueue = {}, {}, nil end
end

local function Quest(id)
    if starterCache[id] then return starterCache[id] end
    local q = db.Quest
    local data = { objectives = q.objectivesText and q.objectivesText(id),
        level = q.requiredLevel and q.requiredLevel(id) }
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

function ns.QuestRows(place, rows, known)
    if not ns.HasQuestStarts(place.key) then return end
    if db then CheckLocale() end
    known = known or {}
    local function Add(id)
        if known[id] then return end
        local status = C_QuestLog.IsQuestFlaggedCompleted(id) and EllesmereUI.L("[Done]") .. " "
            or C_QuestLog.GetLogIndexForQuestID(id) and EllesmereUI.L("[Log]") .. " " or ""
        local name = titles and titles[id]
        if not name and linked and linked[id] then
            name = db.Quest.name(id)
            titles[id] = name
        end
        name = name or ClientTitle(id) or ("#" .. id)
        rows[#rows + 1] = { key = id, name = status .. name, header = place.name, icon = "Interface\\GossipFrame\\AvailableQuestIcon",
            search = place.name .. " " .. name .. " " .. id, quest = id }
        known[id] = true
    end
    for _, id in ipairs(byMap and byMap[place.key] or {}) do Add(id) end
    for _, id in ipairs(classicQuests[place.key] or {}) do Add(id) end
end

function ns.QuestInfo(id)
    if not linked or not linked[id] then return end
    CheckLocale()
    return Quest(id), rewards[id]
end

function ns.ItemLink(id)
    if not linkCache[id] then
        linkCache[id] = ("|Hitem:%d|h[%s]|h"):format(id, db.Item.name(id) or id)
    end
    return linkCache[id]
end
