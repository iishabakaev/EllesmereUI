if EUI_CLIENT_BLOCKED then return end

local _, M = ...
local E, AH = EllesmereUI, C_AuctionHouse

local function Storage()
    EllesmereUIMarketDB = EllesmereUIMarketDB or {}
    return EllesmereUIMarketDB
end

function M.Settings()
    return M.view and M.view:Prefs() or Storage()
end

function M.Shopping()
    local db = Storage()
    local key = E.RealmGroupName() or GetRealmName()
    if E.IS_FOREVER then
        local side = UnitFactionGroup("player")
        if issecretvalue(side) or (side ~= "Horde" and side ~= "Alliance") then return end
        key = key .. ":" .. side
    end
    db.markets = db.markets or {}
    db.markets[key] = db.markets[key] or {}
    return db.markets[key]
end

local function Remember(entry, offer)
    if offer.name then entry.name = offer.name end
    if entry.time ~= offer.time or entry.price ~= offer.price then
        if entry.price ~= offer.price then entry.previous = entry.price end
        entry.price, entry.time = offer.price, offer.time
    end
end

function M.ToggleItem(offer)
    local list = M.Shopping()
    if not list then return false end
    if list[offer.id] then
        list[offer.id] = nil
    else
        local entry = { id = offer.id, name = offer.name }
        list[offer.id] = entry
        Remember(entry, offer)
    end
    return true
end

local function UpdateList(offers)
    local list = M.Shopping()
    if not list then return end
    for id, entry in pairs(list) do
        if offers[id] then Remember(entry, offers[id]) end
    end
end

local prices, scanTime, hooked
local function BagPrice(tooltip, data)
    if not prices or not M.Settings().bagPrices or tooltip ~= GameTooltip then return end
    if issecretvalue(data) or not data or issecretvalue(data.id) or not data.id or tooltip:IsForbidden() then return end
    local price = prices[data.id]
    if not price then return end
    local info = tooltip:GetPrimaryTooltipInfo()
    if not info or issecretvalue(info.getterName) then return end
    if info.getterName ~= "GetBagItem" and info.getterName ~= "GetInventoryItem" then return end
    tooltip:AddLine(EllesmereUI.Lf("Market per item (%s): %s", scanTime, C_CurrencyInfo.GetCoinTextureString(price)), E.GetAccentColor())
end

local function EnableTooltip()
    if hooked or not prices or not M.Settings().bagPrices then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, BagPrice)
    hooked = true
end

local function Publish(snapshot, now)
    prices, scanTime = snapshot, snapshot and date("%d %b %H:%M", now)
    EnableTooltip()
    if E._JunkItems and E._JunkItems.MarketUpdated then E._JunkItems.MarketUpdated() end
end

if E.IS_FOREVER then
    function M.BagPrices(enabled)
        M.Settings().bagPrices = enabled
        EnableTooltip()
    end
    function E.MarketUnitPrice(link)
        if prices then return prices[C_Item.GetItemInfoInstant(link)] end
    end
    function E.MarketSharesPrices()
        return M.Settings().sharePrices == true
    end
    function M.RefreshSharing()
        if not E.MarketSharesPrices() then Publish(nil) else EnableTooltip() end
        if E.RefreshBagPluginItems then E.RefreshBagPluginItems() end
    end
    function M.SharePrices(enabled)
        M.Settings().sharePrices = enabled
        Publish(nil)
    end
end

local function AtAuction()
    return C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Auctioneer)
end

local timeout
local function StopWaiting()
    if timeout then timeout:Cancel(); timeout = nil end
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
    local token
    token = C_Timer.NewTimer(tab == "Upgrades" and 60 or 20, function()
        if timeout ~= token then return end
        timeout = nil
        M.running, M.checking, M.browsing = nil, nil, nil
        if M.focus == tab then M.Status(EllesmereUI.L("No auction response. Try again.")) end
    end)
    timeout = token
    return true
end

function M.Cheaper(a, b)
    if a.price == b.price then return a.id < b.id end
    return a.price < b.price
end

