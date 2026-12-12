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

-- Retail uses the realm, Forever the ruleset. Never fall back to another
-- faction's data while the game is still resolving our character.
local function MarketKey()
    local key = E.RealmGroupName()
    if issecretvalue(key) or not key or key == "" then return end
    if E.IS_FOREVER then
        local side = UnitFactionGroup("player")
        if issecretvalue(side) or (side ~= "Horde" and side ~= "Alliance") then return end
        key = key .. ":" .. side
    end
    return key
end

function M.Shopping()
    local key = MarketKey()
    if not key then return end
    local db = Storage()
    db.markets = db.markets or {}
    db.markets[key] = db.markets[key] or {}
    return db.markets[key]
end

local function Fresh(stamp)
    if not stamp then return false end
    local age = time() - stamp
    return age >= 0 and age < (M.Settings().cacheHours or 12) * 3600
end

function M.SetCache(enabled)
    M.Settings().saveScan = enabled
    local db, key = Storage(), MarketKey()
    if not enabled and db.scans and key then db.scans[key] = nil end
    if enabled and key and M.scanKey == key and M.scan and Fresh(M.scanTime) then
        db.scans = db.scans or {}
        db.scans[key] = { time = M.scanTime, offers = M.scan }
    end
end

function M.CachedScan()
    local key = MarketKey()
    if not key then return end
    if M.scan and M.scanKey == key and Fresh(M.scanTime) then return M.scan, M.scanTime end
    if not M.Settings().saveScan then return end
    local db = Storage()
    local scan = db.scans and db.scans[key]
    if scan then
        if Fresh(scan.time) then return scan.offers, scan.time end
        db.scans[key] = nil
    end
end

function M.Quote(id)
    local key = MarketKey()
    if not key then return end
    local recent = M.resultsKey == key and M.results and M.results[id]
    if recent and Fresh(recent.time) then return recent end
    local scan = M.CachedScan()
    return scan and scan[id]
end

local function Remember(entry, offer)
    if offer.name then entry.name = offer.name end
    if not offer.price or not offer.time or (entry.time and entry.time > offer.time) then return end
    if entry.time ~= offer.time or entry.price ~= offer.price then
        if entry.price and entry.price ~= offer.price then
            entry.previous = entry.price
            local history = entry.history or {}
            entry.history = history
            table.insert(history, 1, { price = entry.price, time = entry.time })
            history[9] = nil
        end
        entry.price, entry.time = offer.price, offer.time
    end
end

function M.SetQuantity(offer, count)
    local list = M.Shopping()
    if not list or not count or count < 1 or count > 9999 or count ~= math.floor(count) then return false end
    local entry = list[offer.id] or { id = offer.id }
    entry.wanted = count
    list[offer.id] = entry
    Remember(entry, offer)
    return true
end

function M.ToggleItem(offer)
    local list = M.Shopping()
    if not list then return false end
    if list[offer.id] then
        list[offer.id] = nil
    else
        return M.SetQuantity(offer, 1)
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

local prices, scanTime, sharedAt, sharedKey, hooked
local function SharedQuote(id)
    if prices and Fresh(sharedAt) and sharedKey and sharedKey == MarketKey() then
        return prices[id], scanTime, M.Settings().bagPrices
    end
    if M.Settings().saveScan and M.Settings().sharePrices then
        local scan, stamp = M.CachedScan()
        if scan and scan[id] then return scan[id].price, date("%d %b %H:%M", stamp), M.Settings().bagPrices end
    end
end
local function BagPrice(tooltip, data)
    if not M.Settings().bagPrices or tooltip ~= GameTooltip then return end
    if issecretvalue(data) or not data or issecretvalue(data.id) or not data.id or tooltip:IsForbidden() then return end
    local price, when = SharedQuote(data.id)
    if not price then return end
    local info = tooltip:GetPrimaryTooltipInfo()
    if not info or issecretvalue(info.getterName) then return end
    if info.getterName ~= "GetBagItem" and info.getterName ~= "GetInventoryItem" then return end
    tooltip:AddLine(EllesmereUI.Lf("Market per item (%s): %s", when, C_CurrencyInfo.GetCoinTextureString(price)), E.GetAccentColor())
end

local function EnableTooltip()
    if hooked or not M.Settings().bagPrices or not M.Settings().sharePrices then return end
    if not prices and not M.Settings().saveScan then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, BagPrice)
    hooked = true
