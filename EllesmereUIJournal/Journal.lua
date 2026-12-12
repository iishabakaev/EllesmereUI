if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local EUI = EllesmereUI
if not (EUI and EUI.IS_FOREVER and EUI.RegisterPlugin and EUI.CharData) then return end

local history = C_LootHistory
local state, places, bosses
local function Init()
    if state then return end
    state = EUI.CharData("dungeonJournal", true) or {}
    state.kills = state.kills or {}
    state.wanted = state.wanted or {}
    state.loot = state.loot or {}
    places, bosses = {}, {}
    local entrances = {}
    if ns.MapTravelData then
        for zone, list in pairs(ns.MapTravelData().instances) do
            for _, pin in ipairs(list) do
                local id = pin[3]
                entrances[id] = entrances[id] or {}
                local map = C_Map.GetMapInfo(zone)
                local text = ("%s   %.1f, %.1f"):format(map and map.name or zone, pin[1], pin[2])
                if pin[5] then text = text .. "   " .. pin[5] end
                table.insert(entrances[id], { text = text, zone = zone, x = pin[1], y = pin[2] })
            end
        end
    end
    local localized = ns.BossNames and ns.BossNames(GetLocale()) or {}
    for id, list in pairs(ns.Encounters()) do
        local name = EUI.PlainString(GetRealZoneText(id)) or ("#" .. id)
        local keywords = name
        for _, boss in ipairs(list) do
            bosses[boss[1]] = boss
            boss.localized = localized[boss[1]]
            boss.recorded = state.kills[boss[1]]
            keywords = keywords .. " " .. boss[2]
            if boss.localized then keywords = keywords .. " " .. boss.localized end
            if boss.recorded then keywords = keywords .. " " .. boss.recorded end
        end
        places[#places + 1] = { key = id, name = name, search = keywords, bosses = list, pins = entrances[id] }
    end
    table.sort(places, function(a, b) return a.name < b.name end)
end

function ns.Pin(pin)
    local function PrintPin()
        if C_Map.CanSetUserWaypointOnMap(pin.zone) then
            EUI.Print(("|cffffff00|Hworldmap:%d:%d:%d|h[%s]|h|r %s"):format(
                pin.zone, math.floor(pin.x * 100 + .5), math.floor(pin.y * 100 + .5),
                MAP_PIN_HYPERLINK, pin.text))
        end
    end
    if InCombatLockdown() then EUI.CombatQueue.Defer("JournalPin", PrintPin) else PrintPin() end
end

function ns.Kill(id, name)
    if issecretvalue(id) or not bosses[id] then return end
    state.kills[id] = EUI.PlainString(name) or bosses[id][2]
end

local function ItemID(link)
    return tonumber(link:match("item:(%d+)"))
end

local function Item(rows, link, label)
    local id = ItemID(link)
    local star = id and state.wanted[id] and "|cffffcf64* |r" or ""
    rows[#rows + 1] = { text = star .. (label or "") .. link, link = link, item = id }
end

function ns.Toggle(id, link)
    if state.wanted[id] then state.wanted[id] = nil else state.wanted[id] = link end
end

local function Plain(value)
    if not issecretvalue(value) then return value end
end

-- Keep the last 60 drops. A roll update replaces the same drop, including after reload.
local function Capture(encounter, drop)
    local link = EUI.PlainString(drop.itemHyperlink)
    local source = EUI.PlainString(encounter.encounterName)
    local start, key = Plain(drop.startTime), Plain(drop.lootListKey)
    if not (link and source and start and key and ItemID(link)) then return end
    local uid = encounter.encounterID .. ":" .. start .. ":" .. key .. ":" .. ItemID(link)
    local entry = { key = uid, link = link, name = source, start = start, votes = {},
        encounterID = encounter.encounterID }
    for _, vote in ipairs(Plain(drop.rollInfos) or {}) do
        if not issecretvalue(vote) then
            local player = EUI.PlainString(vote.playerName)
            if player then
                table.insert(entry.votes, { player, Plain(vote.state), Plain(vote.roll), Plain(vote.isWinner) })
            end
        end
    end
    local winner = Plain(drop.winner)
    entry.result = winner and EUI.PlainString(winner.playerName) or (Plain(drop.allPassed) and "All passed")
    entry.won = winner and Plain(winner.isSelf)
    local loot = state.loot
    for i, old in ipairs(loot) do
        if old.key == uid then loot[i] = entry; return end
    end
    table.insert(loot, entry)
    table.sort(loot, function(a, b)
        if a.start == b.start then return a.key > b.key end
        return a.start > b.start
    end)
    loot[61] = nil
end

function ns.Sync(id, key)
    if not (history and history.GetAllEncounterInfos and history.GetSortedDropsForEncounter) then return end
    if issecretvalue(id) or issecretvalue(key) then return end
    if id and key and history.GetInfoForEncounter and history.GetSortedInfoForDrop then
        local info = Plain(history.GetInfoForEncounter(id))
        local drop = Plain(history.GetSortedInfoForDrop(id, key))
        if info and drop and Plain(info.encounterID) then Capture(info, drop) end
        return
    end
    for _, info in ipairs(Plain(history.GetAllEncounterInfos()) or {}) do
        local current = not issecretvalue(info) and Plain(info.encounterID)
        if current and (not id or current == id) then
            for _, drop in ipairs(Plain(history.GetSortedDropsForEncounter(current)) or {}) do
                if not issecretvalue(drop) then Capture(info, drop) end
            end
        end
    end
end

function ns.List(tab)
    Init()
    if tab == "Dungeons" then return places end
    if tab == "Rolls" then return state.loot end
    local list = {}
    if tab == "Wishlist" then
        for id, link in pairs(state.wanted) do
            list[#list + 1] = { key = id, link = link, name = link }
        end
        table.sort(list, function(a, b) return a.key < b.key end)
    else
        local header
        for i = 1, C_QuestLog.GetNumQuestLogEntries() do
            local q = C_QuestLog.GetInfo(i)
            if q and q.isHeader then
                header = q.title
            elseif q and not q.isHidden then
                local tag = C_QuestLog.GetQuestTagInfo(q.questID)
                if tag and (tag.tagID == 81 or tag.tagID == 62) then
                    list[#list + 1] = { key = q.questID, name = q.title, header = header,
                        search = (header or "") .. " " .. q.title }
                end
            end
        end
    end
    return list
end

local function Rewards(rows, id, label, count, get)
    for i = 1, count(id) or 0 do
        local name, _, _, _, _, itemID = get(i, id)
        if itemID and itemID > 0 then
            Item(rows, "|Hitem:" .. itemID .. "|h[" .. (name or itemID) .. "]|h", label)
        end
    end
end

local votes = { [0] = "Need", "Off spec", "Transmog", "Greed", "Pending", "Pass" }
local function Result(entry)
    return entry.result == "All passed" and EllesmereUI.L("All passed") or entry.result
end

function ns.Details(tab, entry)
    local rows = {}
    local function Line(text, accent, pin)
        rows[#rows + 1] = { text = text, accent = accent, pin = pin }
    end
    if tab == "Dungeons" then
        for _, pin in ipairs(entry.pins or {}) do
            rows[#rows + 1] = { text = pin.text, pin = pin, accent = true }
        end
        local cleared = 0
        for _, boss in ipairs(entry.bosses) do
            if state.kills[boss[1]] then cleared = cleared + 1 end
        end
        Line(EllesmereUI.Lf("Recorded kills    %d / %d", cleared, #entry.bosses), true)
        for _, boss in ipairs(entry.bosses) do
            local name = state.kills[boss[1]]
            Line((name and "[x]   " or "[ ]   ") .. (boss.localized or name or boss[2]))
            local seen = {}
            for _, d in ipairs(state.loot) do
                local recorded = bosses[d.encounterID]
                local match = recorded == boss or (not recorded and
                    (d.name == boss[2] or d.name == name or d.name == boss.localized))
                local id = match and ItemID(d.link)
                if id and not seen[id] then
                    Item(rows, d.link, "    " .. EllesmereUI.L("Seen") .. "    ")
                    seen[id] = true
                end
            end
            for _, link in ipairs(ns.Drops(boss[2]) or {}) do
                if not seen[ItemID(link)] then Item(rows, link, "    DB    ") end
            end
        end
        ns.QuestStarts(entry.key, Line)
    elseif tab == "Quests" then
        local id = entry.key
        Line((entry.header or EllesmereUI.L("Quest")) .. (C_QuestLog.IsComplete(id) and "   " .. EllesmereUI.L("[Complete]") or ""), true)
        for _, o in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
            Line((o.finished and "[x]   " or "[ ]   ") .. (o.text or ""))
        end
        Rewards(rows, id, EllesmereUI.L("Reward") .. "    ", GetNumQuestLogRewards, GetQuestLogRewardInfo)
        Rewards(rows, id, EllesmereUI.L("Choose") .. "    ", GetNumQuestLogChoices, GetQuestLogChoiceInfo)
    elseif tab == "Rolls" then
        Item(rows, entry.link)
        Line(entry.name, true)
        Line(entry.result and (EllesmereUI.L("Result") .. "    " .. Result(entry)) or EllesmereUI.L("No result recorded"))
        for _, v in ipairs(entry.votes) do
            Line(("%s    %s    %s"):format(v[1], EUI.L(votes[v[2]] or "-"), v[3] or ""), v[4])
        end
    else
        Item(rows, entry.link)
        local seen, won = 0, 0
        for _, d in ipairs(state.loot) do
            if ItemID(d.link) == entry.key then
                seen = seen + 1
                if d.won then won = won + 1 end
                Line(d.name .. "    " .. (Result(d) or "-"))
            end
        end
        Line(EllesmereUI.Lf("Seen %d    Won %d    (last 60 drops)", seen, won), true)
    end
    return rows
end
