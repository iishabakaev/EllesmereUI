if EUI_CLIENT_BLOCKED then return end

local addon, M = ...
local E = EllesmereUI
local view
if not (E and E.RegisterPlugin and E.RealmGroupName) then return end
local panel, status, pageNumber, search
local host, embedded, back, returnButton, nearby, hint, hostLabel
local controls = {}
local rows, tabs, other = {}, {}, {}
local items = other
local current, page, perPage = "Search", 1, 10
local metrics = {
    level = "Item level", ITEM_MOD_STRENGTH_SHORT = "Strength", ITEM_MOD_AGILITY_SHORT = "Agility",
    ITEM_MOD_INTELLECT_SHORT = "Intellect", ITEM_MOD_SPIRIT_SHORT = "Spirit", ITEM_MOD_STAMINA_SHORT = "Stamina",
}
if E.IS_FOREVER and E.ItemScoreTrees then
    local trees = E.ItemScoreTrees()
    if trees then
        for i, name in ipairs(trees) do metrics["tree" .. i] = name end
    end
end
local slotNames = { "Head", "Neck", "Shoulder", "", "Chest", "Waist", "Legs", "Feet", "Wrist",
    "Hands", "Ring", "Ring", "Trinket", "Trinket", "Back", "Main hand", "Off hand", "Ranged" }

function M.Status(message)
    status:SetText(message)
end

local function Money(price)
    if not price then return "-" end
    return ("%dg %02ds %02dc"):format(math.floor(price / 10000), math.floor(price / 100) % 100, price % 100)
end

local function ItemName(offer)
    local name = offer.name
    if not name or name == "" or name == tostring(offer.id) then
        name = C_Item.GetItemNameByID(offer.id)
        if not name or name == "" then return end
        offer.name = name
    end
    return name
end