end

local function Publish(snapshot, now)
    prices, scanTime = snapshot, snapshot and date("%d %b %H:%M", now)
    sharedAt, sharedKey = now, snapshot and MarketKey()
    EnableTooltip()
    if E._JunkItems and E._JunkItems.MarketUpdated then E._JunkItems.MarketUpdated() end
end

if E.IS_FOREVER then
    M.EnablePriceTooltip = EnableTooltip
    function M.BagPrices(enabled)
        M.Settings().bagPrices = enabled
        EnableTooltip()
    end
    function E.MarketUnitPrice(link)
        if not M.Settings().sharePrices then return end
        local id = C_Item.GetItemInfoInstant(link)
        if prices and Fresh(sharedAt) and sharedKey and sharedKey == MarketKey() then
            return prices[id]
        end
        if M.Settings().saveScan then
            local scan = M.CachedScan()
            if scan and scan[id] then return scan[id].price end
        end
    end
    function E.MarketBagQuote(id)
        return SharedQuote(id)
    end
    function E.MarketSharesPrices()
        return M.Settings().sharePrices == true
    end
    function M.RefreshSharing()
        if not E.MarketSharesPrices() then Publish(nil) else EnableTooltip() end
        if M.SyncReward then M.SyncReward() end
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
    -- The Forever sell queue can be busy while normal browse is available.
    -- Match the native browse tab. Only one manual request can be pending.
    local busy = not (E.IS_FOREVER and tab == "Search") and not AH.IsThrottledMessageSystemReady()
    if M.running or M.checking or M.browsing or busy then
        M.Status(EllesmereUI.L("Auction house busy. Try again."))
        return false
    end
    M.focus = tab
    local token
    token = C_Timer.NewTimer(tab == "Upgrades" and 60 or 20, function()
        if timeout ~= token then return end
        timeout = nil
        local query = M.browsing and M.browsing.query
        M.running, M.checking, M.browsing = nil, nil, nil
        if query and M.focus == tab and M.CachedScan() then return M.SearchCache(query, true) end
        if M.focus == tab then M.Status(EllesmereUI.L("No auction response. Try again.")) end
    end)
    timeout = token
    return true
end

function M.Cheaper(a, b)
    if a.price == b.price then return a.id < b.id end
    if not a.price then return false end
    if not b.price then return true end
    return a.price < b.price
end

local function DisplayResults(offers, sorted, partial)
    UpdateList(offers)
    M.results, M.sorted, M.partial, M.resultsKey = offers, sorted, partial, MarketKey()
    M.localResults = nil
    if M.focus == "Shopping" then
        M.ShowTab("Shopping", nil, nil, true)
    elseif M.focus == "Search" or M.focus == "Upgrades" and M.scan == offers then
        M.ShowTab(M.focus)
    end
end

function M.Search(text)
    if text == "" then return M.Status(EllesmereUI.L("Enter an item name or use Full scan.")) end
    if not AtAuction() then return M.SearchCache(text) end
    if not Begin("Search") then return end
    M.browsing = { query = text }
    M.Status(EllesmereUI.L("Searching..."))
    local q = Enum.AuctionHouseFilter
    AH.SendBrowseQuery({
        searchString = text, minLevel = 0, maxLevel = 0,
        filters = { q.PoorQuality, q.CommonQuality, q.UncommonQuality, q.RareQuality,
            q.EpicQuality, q.LegendaryQuality, q.ArtifactQuality },
        sorts = {
            { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false },
            { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false },
        },
    })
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

function M.Browse(snapshot)
    if not M.browsing and not snapshot then return end
    StopWaiting()
    M.browsing = nil
    if not AtAuction() then return end
    local offers, now = {}, time()
    for _, result in ipairs(snapshot or AH.GetBrowseResults()) do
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

local function Score(link, metric, slot)
    if not link then return 0 end
    if metric == "level" then return C_Item.GetDetailedItemLevelInfo(link) end
    local stats = C_Item.GetItemStats(link)
    if stats and E.ItemScores and metric:sub(1, 4) == "tree" then
        local scores = E.ItemScores()
        local w = scores and scores.weights[tonumber(metric:sub(5))]
        if w then return scores.Score(stats, w, slot) end
        return
    end
    if stats then return stats[metric] or 0 end
end

