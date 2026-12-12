if EUI_CLIENT_BLOCKED then return end

local _, M = ...
local E, AH = EllesmereUI, C_AuctionHouse

function M.Settings()
    EllesmereUIMarketDB = EllesmereUIMarketDB or {}
    return EllesmereUIMarketDB
end

function M.Shopping()
    local db = M.Settings()
    local key = E.RealmGroupName() or GetRealmName()
    if E.IS_FOREVER then key = key .. ":" .. UnitFactionGroup("player") end
    db.markets = db.markets or {}
    db.markets[key] = db.markets[key] or {}
    return db.markets[key]
end

local function Remember(entry, offer)
    if entry.time ~= offer.time or entry.price ~= offer.price then
        if entry.price ~= offer.price then entry.previous = entry.price end
        entry.price, entry.time = offer.price, offer.time
    end
end

function M.ToggleItem(offer)
    local list = M.Shopping()
    if list[offer.id] then
        list[offer.id] = nil
    else
        local entry = { id = offer.id, name = offer.name }
        list[offer.id] = entry
        Remember(entry, offer)
    end
end

local function UpdateList(offers)
    local list = M.Shopping()
    for id, entry in pairs(list) do
        if offers[id] then Remember(entry, offers[id]) end
    end
end

local prices
local function Publish(snapshot)
    prices = snapshot
    if E._JunkItems and E._JunkItems.MarketUpdated then E._JunkItems.MarketUpdated() end
end

if E.IS_FOREVER then
    function E.MarketUnitPrice(link)
        if prices then return prices[C_Item.GetItemInfoInstant(link)] end
    end
    function M.SharePrices(enabled)
        M.Settings().sharePrices = enabled
        Publish(nil)
    end
end

local function AtAuction()
    return C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Auctioneer)
end

local function Begin(tab)
    if not AtAuction() then
        M.Status(EllesmereUI.L("Open the auction house first."))
        return false
    end
    if M.running or M.checking or M.browsing or not AH.IsThrottledMessageSystemReady() then
        M.Status(EllesmereUI.L("Auction house busy. Try again."))
        return false
    end
    M.focus = tab
    return true
end

function M.Search(text)
    if text == "" then return M.Status(EllesmereUI.L("Enter an item name or use Full scan.")) end
    if not Begin("Search") then return end
    M.browsing = {}
    M.Status(EllesmereUI.L("Searching..."))
    AH.SendBrowseQuery({ searchString = text, sorts = {} })
end

-- Blizzard shares one browse stream. Read a single snapshot per requested search.
function M.QueueBrowse()
    local request = M.browsing
    if not request or request.queued then return end
    request.queued = true
    C_Timer.After(0, function()
        if M.browsing == request then M.Browse() end
    end)
end

function M.Browse()
    if not M.browsing then return end
    M.browsing = nil
    if not AtAuction() then return end
    local offers, now = {}, time()
    for _, result in ipairs(AH.GetBrowseResults()) do
        local key, price = result.itemKey, result.minPrice
        local id = key.itemID
        if id > 0 and (key.battlePetSpeciesID or 0) == 0 and price > 0 and (not offers[id] or price < offers[id].price) then
            local info = AH.GetItemKeyInfo(key)
            offers[id] = { id = id, name = info and info.itemName or C_Item.GetItemNameByID(id) or tostring(id),
                price = price, time = now }
        end
    end
    UpdateList(offers)
    M.results, M.partial = offers, not AH.HasFullBrowseResults()
    if M.focus == "Search" then M.ShowTab("Search") end
end

function M.CheckListings()
    if not Begin("Listings") then return end
    M.checking = true
    M.Status(EllesmereUI.L("Requesting your auctions..."))
    AH.QueryOwnedAuctions({})
end

function M.ReadListings()
    if not M.checking then return end
    M.checking = nil
    if M.focus ~= "Listings" then return end
    local listings, now = {}, time()
    for _, auction in ipairs(AH.GetOwnedAuctions()) do
        local id, price = auction.itemKey.itemID, auction.buyoutAmount
        if auction.status ~= Enum.AuctionStatus.Sold and id > 0 and id ~= 82800
            and price and price > 0 and auction.quantity > 0 then
            local quote = (M.results and M.results[id]) or (M.scan and M.scan[id])
            local unit = math.ceil(price / auction.quantity)
            listings[#listings + 1] = {
                id = id, name = C_Item.GetItemNameByID(id) or tostring(id), link = auction.itemLink,
                price = unit, time = now, quantity = auction.quantity, quote = quote,
                fromScan = quote and M.scan and quote == M.scan[id],
            }
        end
    end
    M.ShowTab("Listings", listings)
end