local Hover
local function Draw()
    local pages = math.max(1, math.ceil(#items / perPage))
    page = math.max(1, math.min(page, pages))
    if E.UpdatePluginPager then
        E.UpdatePluginPager(panel.prevPage, panel.nextPage, (page - 1) * perPage, perPage, #items)
    end
    pageNumber:SetText(page .. " / " .. pages)
    local list = M.Shopping()
    local marker = E.HexColor(E.GetAccentColor()) .. "+ |r"
    for i, row in ipairs(rows) do
        local offer = items[(page - 1) * perPage + i]
        row.offer = offer
        row:SetShown(offer ~= nil)
        if offer then
            row.icon:SetTexture(C_Item.GetItemIconByID(offer.id) or 134400)
            local count = offer.stack or offer.wanted or offer.quantity
            row.name:SetText((list and list[offer.id] and marker or "") .. (count and count .. "x " or "")
                .. (ItemName(offer) or ("#" .. offer.id)))
            local price = offer.price
            local note = ""
            if offer.stack then
                if offer.keep then note = EllesmereUI.L("Quest")
                elseif price and price > (offer.vendor or 0) then note = EllesmereUI.L("Auction")
                elseif offer.vendor and (price or offer.bound) then note = EllesmereUI.L("Vendor")
                else note = EllesmereUI.L("No quote") end
                price = math.max(price or 0, offer.vendor or 0) * offer.stack
                if price == 0 then price = nil end
            elseif offer.quantity then
                if not offer.quote then
                    note = EllesmereUI.L("No quote")
                elseif offer.price > offer.quote.price then
                    note = "|cffff9060" .. EllesmereUI.L("Above low") .. "|r"
                else
                    note = EllesmereUI.L("At/below low")
                end
            elseif offer.gain then
                note = E.L(slotNames[offer.slot]) .. "  +" .. offer.gain
            elseif offer.previous and offer.previous ~= offer.price then
                note = ("%+.1f%%"):format(100 * (offer.price / offer.previous - 1))
            elseif not offer.price then
                note = EllesmereUI.L("No quote")
            end
            row.price:SetText(Money(price))
            row.note:SetText(note)
            if GameTooltip:IsOwned(row) then Hover(row) end
        end
    end
end

function M.ShowTab(key, listings, preview, keepPage)
    if current == "Bags" and key ~= "Bags" then panel:UnregisterEvent("BAG_UPDATE_DELAYED") end
    if not keepPage or current ~= key then page = 1 end
    current = key
    M.focus = key
    local source = listings
    if key == "Shopping" then source = M.Shopping()
    elseif key == "Upgrades" then source = M.upgrades
    elseif key == "Bags" then
        panel:RegisterEvent("BAG_UPDATE_DELAYED")
        source = M.BagItems()
    end
    wipe(other)
    items = key == "Search" and not preview and M.sorted or other
    if source then
        for _, offer in pairs(source) do other[#other + 1] = offer end
        table.sort(other, M.Cheaper)
    end
    local accent = E.HexColor(E.GetAccentColor())
    for tab, label in pairs(tabs) do
        label:SetText(tab == current and accent .. E.L(tab) .. "|r" or E.L(tab))
    end
    if key == "Upgrades" then
        M.Status(M.metric and EllesmereUI.Lf("%d upgrades by %s. Rescan after gear or filter changes.", #items, E.L(metrics[M.metric]))
            or EllesmereUI.L("Full scan checks usable gear against your equipped items."))
    elseif key == "Bags" then
        M.Status(InCombatLockdown() and EllesmereUI.L("Open Bags outside combat.")
            or EllesmereUI.L("Stack value before fees. Hover for both prices and date."))
    elseif key == "Shopping" then
        M.Status(source and EllesmereUI.L("Shift-click for quantity. Hover for totals and price history.")
            or EllesmereUI.L("Shopping unavailable until your faction is known."))
    elseif key == "Listings" then
        M.Status(EllesmereUI.L("Your unit buyouts vs. search or scan. All variants combined."))
    elseif M.localResults and not preview then
        M.Status(EllesmereUI.Lf("%d cached results. Scan: %s", #items, date("%d %b %H:%M", M.localResults)))
    elseif M.partial then
        M.Status(EllesmereUI.L("Partial results. Narrow the search for more."))
    else
        M.Status(EllesmereUI.Lf("%d items by unit price. Search by name at the auction house.", #items))
    end
    Draw()
end

local function Label(owner, x, y, width, text, size)
    local label = owner:CreateFontString(nil, "OVERLAY")
    if view then view:Font(label, size or 12) else E.ApplyModuleFont(label, nil, size or 12) end
    label:SetPoint("TOPLEFT", x, -y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(text)
    return label
end

local function Button(x, y, width, text, action)
    local b = CreateFrame("Button", nil, panel)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, 25)
    local _, _, label = E.MakeStyledButton(b, text, 12, E.WB_COLOURS, action)
    controls[#controls + 1] = { b, x, y, width }
    return label, b
end

Hover = function(row)
    local offer = row.offer
    GameTooltip:SetOwner(row, "ANCHOR_LEFT")
    if offer.link then GameTooltip:SetHyperlink(offer.link) else GameTooltip:SetItemByID(offer.id) end
    if offer.price then
        GameTooltip:AddLine(EllesmereUI.L("Market") .. "  " .. Money(offer.price) .. "  " .. date("%d %b %H:%M", offer.time), E.GetAccentColor())
    end
    if offer.stack then
        GameTooltip:AddLine(EllesmereUI.L("Quantity") .. "  " .. offer.stack)
        if offer.vendor then
            GameTooltip:AddLine(EllesmereUI.Lf("Vendor: %s each, %s total", Money(offer.vendor), Money(offer.vendor * offer.stack)))
        end
        if offer.price then
            GameTooltip:AddLine(EllesmereUI.Lf("Auction before fees: %s total", Money(offer.price * offer.stack)))
            if offer.vendor then
                local diff = (offer.price - offer.vendor) * offer.stack
                GameTooltip:AddLine(EllesmereUI.Lf("Auction minus vendor: %s", (diff < 0 and "-" or "+") .. Money(math.abs(diff))))
            end
        elseif not offer.bound and not offer.keep then
            GameTooltip:AddLine(EllesmereUI.L("No auction quote available"))
        end
    end
    if offer.wanted and offer.price then
        GameTooltip:AddLine(EllesmereUI.Lf("Shopping total: %s", Money(offer.price * offer.wanted)))
    end
    if offer.history then
        GameTooltip:AddLine(EllesmereUI.L("Price History"))
        for _, point in ipairs(offer.history) do
            GameTooltip:AddLine(date("%d %b %H:%M", point.time) .. "  " .. Money(point.price))
        end
    elseif offer.previous then GameTooltip:AddLine(EllesmereUI.L("Previous") .. "  " .. Money(offer.previous)) end
    if offer.quantity then GameTooltip:AddLine(EllesmereUI.L("Quantity") .. "  " .. offer.quantity) end
    if offer.quote then
        local source = offer.fromScan and EllesmereUI.L("Full scan low") or EllesmereUI.L("Search low")
        GameTooltip:AddLine(source .. "  " .. Money(offer.quote.price) .. "  " .. date("%d %b %H:%M", offer.quote.time))
    end
    GameTooltip:AddLine(EllesmereUI.L("Shift-click to set shopping quantity."), .7, .7, .7)
    GameTooltip:Show()
end

local function SelectItem(row, button)
    local offer = row.offer
    if not offer then return end
    if button == "LeftButton" and IsShiftKeyDown and IsShiftKeyDown() then
        local list = M.Shopping()
        if not list then return M.Status(EllesmereUI.L("Shopping unavailable until your faction is known.")) end
        local item = list[offer.id]
        E:ShowInputPopup({
            title = "Shopping Quantity", message = ItemName(offer) or ("#" .. offer.id),
            numeric = true, maxLetters = 4, initialText = tostring(item and item.wanted or 1),
            validate = function(text)
                if not tonumber(text) or tonumber(text) < 1 then return EllesmereUI.L("Enter a quantity from 1 to 9999.") end
            end,
            onConfirm = function(text)
                if list ~= M.Shopping() then return end
                M.SetQuantity(offer.quote or offer, tonumber(text))
                if panel:IsShown() then M.ShowTab("Shopping") end
            end,
        })
    elseif button == "RightButton" then
        if not M.ToggleItem(offer.quote or offer) then
            M.Status(EllesmereUI.L("Shopping unavailable until your faction is known."))
            return
        end
        if current == "Shopping" then M.ShowTab(current, nil, nil, true) else Draw() end
    else
        local name = ItemName(offer)
        if not name then return E.OpenMarketItem(offer.id) end
        search:SetText(name)
        M.Search(name)
    end
end

local requested
local function FillItem(id)
    local name = C_Item.GetItemNameByID(id)
    if not name then return false end
    search:SetText(name)
    M.Status(EllesmereUI.L("Right-click to track. Find checks local prices away from an auctioneer."))
    return true
end

local function ClearRequest()
    if not requested then return end
    requested = nil
    panel:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
end

local function Event(_, event, id, loaded)
    if event == "BAG_UPDATE_DELAYED" then
        if current == "Bags" then M.ShowTab("Bags", nil, nil, true) end
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        if not requested or requested ~= id then return end
        ClearRequest()
        if not loaded or not FillItem(id) then M.Status(EllesmereUI.L("Item name unavailable.")) else Draw() end
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" then
        M.ReadScan()
    elseif event == "OWNED_AUCTIONS_UPDATED" then
        M.ReadListings()
    elseif event == "AUCTION_HOUSE_CLOSED" or event == "AUCTION_HOUSE_SHOW_ERROR" then
        if event == "AUCTION_HOUSE_SHOW_ERROR" and not (M.checking or M.running or M.browsing) then return end
        M.Cancel()
        M.Status(event == "AUCTION_HOUSE_CLOSED" and EllesmereUI.L("Auction house closed. Showing last seen prices.") or EllesmereUI.L("Auction house error. Try again."))
    elseif event == "AUCTION_HOUSE_BROWSE_FAILURE" then
        if not M.browsing then return end
        M.Cancel()
        M.Status(EllesmereUI.L("Search failed. Try again."))
    else
        M.QueueBrowse()
    end
end

-- Use the auction content area. Leave the Blizzard title, money and mode
-- tabs in place. Only position our own frames, never rewrite native tabs.
local function Layout()
    embedded = host and host:IsShown() or false
    if view then view.embedded = embedded end
    local width, height = 454, 454
    if embedded then
        local scale = host:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local fit = math.min(1, (host:GetHeight() - 64) / height, (host:GetWidth() - 16) / width)
        width, height = (host:GetWidth() - 16) / fit, (host:GetHeight() - 64) / fit
        panel:SetScale(scale * fit)
        panel:SetAlpha(1)
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", host, "TOPLEFT", 8 / fit, -30 / fit)
        panel:SetFrameStrata(host:GetFrameStrata())
        panel:SetFrameLevel(host:GetFrameLevel() + 40)
    else
        panel:SetFrameStrata(view and "FULLSCREEN" or "DIALOG")
        if not view then
            panel:ClearAllPoints()
            panel:SetPoint("RIGHT", -35, 0)
        end
    end
    panel:SetSize(width, height)
    if nearby then nearby:SetShown(not embedded and not back) end
    returnButton:SetShown(back ~= nil)
    local extra = width - 454
    local function Move(widget, x, y, w)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", x, -y)
        widget:SetWidth(w)
    end
    for _, c in ipairs(controls) do
        local x, y, w = c[2], c[3], c[4]
        if y == 82 then
            x, w = x + (x - 14) / 86 * extra / 5, w + extra / 5
        elseif y == 411 then
            x, y = x + extra, height - 43
        else
            x = x + extra
        end
        Move(c[1], x, y, w)
    end
    search:SetWidth(180 + extra)
    status:SetWidth(width - 28)
    Move(hint, 14, height - 37, 270 + extra)
    Move(pageNumber, 328 + extra, height - 37, 78)
    for _, row in ipairs(rows) do
        row:SetWidth(width - 28)
        row.name:SetWidth(169 + extra * .65)
        Move(row.note, 200 + extra * .65, 5, 100 + extra * .35)
        Move(row.price, 302 + extra, 5, 122)
    end
    if hostLabel then hostLabel:SetText((embedded and E.HexColor(E.GetAccentColor()) or "") .. EllesmereUI.L("Market") .. "|r") end
end

local function Build()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:Hide()
    panel:SetSize(454, 454)
    panel:SetPoint("RIGHT", -35, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.045, 0.055, 0.067, 0.98)
    if E.SkinPluginWindow then
        E.SkinPluginWindow(panel, bg)
    else
        E.PP.CreateBorder(panel, 0.25, 0.28, 0.3, 1)
    end
    local title = Label(panel, 14, 14, 155, EllesmereUI.L("Market"), 16)
    if view then view:Accent(title) else title:SetTextColor(E.GetAccentColor()) end
    if E.HasNearbyServices and E.HasNearbyServices() then
        local _
        _, nearby = Button(175, 10, 142, "Find auctioneer", function()
            panel:Hide()
            E.OpenNearbyService("AUCTIONEER")
        end)
    end
    local _
    _, returnButton = Button(175, 10, 142, "Back", function()
        local callback = back
        panel:Hide()
        if callback then callback() end
    end)
    Button(325, 10, 78, "Settings", function() if E.OpenPlugin(addon) then panel:Hide() end end)
    Button(410, 10, 30, "X", function() panel:Hide() end)

    search = CreateFrame("EditBox", nil, panel)
    search:SetPoint("TOPLEFT", 14, -46)
    search:SetSize(180, 25)
    if view then view:Font(search, 12) else search:SetFont(E.GetFontPath(), 12, "") end
    search:SetAutoFocus(false)
    search:EnableMouse(true)
    search:SetTextInsets(6, 6, 0, 0)
    search:SetMaxLetters(80)
    E.PP.CreateBorder(search, 0.23, 0.26, 0.3, 1)
    local function Submit()
        ClearRequest()
        search:ClearFocus()
        M.Search(strtrim(search:GetText()))
    end
    search:SetScript("OnEnterPressed", Submit)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnTextChanged", ClearRequest)
    Button(202, 46, 68, "Find", Submit)
    Button(278, 46, 162, "Full scan", function()
        ClearRequest()
        M.Scan()
    end)
    for i, key in ipairs({ "Search", "Shopping", "Upgrades", "Listings", "Bags" }) do
        tabs[key] = Button(14 + (i - 1) * 86, 82, 82, key, function()
            ClearRequest()
            if key == "Listings" then M.CheckListings() else M.ShowTab(key) end
        end)
    end
    status = Label(panel, 14, 117, 426, "", 11)
    status:SetTextColor(0.75, 0.8, 0.85)
    for i = 1, perPage do
        local row = CreateFrame("Button", nil, panel)
        row:SetSize(426, 25)
        row:SetPoint("TOPLEFT", 14, -139 - (i - 1) * 26)
        row:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", SelectItem)
        row:SetScript("OnEnter", Hover)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetPoint("LEFT", 2, 0)
        row.icon:SetSize(20, 20)
        row.icon:SetTexCoord(.07, .93, .07, .93)
        row.name = Label(row, 27, 5, 169, "")
        row.note = Label(row, 200, 5, 100, "")
        row.note:SetTextColor(E.GetAccentColor())
        row.price = Label(row, 302, 5, 122, "")
        row.price:SetJustifyH("RIGHT")
        row.price:SetTextColor(1, 0.84, 0.49)
        rows[i] = row
    end
    hint = Label(panel, 14, 417, 270, EllesmereUI.L("Click to search. Right-click to toggle shopping."), 11)
    _, panel.prevPage = Button(295, 411, 32, "<", function() page = page - 1; Draw() end)
    pageNumber = Label(panel, 328, 417, 78, "", 11)
    pageNumber:SetJustifyH("CENTER")
    _, panel.nextPage = Button(408, 411, 32, ">", function() page = page + 1; Draw() end)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, delta)
        if delta > 0 and page > 1 then
            page = page - 1
        elseif delta < 0 and page < math.ceil(#items / perPage) then
            page = page + 1
        else
            return
        end
        Draw()
    end)
    panel:SetScript("OnEvent", Event)
    panel:SetScript("OnHide", function(self)
        requested, back, embedded = nil, nil, nil
        if hostLabel then hostLabel:SetText(EllesmereUI.L("Market")) end
        if view then view.embedded = nil end
        self:UnregisterAllEvents()
        M.Cancel()
        search:ClearFocus()
        search:SetText("")
        M.scan, M.partial, M.sorted = nil, nil, nil
        M.localResults, M.resultsKey, M.scanTime, M.scanKey = nil, nil, nil, nil
        M.results, M.upgrades, M.metric = nil, nil, nil
        items = other
        wipe(other)
        for _, row in ipairs(rows) do row.offer = nil end
    end)
    if view then view:Attach(panel) end
    E.RegisterEscapeClose(panel)
end

local function Open()
    if not panel then Build() end
    if panel:IsShown() then panel:Raise(); return end
    panel:SetScale(math.min(1, UIParent:GetWidth() / 474, UIParent:GetHeight() / 474))
    Layout()
    panel:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    panel:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
    panel:RegisterEvent("AUCTION_HOUSE_BROWSE_FAILURE")
    panel:RegisterEvent("AUCTION_HOUSE_SHOW_ERROR")
    panel:RegisterEvent("AUCTION_HOUSE_CLOSED")
    panel:RegisterEvent("OWNED_AUCTIONS_UPDATED")
    panel:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
    panel:Show()
    if embedded then
        local snapshot = C_AuctionHouse.GetBrowseResults()
        if snapshot and #snapshot > 0 then
            M.focus = "Search"
            M.Browse(snapshot)
            return
        end
    end
    local list = M.Shopping()
    M.ShowTab(list and next(list) and "Shopping" or "Search")
end

E.OpenMarket = Open
function E.OpenMarketItem(id, onBack)
    if issecretvalue(id) or type(id) ~= "number" or id <= 0 or id > 2147483647 or id % 1 ~= 0 then return end
    Open()
    if type(onBack) == "function" then
        back = onBack
        returnButton:Show()
        if nearby then nearby:Hide() end
    end
    ClearRequest()
    search:ClearFocus()
    M.ShowTab("Search", { M.Quote(id) or { id = id } }, true)
    M.focus = nil
    if FillItem(id) then return true end
    search:SetText("")
    requested = id
    panel:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    M.Status(EllesmereUI.L("Loading item name..."))
    C_Item.RequestLoadItemDataByID(id)
    return true
end

SLASH_ELLESMEREUIMARKET1 = "/euimarket"
SlashCmdList.ELLESMEREUIMARKET = function(msg)
    local query = msg and strtrim(msg)
    if query and query ~= "" then
        Open()
        ClearRequest()
        search:SetText(query)
        M.Search(query)
    elseif panel and panel:IsShown() then panel:Hide() else Open() end
end

local function Settings(_, parent, y)
    local W = E.Widgets
    local _, h = W:DualRow(parent, y, {
        type = "button", text = "Open Market", onClick = Open,
    }, {
        type = "input", text = "Max gold per item (0 = unlimited)",
        getValue = function() return tostring(M.Settings().budget or 0) end,
        setValue = function(v) M.Settings().budget = math.min(1000000000, math.max(0, tonumber(v) or 0)) end,
    })
    y = y - h
    _, h = W:DualRow(parent, y, {
        type = "dropdown", text = "Upgrade metric", values = metrics,
        getValue = function() return M.Settings().metric or "level" end,
        setValue = function(v)
            M.Settings().metric = v
            if M.SyncReward then M.SyncReward() end
            if E.RefreshBagPluginItems then E.RefreshBagPluginItems() end
        end,
    }, {
        type = "dropdown", text = "Best per slot", values = { cheap = "Cheapest", value = "Gold per point", gain = "Largest gain" },
        getValue = function() return M.Settings().ranking or "cheap" end,
        setValue = function(v) M.Settings().ranking = v end,
    })
    y = y - h
    _, h = W:DualRow(parent, y, {
        type = "slider", text = "Minimum gain", min = 1, max = 100, step = 1,
        getValue = function() return M.Settings().minimum or 1 end,
        setValue = function(v)
            M.Settings().minimum = v
            if M.SyncReward then M.SyncReward() end
            if E.RefreshBagPluginItems then E.RefreshBagPluginItems() end
        end,
    }, E.IS_FOREVER and {
        type = "toggle", text = "Share full scan prices",
        tooltip = "Keep unit prices until logout for Forever Essentials. Select Market as the price source there.",
        getValue = function() return M.Settings().sharePrices or false end,
        setValue = function(v) M.SharePrices(v); E:RefreshPage() end,
    } or E.BlankRowCfg())
    if E.IS_FOREVER then
        y = y - h
        _, h = W:DualRow(parent, y, {
            type = "toggle", text = "Bag price tooltips",
            tooltip = "Show the last shared full scan's lowest unit price for this item ID in bags and equipment. All variants combined.",
            disabled = function() return not M.Settings().sharePrices end,
            disabledTooltip = "Share full scan prices",
            getValue = function() return M.Settings().bagPrices or false end,
            setValue = M.BagPrices,
        }, M.SyncReward and {
            type = "toggle", text = "Best Quest Upgrade",
            tooltip = "Mark the largest usable upgrade among quest rewards using the selected metric and minimum gain.",
            getValue = function() return M.Settings().rewardUpgrade == true end,
            setValue = function(v) M.Settings().rewardUpgrade = v; M.SyncReward() end,
        } or E.BlankRowCfg())
    end
    y = y - h
    _, h = W:DualRow(parent, y, {
        type = "toggle", text = "Save Last Full Scan",
        tooltip = "Keep the latest full scan for local searches and bag estimates after logout. Turning this off clears this market's saved scan.",
        getValue = function() return M.Settings().saveScan == true end,
        setValue = function(v)
            M.SetCache(v)
            if M.EnablePriceTooltip then M.EnablePriceTooltip() end
            E:RefreshPage()
        end,
    }, {
        type = "slider", text = "Quote Lifetime (hours)", min = 1, max = 72, step = 1,
        getValue = function() return M.Settings().cacheHours or 12 end,
        setValue = function(v) M.Settings().cacheHours = v end,
    })
    if view then
        return view:Rows(parent, y - h)
    end
    return math.abs(y - h)
end

if E.NewPluginWindow then
    view = E.NewPluginWindow(addon, "Auctions", "Shopping", "Market",
        { budget=0, metric="level", ranking="cheap", minimum=1, sharePrices=false, bagPrices=false, rewardUpgrade=false,
          saveScan=false, cacheHours=12 }, M.RefreshSharing, function(p)
        for _, k in ipairs({ "budget", "metric", "ranking", "minimum", "sharePrices", "bagPrices" }) do
            if EllesmereUIMarketDB and EllesmereUIMarketDB[k] ~= nil then p[k] = EllesmereUIMarketDB[k] end
        end
    end, function(key, v)
        if key == "metric" then return metrics[v] ~= nil end
        if key == "ranking" then return v == "cheap" or v == "value" or v == "gain" end
        if key == "minimum" then return v >= 1 and v <= 100 and v == math.floor(v) end
        if key == "cacheHours" then return v >= 1 and v <= 72 and v == math.floor(v) end
        if key == "budget" then return v >= 0 and v <= 1000000000 end
        return true
    end)
    M.view = view
    if M.EnablePriceTooltip and M.Settings().saveScan then M.EnablePriceTooltip() end
    if M.SyncReward and M.Settings().rewardUpgrade then M.SyncReward() end
end

E.RegisterPlugin(addon, {
    label = "Market",
    modules = { {
        key = "Auctions", title = "Auction House", pages = { "Shopping" },
        description = "Open /euimarket at the auction house. Full scan applies these filters to usable gear.",
        buildPage = Settings,
    } },
})

local function AttachAuction()
    if host or not AuctionHouseFrame then return end
    if InCombatLockdown() then
        E.CombatQueue.Defer("EUIMarketTab", AttachAuction)
        return
    end
    host = AuctionHouseFrame
    local tab = CreateFrame("Button", nil, host)
    tab:SetSize(108, 25)
    if host.AuctionsTab then
        tab:SetPoint("LEFT", host.AuctionsTab, "RIGHT", 6, 0)
    else
        tab:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", -24, 0)
    end
    local _, _, label = E.MakeStyledButton(tab, "Market", 13, E.WB_COLOURS, function()
        if embedded then panel:Hide() else Open() end
    end)
    hostLabel = label
    local function Leave()
        if embedded then panel:Hide() end
    end
    host:HookScript("OnHide", Leave)
    host:HookScript("OnShow", function()
        if panel and panel:IsShown() then Layout() end
    end)
    for _, key in ipairs({ "BuyTab", "SellTab", "AuctionsTab" }) do
        if host[key] then host[key]:HookScript("OnClick", Leave) end
    end
    if host.SetDisplayMode then hooksecurefunc(host, "SetDisplayMode", Leave) end
end
if EventUtil and EventUtil.ContinueOnAddOnLoaded then
    EventUtil.ContinueOnAddOnLoaded("Blizzard_AuctionHouseUI", AttachAuction)
end
