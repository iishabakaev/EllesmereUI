if EUI_CLIENT_BLOCKED then return end

local addon, M = ...
local E = EllesmereUI
local view
if not (E and E.RegisterPlugin and E.RealmGroupName) then return end
local panel, status, pageNumber, search
local rows, tabs, other = {}, {}, {}
local items = other
local current, page, perPage = "Search", 1, 10
local metrics = {
    level = "Item level", ITEM_MOD_STRENGTH_SHORT = "Strength", ITEM_MOD_AGILITY_SHORT = "Agility",
    ITEM_MOD_INTELLECT_SHORT = "Intellect", ITEM_MOD_SPIRIT_SHORT = "Spirit", ITEM_MOD_STAMINA_SHORT = "Stamina",
}
local slotNames = { "Head", "Neck", "Shoulder", "", "Chest", "Waist", "Legs", "Feet", "Wrist",
    "Hands", "Ring", "Ring", "Trinket", "Trinket", "Back", "Main hand", "Off hand", "Ranged" }

function M.Status(message)
    status:SetText(message)
end

local function Money(price)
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

local function Draw()
    local pages = math.max(1, math.ceil(#items / perPage))
    page = math.max(1, math.min(page, pages))
    pageNumber:SetText(page .. " / " .. pages)
    local list = M.Shopping()
    local marker = E.HexColor(E.GetAccentColor()) .. "+ |r"
    for i, row in ipairs(rows) do
        local offer = items[(page - 1) * perPage + i]
        row.offer = offer
        row:SetShown(offer ~= nil)
        if offer then
            row.name:SetText((list and list[offer.id] and marker or "") .. (ItemName(offer) or ("#" .. offer.id)))
            row.price:SetText(Money(offer.price))
            local note = ""
            if offer.quantity then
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
            end
            row.note:SetText(note)
        end
    end
end

function M.ShowTab(key, listings, preview, keepPage)
    if not keepPage or current ~= key then page = 1 end
    current = key
    M.focus = key
    local source = listings
    if key == "Shopping" then source = M.Shopping()
    elseif key == "Upgrades" then source = M.upgrades
    end
    wipe(other)
    items = key == "Search" and not preview and M.sorted or other
    if source then
        for _, offer in pairs(source) do other[#other + 1] = offer end
        table.sort(other, M.Cheaper)
    end
    local accent = E.HexColor(E.GetAccentColor())
    for tab, label in pairs(tabs) do label:SetText(tab == current and accent .. E.L(tab) .. "|r" or E.L(tab)) end
    if key == "Upgrades" then
        M.Status(M.metric and EllesmereUI.Lf("%d upgrades by %s. Rescan after gear or filter changes.", #items, E.L(metrics[M.metric]))
            or EllesmereUI.L("Full scan checks usable gear against your equipped items."))
    elseif key == "Shopping" then
        M.Status(source and EllesmereUI.L("Last seen unit prices. Change since previous quote. Hover for date.")
            or EllesmereUI.L("Shopping unavailable until your faction is known."))
    elseif key == "Listings" then
        M.Status(EllesmereUI.L("Your unit buyouts vs. search or scan. All variants combined."))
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
    return label
end

local function Hover(row)
    local offer = row.offer
    GameTooltip:SetOwner(row, "ANCHOR_LEFT")
    if offer.link then GameTooltip:SetHyperlink(offer.link) else GameTooltip:SetItemByID(offer.id) end
    GameTooltip:AddLine(EllesmereUI.L("Market") .. "  " .. Money(offer.price) .. "  " .. date("%d %b %H:%M", offer.time), E.GetAccentColor())
    if offer.previous then GameTooltip:AddLine(EllesmereUI.L("Previous") .. "  " .. Money(offer.previous)) end
    if offer.quantity then GameTooltip:AddLine(EllesmereUI.L("Quantity") .. "  " .. offer.quantity) end
    if offer.quote then
        local source = offer.fromScan and EllesmereUI.L("Full scan low") or EllesmereUI.L("Search low")
        GameTooltip:AddLine(source .. "  " .. Money(offer.quote.price) .. "  " .. date("%d %b %H:%M", offer.quote.time))
    end
    GameTooltip:Show()
end

local function SelectItem(row, button)
    local offer = row.offer
    if button == "RightButton" then
        if not M.ToggleItem(offer.quote or offer) then
            M.Status(EllesmereUI.L("Shopping unavailable until your faction is known."))
            return
        end
        if current == "Shopping" then M.ShowTab(current) else Draw() end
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
    M.Status(EllesmereUI.L("Press Find at an auctioneer to check current prices."))
    return true
end

local function ClearRequest()
    if not requested then return end
    requested = nil
    panel:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
end

local function Event(_, event, id, loaded)
    if event == "ITEM_DATA_LOAD_RESULT" then
        if not requested or requested ~= id then return end
        ClearRequest()
        if not loaded or not FillItem(id) then M.Status(EllesmereUI.L("Item name unavailable.")) end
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
    E.PP.CreateBorder(panel, 0.25, 0.28, 0.3, 1)
    local title = Label(panel, 14, 14, 155, EllesmereUI.L("Market"), 16)
    if view then view:Accent(title) else title:SetTextColor(E.GetAccentColor()) end
    if E.HasNearbyServices and E.HasNearbyServices() then
        Button(175, 10, 142, "Find auctioneer", function() E.OpenNearbyService("AUCTIONEER") end)
    end
    Button(325, 10, 78, "Settings", function() E.OpenPlugin(addon) end)
    Button(410, 10, 30, "X", function() panel:Hide() end)

    search = CreateFrame("EditBox", nil, panel)
    search:SetPoint("TOPLEFT", 14, -46)
    search:SetSize(180, 25)
    if view then view:Font(search, 12) else search:SetFont(E.GetFontPath(), 12, "") end
    search:SetAutoFocus(false)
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
    for i, key in ipairs({ "Search", "Shopping", "Upgrades", "Listings" }) do
        tabs[key] = Button(14 + (i - 1) * 108, 82, 102, key, function()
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
        row.name = Label(row, 2, 5, 194, "")
        row.note = Label(row, 200, 5, 100, "")
        row.note:SetTextColor(E.GetAccentColor())
        row.price = Label(row, 302, 5, 122, "")
        row.price:SetJustifyH("RIGHT")
        row.price:SetTextColor(1, 0.84, 0.49)
        rows[i] = row
    end
    Label(panel, 14, 417, 270, EllesmereUI.L("Click to search. Right-click to toggle shopping."), 11)
    Button(295, 411, 32, "<", function() page = page - 1; Draw() end)
    pageNumber = Label(panel, 328, 417, 78, "", 11)
    pageNumber:SetJustifyH("CENTER")
    Button(408, 411, 32, ">", function() page = page + 1; Draw() end)
    panel:SetScript("OnEvent", Event)
    panel:SetScript("OnHide", function(self)
        requested = nil
        self:UnregisterAllEvents()
        M.Cancel()
        search:ClearFocus()
        search:SetText("")
        M.scan, M.partial, M.sorted = nil, nil, nil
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
    panel:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    panel:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
    panel:RegisterEvent("AUCTION_HOUSE_BROWSE_FAILURE")
    panel:RegisterEvent("AUCTION_HOUSE_SHOW_ERROR")
    panel:RegisterEvent("AUCTION_HOUSE_CLOSED")
    panel:RegisterEvent("OWNED_AUCTIONS_UPDATED")
    panel:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
    panel:Show()
    local list = M.Shopping()
    M.ShowTab(list and next(list) and "Shopping" or "Search")
end

E.OpenMarket = Open
function E.OpenMarketItem(id)
    if issecretvalue(id) or type(id) ~= "number" or id <= 0 or id > 2147483647 or id % 1 ~= 0 then return end
    Open()
    ClearRequest()
    search:ClearFocus()
    M.ShowTab("Search", nil, true)
    M.focus = nil
    if FillItem(id) then return end
    search:SetText("")
    requested = id
    panel:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    M.Status(EllesmereUI.L("Loading item name..."))
    C_Item.RequestLoadItemDataByID(id)
end

SLASH_ELLESMEREUIMARKET1 = "/euimarket"
SlashCmdList.ELLESMEREUIMARKET = function()
    if panel and panel:IsShown() then panel:Hide() else Open() end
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
        }, E.BlankRowCfg())
    end
    if view then
        return view:Rows(parent, y - h)
    end
    return math.abs(y - h)
end

if E.NewPluginWindow then
    view = E.NewPluginWindow(addon, "Auctions", "Shopping", "Market",
        { budget=0, metric="level", ranking="cheap", minimum=1, sharePrices=false, bagPrices=false }, M.RefreshSharing, function(p)
        for _, k in ipairs({ "budget", "metric", "ranking", "minimum", "sharePrices", "bagPrices" }) do
            if EllesmereUIMarketDB and EllesmereUIMarketDB[k] ~= nil then p[k] = EllesmereUIMarketDB[k] end
        end
    end, function(key, v)
        if key == "metric" then return metrics[v] ~= nil end
        if key == "ranking" then return v == "cheap" or v == "value" or v == "gain" end
        if key == "minimum" then return v >= 1 and v <= 100 and v == math.floor(v) end
        if key == "budget" then return v >= 0 and v <= 1000000000 end
        return true
    end)
    M.view = view
end

E.RegisterPlugin(addon, {
    label = "Market",
    modules = { {
        key = "Auctions", title = "Auction House", pages = { "Shopping" },
        description = "Open /euimarket at the auction house. Full scan applies these filters to usable gear.",
        buildPage = Settings,
    } },
})