local slots = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
    INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10,
    INVTYPE_FINGER = 11, INVTYPE_TRINKET = 13, INVTYPE_CLOAK = 15, INVTYPE_WEAPON = 16,
    INVTYPE_WEAPONMAINHAND = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONOFFHAND = 17,
    INVTYPE_SHIELD = 17, INVTYPE_HOLDABLE = 17, INVTYPE_RANGED = E.IS_FOREVER and 18 or 16,
    INVTYPE_RANGEDRIGHT = E.IS_FOREVER and 18 or 16, INVTYPE_THROWN = 18, INVTYPE_RELIC = 18,
}

local function Score(link, metric)
    if not link then return 0 end
    if metric == "level" then return C_Item.GetDetailedItemLevelInfo(link) end
    local stats = C_Item.GetItemStats(link)
    if stats then return stats[metric] or 0 end
end

local function Baseline(metric)
    local gear = {}
    for slot = 1, 18 do
        local link = GetInventoryItemLink("player", slot)
        gear[slot] = Score(link, metric)
        if slot == 16 and link then gear.twoHand = select(4, C_Item.GetItemInfoInstant(link)) == "INVTYPE_2HWEAPON" end
        if slot == 17 then gear.offHand = link end
    end
    return gear
end

local function Compare(winners, gear, db, metric, id, name, link, price, now)
    local _, _, _, loc = C_Item.GetItemInfoInstant(link)
    local slot = slots[loc]
    if not slot or not gear[slot] then return end
    if slot == 11 or slot == 13 then
        if not gear[slot + 1] then return end
        if gear[slot + 1] < gear[slot] then slot = slot + 1 end
    end
    -- Skip swaps that would also change the other hand.
    if slot == 17 and gear.twoHand then return end
    if slot == 16 and (loc == "INVTYPE_2HWEAPON") ~= (gear.twoHand or false)
        and (gear.twoHand or gear.offHand) then return end
    local score = Score(link, metric)
    if not score or score <= gear[slot] then return end
    local gain = score - gear[slot]
    if gain < (db.minimum or 1) then return end
    local rank = db.ranking == "gain" and -gain or db.ranking == "value" and price / gain or price
    local prev = winners[slot]
    if prev and prev.rank < rank then return end
    if prev and prev.rank == rank and (prev.gain > gain or (prev.gain == gain and prev.price <= price)) then return end
    winners[slot] = { id = id, name = name, link = link, price = price, time = now,
        gain = gain, rank = rank, slot = slot }
end

function M.Scan()
    if not Begin("Upgrades") then return end
    M.running = "waiting"
    M.Status(EllesmereUI.L("Waiting for auction data. Blizzard limits repeat scans."))
    AH.ReplicateItems()
end

function M.Cancel()
    M.running, M.checking, M.browsing, M.focus = nil, nil, nil, nil
end

function M.ReadScan()
    if M.running ~= "waiting" then return end
    local count, now = AH.GetNumReplicateItems(), time()
    local settings = M.Settings()
    local db = { ranking = settings.ranking, minimum = settings.minimum }
    local metric = settings.metric or "level"
    local gear, offers, winners = Baseline(metric), {}, {}
    local budget = (tonumber(settings.budget) or 0) * 10000
    local snapshot = E.IS_FOREVER and settings.sharePrices and {} or nil
    local index = 0

    -- Yield between bounded batches. Hiding the panel cancels outstanding work.
    local function Batch()
        if M.running ~= offers then return end
        local stop = math.min(index + 150, count)
        while index < stop do
            local name, _, stack, _, usable, _, _, _, _, buyout, _, _, _, _, _, _, id = AH.GetReplicateItemInfo(index)
            if name and id and id > 0 and stack and stack > 0 and buyout and buyout > 0 and id ~= 82800 then
                local price = math.ceil(buyout / stack)
                if not offers[id] or price < offers[id].price then
                    offers[id] = { id = id, name = name, price = price, time = now }
                    if snapshot then snapshot[id] = price end
                end
                if usable and (budget <= 0 or price <= budget) and slots[select(4, C_Item.GetItemInfoInstant(id))] then
                    local link = AH.GetReplicateItemLink(index)
                    if link then Compare(winners, gear, db, metric, id, name, link, price, now) end
                end
            end
            index = index + 1
        end
        if index < count then
            if M.focus == "Upgrades" then M.Status(EllesmereUI.Lf("Reading auctions  %d / %d", index, count)) end
            C_Timer.After(0, Batch)
        else
            M.running = nil
            if snapshot and settings.sharePrices then Publish(snapshot) end
            UpdateList(offers)
            M.scan, M.results, M.upgrades, M.metric, M.partial = offers, offers, winners, metric, nil
            if M.focus == "Upgrades" or M.focus == "Search" then M.ShowTab(M.focus) end
        end
    end
    M.running = offers
    Batch()
end