local function Baseline(metric)
    local gear = {}
    for slot = 1, 18 do
        local link = GetInventoryItemLink("player", slot)
        gear[slot] = Score(link, metric, slot)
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
    local score = Score(link, metric, slot)
    if not score or score <= gear[slot] then return end
    local gain = math.floor((score - gear[slot]) * 100 + .5) / 100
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
    local count, now, key = AH.GetNumReplicateItems(), time(), MarketKey()
    local settings = M.Settings()
    local db = { ranking = settings.ranking, minimum = settings.minimum }
    local metric = settings.metric or "level"
    local gear, offers, winners = Baseline(metric), {}, {}
    local budget = (tonumber(settings.budget) or 0) * 10000
    local snapshot = E.IS_FOREVER and settings.sharePrices and {} or nil
    local index, rows = 0, {}
    local function Finish(sorted)
        M.running = nil
        if key ~= MarketKey() then return end
        for _, winner in pairs(winners) do winner.name = offers[winner.id].name end
        if snapshot and E.MarketSharesPrices() then Publish(snapshot, now) end
        M.scan, M.upgrades, M.metric = offers, winners, metric
        M.scanKey, M.scanTime = key, now
        if M.Settings().saveScan then M.SetCache(true) end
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

-- Local queries never contact an auctioneer. A numeric ID also works before
-- the first scan, including when Blizzard has not yet supplied the name.
function M.SearchCache(text, timedOut)
    local id = tonumber(text:match("^#?(%d+)$"))
    if id and id > 0 and id <= 2147483647 then return E.OpenMarketItem(id) end
    if M.running or M.checking or M.browsing then return M.Status(EllesmereUI.L("Auction house busy. Try again.")) end
    local source, stamp = M.CachedScan()
    if not source then
        M.ShowTab("Search", nil, true)
        return M.Status(EllesmereUI.L("No recent scan. Enter an item ID or scan at an auctioneer."))
    end
    local token, rows, needle, key = {}, {}, strlower(text)
    M.running, M.focus = token, "Search"
    M.Status(EllesmereUI.L("Searching..."))
    local function Done(sorted)
        M.running = nil
        if M.focus ~= "Search" then return end
        M.sorted, M.localResults, M.partial = sorted, stamp, nil
        M.ShowTab("Search")
        if timedOut then
            M.Status(EllesmereUI.Lf("Auction timed out. %d cached results from %s.", #sorted, date("%d %b %H:%M", stamp)))
        end
    end
    local function Batch()
        if M.running ~= token then return end
        for i = 1, 300 do
            local offer
            key, offer = next(source, key)
            if not key then return SortScan(token, rows, Done) end
            if offer.name and strlower(offer.name):find(needle, 1, true) then rows[#rows + 1] = offer end
        end
        C_Timer.After(0, Batch)
    end
    Batch()
end

-- One row per physical stack. The exact link determines its vendor value,
-- while a scan's lowest unit buyout combines variants with the same item ID.
function M.BagItems()
    local rows = {}
    if InCombatLockdown() then return rows end
    local scan = M.CachedScan()
    local key = MarketKey()
    local results = key and M.resultsKey == key and M.results
    local last = E.IS_FOREVER and NUM_BAG_SLOTS or (Enum.BagIndex.ReagentBag or NUM_BAG_SLOTS)
    for bag = 0, last do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = C_Container.GetContainerItemInfo(bag, slot)
            if item and not issecretvalue(item.itemID) and item.itemID and not issecretvalue(item.hyperlink)
                and item.hyperlink and not issecretvalue(item.stackCount) and not issecretvalue(item.isBound)
                and not issecretvalue(item.hasNoValue) then
                local id, link = item.itemID, item.hyperlink
                local vendor = select(11, C_Item.GetItemInfo(link))
                local quote = results and results[id]
                if not quote or not Fresh(quote.time) then quote = scan and scan[id] end
                local q = C_Container.GetContainerItemQuestInfo(bag, slot)
                local keep = q and (q.isQuestItem or q.questID)
                if item.isBound or keep then quote = nil end
                if item.hasNoValue or issecretvalue(vendor) or vendor == 0 then vendor = nil end
                rows[#rows + 1] = {
                    id = id, link = link, stack = item.stackCount or 1, vendor = vendor, keep = keep,
                    bound = item.isBound, price = quote and quote.price, time = quote and quote.time,
                }
            end
        end
    end
    return rows
end
