if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local npc, masks, serviceMask, areas, faction, byArea, flags
local ids, processed, total, cachedMap, rows

local function Begin()
    if not GetLibQuestieDB then return end
    local side = UnitFactionGroup("player")
    if issecretvalue(side) or (side ~= "Alliance" and side ~= "Horde") then return end
    local db = GetLibQuestieDB(6, addon)
    if not db then return end
    faction = side == "Alliance" and "A" or "H"
    npc, areas, byArea = db.Npc, ns.Areas(), {}
    for _, area in pairs(areas) do byArea[area] = {} end

    -- QuestieDB publishes different masks for each ruleset.
    flags = {}
    for key, value in pairs(db.Enum.npcFlags) do flags[key:gsub("_", "")] = value end
    masks = {
        { flags.FLIGHTMASTER, EllesmereUI.L("Flight Master") },
        { flags.INNKEEPER, EllesmereUI.L("Innkeeper") },
        { flags.BANKER, EllesmereUI.L("Banker") },
        { flags.AUCTIONEER, EllesmereUI.L("Auctioneer") },
        { flags.STABLEMASTER, EllesmereUI.L("Stable Master") },
        { flags.BATTLEMASTER, EllesmereUI.L("Battlemaster") },
        { flags.TRAINER, EllesmereUI.L("Trainer") },
        { flags.REPAIR, EllesmereUI.L("Repair") },
        { flags.VENDOR, EllesmereUI.L("Vendor") },
    }
    serviceMask = 0
    for _, pair in ipairs(masks) do
        if pair[1] then serviceMask = bit.bor(serviceMask, pair[1]) end
    end
    ids = npc.GetAllIds()
    processed, total = 0, #ids
end

function ns.ServiceFlag(key)
    return flags and flags[key]
end

-- Keep only IDs until the player opens a zone. Spawn lists are caller-owned copies.
function ns.ServiceBatch()
    if not npc then Begin() end
    if not npc then return true, 0, 0 end
    if not ids then return true, total, total end
    local last = math.min(processed + 64, total)
    for i = processed + 1, last do
        local id = ids[i]
        if bit.band(npc.npcFlags(id) or 0, serviceMask) ~= 0 then
            local friendly = npc.friendlyToFaction(id)
            if friendly == faction or friendly == "AH" then
                local spawns = npc.spawns(id)
                if spawns then
                    for area in pairs(spawns) do
                        local list = byArea[area]
                        if list then list[#list + 1] = id end
                    end
                end
            end
        end
    end
    processed = last
    if last == total then ids = nil end
    return not ids, processed, total
end

local function Label(id)
    local flags = npc.npcFlags(id) or 0
    local name, role = npc.name(id), npc.subName(id)
    if not name then return end
    local category
    for _, pair in ipairs(masks) do
        if pair[1] and bit.band(flags, pair[1]) ~= 0 then
            category = category and category .. " / " .. pair[2] or pair[2]
        end
    end
    if not category then return end
    if role and role ~= "" and role ~= category then name = name .. " (" .. role .. ")" end
    return category .. " - " .. name, flags
end

function ns.Services(map)
    if ids or not npc then return {} end
    if rows and cachedMap == map then return rows end
    cachedMap, rows = map, {}
    local area = areas[map]
    if not area then return rows end
    local seen = {}
    for _, id in ipairs(byArea[area]) do
        local spawns = npc.spawns(id)
        local points = spawns and spawns[area]
        if points then
            local label, flags = Label(id)
            for _, point in ipairs(points) do
                local x, y = point[1], point[2]
                if label and x >= 0 and x <= 100 and y >= 0 and y <= 100 and (x > 0 or y > 0) then
                    local key = math.floor(x * 100 + .5) * 10001 + math.floor(y * 100 + .5)
                    if seen[key] ~= id then
                        seen[key] = id
                        rows[#rows + 1] = { map = map, x = x / 100, y = y / 100, name = label,
                            kind = "service", flags = flags }
                    end
                end
            end
        end
    end
    return rows
end