local function DisplayResults(offers, sorted, partial)
    UpdateList(offers)
    M.results, M.sorted, M.partial = offers, sorted, partial
    if M.focus == "Shopping" then
        M.ShowTab("Shopping", nil, nil, true)
    elseif M.focus == "Search" or M.focus == "Upgrades" and M.scan == offers then
        M.ShowTab(M.focus)
    end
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
    StopWaiting()
    M.browsing = nil
    if not AtAuction() then return end
    local offers, now = {}, time()
    for _, result in ipairs(AH.GetBrowseResults()) do
        local key, price = result.itemKey, result.minPrice
        local id = key.itemID
        if id > 0 and (key.battlePetSpeciesID or 0) == 0 and price > 0 and (not offers[id] or price < offers[id].price) then
            local info = AH.GetItemKeyInfo(key)
            offers[id] = { id = id, name = info and info.itemName or C_Item.GetItemNameByID(id),
                price = price, time = now }
        end
    end
    local sorted = {}
    for _, offer in pairs(offers) do sorted[#sorted + 1] = offer end
    table.sort(sorted, M.Cheaper)
    DisplayResults(offers, sorted, not AH.HasFullBrowseResults())
end

function M.CheckListings()
    if not Begin("Listings") then return end
    M.checking = true
    M.Status(EllesmereUI.L("Requesting your auctions..."))
    AH.QueryOwnedAuctions({})
end

function M.ReadListings()
    if not M.checking then return end
    StopWaiting()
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
                id = id, name = C_Item.GetItemNameByID(id), link = auction.itemLink,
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

local function Upgrade(gear, db, metric, link)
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
    return slot, gain
end

if E.IS_FOREVER then
    -- One equipment snapshot per paint, even if several bag views are open.
    -- No auction scan or price sharing is needed for this comparison.
    local stamp, gear, metric
    function E.MarketBagGain(link)
        if issecretvalue(link) or not link or InCombatLockdown() then return end
        local db, now = M.Settings(), GetTime()
        local selected = db.metric or "level"
        if stamp ~= now or metric ~= selected then
            gear, stamp, metric = Baseline(selected), now, selected
        end
        local slot, gain = Upgrade(gear, db, metric, link)
        if slot then return gain, metric, slot end
    end
end

local function Compare(winners, gear, db, metric, id, name, link, price, now)
    local slot, gain = Upgrade(gear, db, metric, link)
    if not slot then return end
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
    StopWaiting()
    M.running, M.checking, M.browsing, M.focus = nil, nil, nil, nil
end

-- Merge bounded runs between frames. The original snapshot stays usable until
-- all runs have been merged, including when a scan is cancelled mid-sort.
local function SortScan(offers, rows, done)
    local size, width, left = #rows, 256, 1
    if size <= width then
        table.sort(rows, M.Cheaper)
        return done(rows)
    end
    local scratch, i, j, mid, last, out = {}, nil, nil, nil, nil, 1
    local function Merge()
        if M.running ~= offers then return end
        local budget = 4096
        while width < size do
            if not i then
                mid, last = math.min(left + width - 1, size), math.min(left + width * 2 - 1, size)
                i, j = left, mid + 1
            end
            while out <= last do
                if budget == 0 then return C_Timer.After(0, Merge) end
                if j > last or (i <= mid and M.Cheaper(rows[i], rows[j])) then
                    scratch[out], i = rows[i], i + 1
                else
                    scratch[out], j = rows[j], j + 1
                end
                out, budget = out + 1, budget - 1
            end
            left, i = out, nil
            if left > size then
                rows, scratch = scratch, rows
                left, out, width = 1, 1, width * 2
            end
        end
        done(rows)
    end
    local function Runs()
        if M.running ~= offers then return end
        local run = {}
        for k = left, math.min(size, left + width - 1) do run[#run + 1] = rows[k] end
        table.sort(run, M.Cheaper)
        for k = 1, #run do rows[left + k - 1] = run[k] end
        left = left + width
        if left <= size then return C_Timer.After(0, Runs) end
        left = 1
        C_Timer.After(0, Merge)
    end
    Runs()
end

function M.ReadScan()
    if M.running ~= "waiting" then return end
    StopWaiting()
    local count, now = AH.GetNumReplicateItems(), time()
    local settings = M.Settings()
    local db = { ranking = settings.ranking, minimum = settings.minimum }
    local metric = settings.metric or "level"
    local gear, offers, winners = Baseline(metric), {}, {}
    local budget = (tonumber(settings.budget) or 0) * 10000
    local snapshot = E.IS_FOREVER and settings.sharePrices and {} or nil
    local index, rows = 0, {}
    local function Finish(sorted)
        M.running = nil
        for _, winner in pairs(winners) do winner.name = offers[winner.id].name end
        if snapshot and E.MarketSharesPrices() then Publish(snapshot, now) end
        M.scan, M.upgrades, M.metric = offers, winners, metric
        DisplayResults(offers, sorted)
    end

    -- Yield between bounded batches. Hiding the panel cancels outstanding work.
    local function Batch()
        if M.running ~= offers then return end
        local stop = math.min(index + 150, count)
        while index < stop do
            local name, _, stack, _, usable, _, _, _, _, buyout, _, _, _, _, _, _, id = AH.GetReplicateItemInfo(index)
            if id and id > 0 and stack and stack > 0 and buyout and buyout > 0 and id ~= 82800 then
                local price = math.ceil(buyout / stack)
                local offer = offers[id]
                if not offer then
                    offer = { id = id, time = now }
                    offers[id], rows[#rows + 1] = offer, offer
                end
                if not offer.name and name and name ~= "" then offer.name = name end
                if not offer.price or price < offer.price then
                    offer.price = price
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
            SortScan(offers, rows, Finish)
        end
    end
    M.running = offers
    Batch()
end
