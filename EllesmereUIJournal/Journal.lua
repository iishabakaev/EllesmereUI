if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local EUI = EllesmereUI
if not (EUI and EUI.IS_FOREVER and EUI.RegisterPlugin and EUI.CharData) then return end

local history = C_LootHistory
local state, places, bosses, wantedCounts, catalog, byItem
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
    local art = ns.DungeonArt and ns.DungeonArt() or {}
    local gear = ns.ClassicGear and ns.ClassicGear() or {}
    local localized = ns.BossNames and ns.BossNames(GetLocale()) or {}
    for id, list in pairs(ns.Encounters()) do
        local name = EUI.PlainString(GetRealZoneText(id)) or ("#" .. id)
        local keywords = name
        for _, boss in ipairs(list) do
            bosses[boss[1]] = boss
            boss.gear = gear[boss[1]]
            boss.localized = localized[boss[1]]
            boss.recorded = state.kills[boss[1]]
            keywords = keywords .. " " .. boss[2]
            if boss.localized then keywords = keywords .. " " .. boss.localized end
            if boss.recorded then keywords = keywords .. " " .. boss.recorded end
        end
        places[#places + 1] = { key = id, name = name, search = keywords, icon = art[id], bosses = list, pins = entrances[id] }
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
    local count = id and C_Item.GetItemCount and C_Item.GetItemCount(id, true)
    local owned = not issecretvalue(count) and count and count > 0
    local star = id and state.wanted[id] and "|cffffcf64* |r" or ""
    if owned then
        star = star .. "|cff76dd96" .. EllesmereUI.L("Owned") .. "|r    "
    elseif id and state.wanted[id] then
        star = star .. EllesmereUI.L("Wanted") .. "    "
    end
    rows[#rows + 1] = { text = star .. (label or "") .. link, link = link, item = id }
end

function ns.WishlistChanged()
    wantedCounts = nil
    if EUI.RefreshGroupFinderWishlist then EUI.RefreshGroupFinderWishlist() end
end

function ns.ResetCatalog()
    catalog, byItem = nil, nil
end

function ns.Toggle(id, link)
    if state.wanted[id] then state.wanted[id] = nil else state.wanted[id] = link end
    ns.WishlistChanged()
    if EUI.RefreshBagPluginItems then EUI.RefreshBagPluginItems(id) end
end

-- Bag redraws should never initialize the encounter catalogue or create a save.
function EUI.IsJournalWanted(id)
    if issecretvalue(id) or type(id) ~= "number" then return false end
    local saved = state or EUI.CharData("dungeonJournal")
    return saved ~= nil and saved.wanted ~= nil and saved.wanted[id] ~= nil
end

local function Matches(drop, boss)
    local recorded = bosses[drop.encounterID]
    if recorded then return recorded == boss end
    return drop.name and (drop.name == boss[2] or drop.name == state.kills[boss[1]] or drop.name == boss.localized)
end

local function FindDungeon(id)
    if issecretvalue(id) or type(id) ~= "number" then return end
    Init()
    for _, place in ipairs(places) do
        if place.key == id then return place end
    end
end

-- Group Finder uses IDs only. Do not fetch item data or start QuestieDB here.
function EUI.JournalWantedCount(id)
    if issecretvalue(id) or type(id) ~= "number" then return 0 end
    if wantedCounts and wantedCounts[id] then return wantedCounts[id] end
    local entry = FindDungeon(id)
    if not entry or not next(state.wanted) then return 0 end
    local wanted, count = {}, 0
    local function Check(item)
        if item and state.wanted[item] and not wanted[item] then
            wanted[item] = true
            count = count + 1
        end
    end
    for _, boss in ipairs(entry.bosses) do
        for _, item in ipairs(boss.gear or {}) do Check(item) end
        for _, drop in ipairs(state.loot) do
            if Matches(drop, boss) then Check(ItemID(drop.link)) end
        end
        if ns.DropIDs then
            for _, item in ipairs(ns.DropIDs(boss[2]) or {}) do Check(item) end
        else
            for _, link in ipairs(ns.Drops(boss[2]) or {}) do Check(ItemID(link)) end
        end
    end
    wantedCounts = wantedCounts or {}
    wantedCounts[id] = count
    return count
end

function EUI.DungeonPreview(id)
    local entry = FindDungeon(id)
    if not entry then return end
    local names, cleared, count = {}, 0, EUI.JournalWantedCount(id)
    for i, boss in ipairs(entry.bosses) do
        local kill = state.kills[boss[1]]
        if kill then cleared = cleared + 1 end
        if i <= 3 then names[i] = boss.localized or kill or boss[2] end
    end
    local text = EllesmereUI.Lf("Recorded kills    %d / %d", cleared, #entry.bosses)
        .. "\n" .. table.concat(names, ", ") .. (#entry.bosses > 3 and "..." or "")
    if count > 0 then text = text .. "\n" .. EllesmereUI.Lf("Known wishlist drops: %d", count) end
    return text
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
    local leader = Plain(drop.currentLeader)
    if leader and not entry.result then
        entry.leader = EUI.PlainString(leader.playerName)
        entry.leadingRoll, entry.tied = Plain(leader.roll), Plain(drop.isTied)
    end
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
    ns.ResetCatalog()
    if next(state.wanted) then ns.WishlistChanged() end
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

local function ReferenceLink(id)
    return ns.ClientLink(id) or ("|Hitem:%d|h[#%d]|h"):format(id, id)
end

local function Catalog()
    if catalog then return catalog end
    catalog, byItem = {}, {}
    local function Add(id, link)
        if not id or byItem[id] then return end
        local row = { key = id, name = "#" .. id, link = link or ("|Hitem:%d|h[#%d]|h"):format(id, id) }
        byItem[id] = row
        catalog[#catalog + 1] = row
    end
    for _, drop in ipairs(state.loot) do Add(ItemID(drop.link), drop.link) end
    for _, place in ipairs(places) do
        for _, boss in ipairs(place.bosses) do
            for _, link in ipairs(ns.Drops(boss[2]) or {}) do Add(ItemID(link), link) end
            for _, item in ipairs(boss.gear or {}) do Add(item) end
        end
    end
    return catalog
end

function ns.UpdateLootName(id)
    local row = byItem and byItem[id]
    if row then row.link = ns.ClientLink(id) or row.link end
end

function ns.List(tab)
    Init()
    if tab == "Dungeons" then return places end
    if tab == "Rolls" then return state.loot end
    if tab == "Loot" then return Catalog() end
    local list = {}
    if tab == "Wishlist" then
        for id, link in pairs(state.wanted) do
            link = ns.ClientLink(id) or link
            list[#list + 1] = { key = id, link = link, name = link }
        end
        table.sort(list, function(a, b) return a.key < b.key end)
    else
        ns.WorldData.Blizzard.DungeonQuests(list)
        local known = {}
        for _, row in ipairs(list) do
            row.icon = "Interface\\GossipFrame\\AvailableQuestIcon"
            known[row.key] = true
        end
        for _, place in ipairs(places) do ns.QuestRows(place, list, known) end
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

local function BossLoot(rows, boss)
    local seen = {}
    for _, d in ipairs(state.loot) do
        local id = Matches(d, boss) and ItemID(d.link)
        if id and not seen[id] then
            Item(rows, d.link, EllesmereUI.L("Seen") .. "    ")
            seen[id] = true
        end
    end
    for _, link in ipairs(ns.Drops(boss[2]) or {}) do
        local item = ItemID(link)
        if not seen[item] then
            Item(rows, link, "DB    ")
            seen[item] = true
        end
    end
    for _, item in ipairs(boss.gear or {}) do
        if not seen[item] then
            Item(rows, ReferenceLink(item), EllesmereUI.L("Classic loot") .. "    ")
        end
    end
end

local function QuestDetails(rows, entry, line)
    local id = entry.key
    local quest, rewards = ns.QuestInfo(id)
    local active = C_QuestLog.GetLogIndexForQuestID(id)
    local status = active and C_QuestLog.IsComplete(id) and "   " .. EllesmereUI.L("[Complete]") or ""
    line((entry.header or EllesmereUI.L("Quest")) .. status, true)
    if active or (not quest and ns.QuestLoaded(id)) then
        for _, o in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
            line((o.finished and "[x]   " or "[ ]   ") .. (o.text or ""))
        end
        Rewards(rows, id, EllesmereUI.L("Reward") .. "    ", GetNumQuestLogRewards, GetQuestLogRewardInfo)
        Rewards(rows, id, EllesmereUI.L("Choose") .. "    ", GetNumQuestLogChoices, GetQuestLogChoiceInfo)
    elseif quest then
        if quest.level and quest.level > 0 then line(EllesmereUI.Lf("Minimum level: %d", quest.level)) end
        for _, objective in ipairs(quest.objectives or {}) do line(objective) end
        for _, reward in ipairs(rewards or {}) do
            Item(rows, ns.ItemLink(reward), EllesmereUI.L("Reward") .. "    ")
        end
    end
    if quest then
        for _, start in ipairs(quest) do line(start.text, false, start.pin) end
    end
end

function ns.Details(tab, entry, focus, inline)
    local rows = {}
    local function Line(text, accent, pin)
        rows[#rows + 1] = { text = text, accent = accent, pin = pin }
    end
    if tab == "Dungeons" then
        if focus and focus.boss then
            BossLoot(rows, focus.boss)
            if #rows == 0 then Line(EllesmereUI.L("No known drops for this encounter.")) end
        elseif focus and focus.quest then
            QuestDetails(rows, focus, Line)
        elseif focus and focus.quests then
            Line(EllesmereUI.L("Dungeon quests (all factions)"), true)
            ns.QuestRows(entry, rows)
        else
            for _, pin in ipairs(entry.pins or {}) do
                rows[#rows + 1] = { text = pin.text, pin = pin, accent = true, icon = 134269 }
            end
            if ns.HasQuestStarts(entry.key) then
                rows[#rows + 1] = { text = EllesmereUI.L("Quests") .. "    >", quests = true,
                    icon = "Interface\\GossipFrame\\AvailableQuestIcon" }
            end
            local cleared = 0
            for _, boss in ipairs(entry.bosses) do
                if state.kills[boss[1]] then cleared = cleared + 1 end
            end
            Line(EllesmereUI.Lf("Recorded kills    %d / %d", cleared, #entry.bosses), true)
            for _, boss in ipairs(entry.bosses) do
                local kill = state.kills[boss[1]]
                local name = boss.localized or kill or boss[2]
                rows[#rows + 1] = { text = name .. "    >", name = name, boss = boss, accent = kill ~= nil,
                    icon = kill and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" }
            end
        end
        if not inline and not ns.SourcesReady() and ns.WorldData.HasQuestie() and not (focus and focus.quest) then
            Line(EllesmereUI.L("Load QuestieDB for extra quests and drops."))
        end
    elseif tab == "Quests" then
        QuestDetails(rows, entry, Line)
    elseif tab == "Rolls" then
        Item(rows, entry.link)
        Line(entry.name, true)
        if entry.result then
            Line(EllesmereUI.L("Result") .. "    " .. Result(entry), entry.won)
        elseif entry.leader then
            Line((entry.tied and EllesmereUI.L("Tied") or EllesmereUI.L("Leading")) .. "    "
                .. entry.leader .. "    " .. (entry.leadingRoll or ""), true)
        else
            Line(EllesmereUI.L("No result recorded"))
        end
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
        local sources = ns.DropSources(entry.key)
        sources = sources or {}
        for _, place in ipairs(places) do
            for _, boss in ipairs(place.bosses) do
                local found = sources[boss[2]]
                for _, item in ipairs(boss.gear or {}) do
                    if item == entry.key then found = true; break end
                end
                if found then
                    local name = boss.localized or state.kills[boss[1]] or boss[2]
                    rows[#rows + 1] = { text = place.name .. "   /   " .. name .. "    >",
                        icon = place.icon, destination = place.key, boss = boss, name = name }
                end
            end
        end
    end
    return rows
end
