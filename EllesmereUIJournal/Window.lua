if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
if not ns.List then return end
local EUI = EllesmereUI
local view
local window, tab, selected, left, right, search, tabs, collapse
local count = 12
local pending
local focus, banner, picture, heading, subtitle, back
local loading, scan
local Open, resume, closeInline

local function Fill(f, r, g, b, a)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(r, g, b, a)
    return bg
end

local function Text(f, size, width, x, y)
    local label = f:CreateFontString(nil, "OVERLAY")
    label:SetPoint("TOPLEFT", x, -y)
    label:SetSize(width, 24)
    if view then view:Font(label, size) else label:SetFont(EUI.GetFontPath(), size, "") end
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    return label
end

local function Button(parent, x, y, width, title, action, selectable)
    local f = CreateFrame("Button", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(width, 26)
    if not selectable then
        local _, _, label = EUI.MakeStyledButton(f, title, 12, EUI.WB_COLOURS, action, true)
        f.label = label
        return f
    end
    f.bg = Fill(f, .15, .16, .18, .8)
    f.label = Text(f, 12, width - 16, 8, 1)
    f.label:SetText(EUI.L(title))
    f.label:SetJustifyH("CENTER")
    local glow = f:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, .08)
    f:SetScript("OnClick", action)
    return f
end

local function Paint(f, active)
    if active then
        local r, g, b = EUI.GetAccentColor()
        f.bg:SetColorTexture(r, g, b, .19)
        f.label:SetTextColor(r, g, b)
    else
        f.bg:SetColorTexture(.15, .16, .18, .55)
        f.label:SetTextColor(.93, .93, .93)
    end
end

local function ClampOffset(rows, offset, visible)
    return math.max(0, math.min(offset, #rows - (visible or count)))
end

local function Display(pane, offset)
    local rows = pane.data
    local visible = pane == right and tab == "Dungeons" and count - 3 or count
    offset = ClampOffset(rows, offset, visible)
    pane.offset = offset
    for i, button in ipairs(pane.rows) do
        local row = i <= visible and rows[offset + i]
        if pane.visible ~= visible then
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", 0, -(count - visible + i - 1) * 28)
        end
        button.row = row
        if row then
            local text = row.text or row.link or row.name
            local item = row.item or (row.link and tonumber(row.link:match("item:(%d+)")))
            if pane == left and item then
                text = (EUI.IsJournalWanted(item) and "|cffffcf64* |r" or "") .. row.link
            end
            local icon = row.icon or (item and (C_Item.GetItemIconByID(item) or 134400))
            if icon then
                text = "|T" .. icon .. ":17:17|t  " .. text
            end
            button.label:SetText(text)
            Paint(button, row.accent or (pane == left and selected == row.key))
            button:Show()
        else
            button:Hide()
        end
    end
    pane.visible = visible
    if EUI.UpdatePluginPager then
        EUI.UpdatePluginPager(pane.prevPage, pane.nextPage, offset, visible, #rows)
    end
    local range = #rows == 0 and EllesmereUI.L("No entries") or
        ("%d - %d  /  %d"):format(offset + 1, math.min(offset + visible, #rows), #rows)
    if pane == right and right.selection then range = range .. "    " .. right.selection end
    pane.status:SetText(range)
end

local empty = {
    Dungeons = "Search dungeons or bosses.",
    Loot = "No matching loot.",
    Quests = "No matching dungeon or raid quests.",
    Rolls = "No matching group rolls in loot history.",
    Wishlist = "Click a drop or reward to add it. Or type /euijournal want 12345.",
}

local function Details(current, offset)
    local show = tab == "Dungeons" and current ~= nil
    banner:SetShown(show)
    if show then
        picture:SetTexture(current.icon)
        heading:SetText(current.name)
        subtitle:SetText(focus and (focus.name or EllesmereUI.L("Quests")) or EllesmereUI.L("Select a boss to view loot."))
        back:SetShown(focus ~= nil)
    end
    right.selection = current and (current.link or current.name) or false
    right.data = current and ns.Details(tab, current, focus) or { { text = EUI.L(empty[tab]) } }
    Display(right, offset)
end

local Refresh

-- Only the searchable loot tab needs to resolve the whole catalogue.
local function LoadNames(rows)
    if tab ~= "Loot" or loading ~= rows or window.folded or not window:IsShown() then return end
    for i = scan + 1, math.min(scan + 8, #rows) do
        ns.UpdateLootName(rows[i].key)
        scan = i
    end
    if scan < #rows then
        RunNextFrame(function() LoadNames(rows) end)
    end
    if scan == #rows or scan == 8 or scan % 80 == 0 then Refresh() end
end

Refresh = function(reset)
    pending = nil
    local find = strlower(search:GetText())
    local rows, current = {}, nil
    local list = ns.List(tab)
    if tab == "Loot" and loading ~= list then
        loading, scan = list, 0
        RunNextFrame(function() LoadNames(list) end)
    elseif tab ~= "Loot" then
        loading = nil
    end
    for _, row in ipairs(list) do
        local text = row.search or (row.name .. " " .. (row.link or ""))
        if find == "" or strlower(text):find(find, 1, true) then
            rows[#rows + 1] = row
            if row.key == selected then current = row end
        end
    end
    current = current or rows[ClampOffset(rows, left.offset) + 1]
    if not current or current.key ~= selected then reset, focus = true, nil end
    selected = current and current.key
    left.data = rows
    Display(left, left.offset)
    Details(current, reset and 0 or right.offset)
end

local function RequestRefresh()
    if pending or window.folded or not window:IsShown() then return end
    local token = {}
    pending = token
    C_Timer.After(0, function()
        if pending == token then Refresh() end
    end)
end

local function Switch(name, instanceID)
    if tab and tab ~= name then ns.ClearRequests() end
    tab, selected, focus = name, nil, nil
    left.offset = 0
    if name == "Dungeons" then
        local id = instanceID or select(8, GetInstanceInfo())
        if not issecretvalue(id) then
            for i, row in ipairs(ns.List(tab)) do
                if row.key == id then selected, left.offset = id, i - 1; break end
            end
        end
    end
    for t, f in pairs(tabs) do Paint(f, t == name) end
    search:SetText("")
    Refresh(true)
end

local function Enter(f)
    local row = f.row
    if row.link then
        GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(row.link)
        if row.item and EUI.OpenMarketItem then
            local price = EUI.MarketUnitPrice and EUI.MarketUnitPrice(row.link)
            if price then
                GameTooltip:AddLine(EllesmereUI.Lf("Last scan per item: %s", C_CurrencyInfo.GetCoinTextureString(price)))
            end
            GameTooltip:AddLine(EllesmereUI.L("Alt-click to look up this item in Market."), EUI.GetAccentColor())
            GameTooltip:Show()
        end
    elseif row.pin then
        local tip = row.text .. "\n" .. EllesmereUI.L("Click to print a map link.")
        if EUI.PlanTravelRoute then tip = tip .. "\n" .. EllesmereUI.L("Alt-click to plan a route.") end
        EUI.ShowWidgetTooltip(f, tip)
    elseif f.label:IsTruncated() then
        EUI.ShowWidgetTooltip(f, f.label:GetText())
    end
end

local function Leave(f)
    if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
    EUI.HideWidgetTooltip()
end

local function VisitMarket(id, onBack)
    if not EUI.OpenMarketItem or InCombatLockdown() then return end
    local ok, opened = pcall(EUI.OpenMarketItem, id, onBack)
    if ok and opened then return true end
    EUI.Print(EllesmereUI.L("Could not open Market for this item."))
end

-- Group Finder supplies its own results area. This page never moves or hides
-- the Blizzard frame, and shares the standalone journal's data and row actions.
function EUI.CreateGroupJournal(parent, close, reopen)
    local page = CreateFrame("Frame", nil, parent)
    page:Hide()
    page:EnableMouse(true)
    page:EnableMouseWheel(true)
    page:SetClipsChildren(true)
    Fill(page, .044, .049, .06, 1)
    local heading = Text(page, 12, 144, 84, 1)
    heading:SetTextColor(EUI.GetAccentColor())
    local rows, place, topic, offset, first = {}, nil, nil, 0, 0
    local Draw
    local function Scroll(delta)
        offset = math.max(0, offset + delta)
        Draw()
    end
    Button(page, 0, 0, 78, "Groups", close)
    local backButton = Button(page, 232, 0, 88, "Back", function()
        if topic then
            offset, topic = topic.offset, topic.parent
        else
            place, offset = nil, first
        end
        Draw()
    end)
    local function Click(button)
        Leave(button)
        local row = button.row
        if row.boss or row.quests or row.quest then
            row.parent, row.offset = topic, offset
            topic, offset = row, 0
        elseif row.bosses then
            place, first, offset = row, offset, 0
        elseif row.item then
            if EUI.OpenMarketItem and IsAltKeyDown() then
                local visit = {}
                if VisitMarket(row.item, function()
                    if resume == visit then resume = nil; reopen() end
                end) then
                    resume = visit
                    close()
                end
                return
            end
            ns.Toggle(row.item, row.link)
        elseif row.pin then
            if EUI.PlanTravelRoute and IsAltKeyDown() then
                local pin = row.pin
                EUI.PlanTravelRoute(pin.zone, pin.x / 100, pin.y / 100, pin.text)
            else
                ns.Pin(row.pin)
            end
            return
        end
        Draw()
    end
    local range = Text(page, 11, 212, 4, 0)
    local prev = Button(page, 236, 0, 40, "<", function() Scroll(-page.capacity) end)
    local nextPage = Button(page, 280, 0, 40, ">", function() Scroll(page.capacity) end)
    Draw = function()
        local data = place and ns.Details("Dungeons", place, topic, true) or ns.List("Dungeons")
        local capacity = math.max(1, math.floor(((page:GetHeight() or 0) - 56) / 28))
        page.capacity = capacity
        offset = ClampOffset(data, offset, capacity)
        heading:SetText(topic and (topic.name or EllesmereUI.L("Quests")) or place and place.name or EllesmereUI.L("Dungeons"))
        backButton:SetShown(place ~= nil)
        for i = 1, math.max(capacity, #rows) do
            local row = i <= capacity and data[offset + i]
            local button = rows[i]
            if not button then
                button = Button(page, 0, i * 28, 320, "", Click, true)
                button.label:SetJustifyH("LEFT")
                button:SetScript("OnEnter", Enter)
                button:SetScript("OnLeave", Leave)
                rows[i] = button
            end
            button.row = row
            if row then
                local icon = row.icon or (row.item and (C_Item.GetItemIconByID(row.item) or 134400))
                local text = row.text or row.name
                button.label:SetText(icon and ("|T" .. icon .. ":17:17|t  " .. text) or text)
                Paint(button, row.accent)
            end
            button:SetShown(not not row)
        end
        local y = -(capacity + 1) * 28
        range:SetPoint("TOPLEFT", 4, y)
        prev:SetPoint("TOPLEFT", 236, y)
        nextPage:SetPoint("TOPLEFT", 280, y)
        range:SetText(("%d - %d  /  %d"):format(offset + 1, math.min(offset + capacity, #data), #data))
        if EUI.UpdatePluginPager then EUI.UpdatePluginPager(prev, nextPage, offset, capacity, #data) end
    end
    page:SetScript("OnMouseWheel", function(_, delta) Scroll(-delta * 3) end)
    page:SetScript("OnSizeChanged", function(self) if self:IsShown() then Draw() end end)
    page:SetScript("OnHide", function(self)
        closeInline = nil
        self:UnregisterAllEvents()
        if not window or not window:IsShown() then ns.ClearRequests() end
    end)
    page:SetScript("OnEvent", function(_, event, ...)
        if event == "ITEM_DATA_LOAD_RESULT" or event == "QUEST_DATA_LOAD_RESULT" then
            local changed, title = ns.DataLoaded(event, ...)
            if not changed then return end
            if title and topic and topic.quest == (...) then topic.name = title end
        end
        if topic then Draw() end
    end)
    function page:Browse(map, restore)
        if not restore then
            local current
            for _, entry in ipairs(ns.List("Dungeons")) do
                if entry.key == map then current = entry; break end
            end
            if map and not current then return end
            place, topic, offset, first = current, nil, 0, 0
        end
        resume, closeInline = nil, close
        if window and window:IsShown() then window:Hide() end
        self:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        self:RegisterEvent("QUEST_DATA_LOAD_RESULT")
        self:RegisterEvent("QUEST_LOG_UPDATE")
        self:RegisterEvent("BAG_UPDATE_DELAYED")
        self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:Show()
        Draw()
        return true
    end
    return page
end

local function Pane(x, width)
    local pane = CreateFrame("Frame", nil, window)
    pane:SetPoint("TOPLEFT", x, -86)
    pane:SetSize(width, 368)
    pane.rows, pane.offset = {}, 0
    local function Click(f)
        Leave(f)
        local row = f.row
        if pane == left then
            selected, focus = row.key, nil
            Refresh(true)
        elseif row.destination then
            Switch("Dungeons", row.destination)
            row.offset, focus = 0, row
            Refresh(true)
        elseif row.boss or row.quests or row.quest then
            row.parent, row.offset = focus, right.offset
            focus = row
            Refresh(true)
        elseif row.pin then
            if EUI.PlanTravelRoute and IsAltKeyDown() then
                local pin = row.pin
                collapse(true)
                EUI.PlanTravelRoute(pin.zone, pin.x / 100, pin.y / 100, pin.text)
            else
                ns.Pin(row.pin)
            end
        elseif row.item then
            if EUI.OpenMarketItem and IsAltKeyDown() then
                local token, query = {}, search:GetText()
                if VisitMarket(row.item, function()
                    if resume == token and not window:IsShown() then Open(tab, nil, nil, query) end
                end) then
                    resume = token
                    window:Hide()
                end
                return
            end
            ns.Toggle(row.item, row.link)
            Refresh()
        end
    end
    for i = 1, count do
        local f = Button(pane, 0, (i - 1) * 28, width, "", Click, true)
        f.label:SetJustifyH("LEFT")
        f:SetScript("OnEnter", Enter)
        f:SetScript("OnLeave", Leave)
        pane.rows[i] = f
    end
    pane.status = Text(pane, 11, width - 100, 8, 340)
    pane.status:SetTextColor(.68, .71, .76)
    local function Scroll(delta)
        local offset = ClampOffset(pane.data, pane.offset + delta, pane.visible)
        if offset == pane.offset then return end
        Display(pane, offset)
    end
    pane.prevPage = Button(pane, width - 80, 340, 38, "<", function() Scroll(-pane.visible) end)
    pane.nextPage = Button(pane, width - 40, 340, 38, ">", function() Scroll(pane.visible) end)
    pane:EnableMouseWheel(true)
    pane:SetScript("OnMouseWheel", function(_, delta) Scroll(-delta * 3) end)
    return pane
end

local function Build()
    window = CreateFrame("Frame", "EUIJournalWindow", UIParent)
    window.folded = false
    window:Hide()
    window:SetSize(744, 490)
    window:SetPoint("TOPLEFT", UIParent, "CENTER", -372, 245)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    local background = Fill(window, .044, .049, .06, .98)
    if EUI.SkinPluginWindow then EUI.SkinPluginWindow(window, background) end
    local title = Text(window, 16, 330, 16, 10)
    title:SetText(EllesmereUI.L("Dungeon Journal"))
    if view then view:Accent(title) else title:SetTextColor(EUI.GetAccentColor()) end
    local sourceButton, running
    if ns.WorldData.HasQuestie() then
        local function Load(token)
            if running ~= token then return end
            local text, more = ns.IndexSources()
            sourceButton.label:SetText(text)
            if more then
                RunNextFrame(function() Load(token) end)
            else
                running = nil
                sourceButton:Disable()
                if not window.folded and tab ~= "Rolls" then Refresh() end
            end
        end
        sourceButton = Button(window, 376, 9, 228, "Load QuestieDB", function()
            if running then return end
            if not ns.WorldData.RequestQuestie() then return end
            running = {}
            Load(running)
        end)
    end
    local close = Button(window, 698, 9, 30, "X", function() window:Hide() end)
    tabs = {}
    local x = 16
    local widths = { 110, 75, 86, 73, 86 }
    for i, name in ipairs({ "Dungeons", "Loot", "Quests", "Rolls", "Wishlist" }) do
        tabs[name] = Button(window, x, 46, widths[i], name, function() Switch(name) end, true)
        x = x + widths[i] + 3
    end
    local searchLabel = Text(window, 12, 57, 471, 47)
    searchLabel:SetText(EllesmereUI.L("Search"))
    search = CreateFrame("EditBox", nil, window)
    search:SetSize(200, 26)
    search:SetPoint("TOPRIGHT", -16, -46)
    if view then view:Font(search, 13) else search:SetFont(EUI.GetFontPath(), 13, "") end
    search:SetAutoFocus(false)
    search:SetTextInsets(7, 7, 0, 0)
    search:SetMaxLetters(80)
    Fill(search, .12, .13, .15, 1)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    search:SetScript("OnTextChanged", function(_, user)
        if user then
            selected, left.offset = nil, 0
            Refresh(true)
        end
    end)
    left, right = Pane(16, 268), Pane(296, 432)
    banner = CreateFrame("Frame", nil, right)
    banner:SetPoint("TOPLEFT")
    banner:SetSize(432, 80)
    Fill(banner, .1, .12, .15, .95)
    picture = banner:CreateTexture(nil, "ARTWORK")
    picture:SetPoint("LEFT")
    picture:SetSize(108, 80)
    heading = Text(banner, 14, 302, 118, 6)
    heading:SetTextColor(EUI.GetAccentColor())
    subtitle = Text(banner, 12, 302, 118, 30)
    back = Button(banner, 118, 54, 100, "Back", function()
        if not focus then return end
        right.offset, focus = focus.offset, focus.parent
        Refresh()
    end)
    local hint = Text(window, 11, 718, 16, 455)
    hint:SetHeight(32)
    hint:SetWordWrap(true)
    hint:SetTextColor(.71, .76, .79)
    hint:SetText(EllesmereUI.L("Click a reward or drop on the right to toggle its star.   |   Keep open to record kills and rolls."))
    local controls = { left, right, searchLabel, search, hint, sourceButton }
    for _, button in pairs(tabs) do controls[#controls + 1] = button end
    local fold = Button(window, 612, 9, 82, "Fold", function() collapse(not window.folded) end)
    collapse = function(folded)
        if window.folded == folded then return end
        window.folded = folded
        if folded then
            loading = nil
            ns.ClearRequests()
        end
        if folded and running then
            running = nil
            sourceButton.label:SetText(EllesmereUI.L("Resume QuestieDB"))
        end
        pending = nil
        search:ClearFocus()
        local width = folded and 290 or 744
        window:SetSize(width, folded and 44 or 490)
        for _, control in ipairs(controls) do control:SetShown(not folded) end
        fold:ClearAllPoints()
        fold:SetPoint("TOPLEFT", width - 132, -9)
        close:ClearAllPoints()
        close:SetPoint("TOPLEFT", width - 46, -9)
        fold.label:SetText(folded and EllesmereUI.L("Open") or EllesmereUI.L("Fold"))
        title:SetText(folded and EllesmereUI.L("Journal tracking") or EllesmereUI.L("Dungeon Journal"))
        if not folded and tab then Refresh() end
    end
    window:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        loading = nil
        ns.ClearRequests()
        pending = nil
        if running then
            running = nil
            sourceButton.label:SetText(EllesmereUI.L("Resume QuestieDB"))
        end
        search:ClearFocus()
        search:SetText("")
    end)
    window:SetScript("OnEvent", function(_, event, ...)
        if event == "ITEM_DATA_LOAD_RESULT" or event == "QUEST_DATA_LOAD_RESULT" then
            local changed, title = ns.DataLoaded(event, ...)
            if not changed then return end
            if title and focus and focus.quest == (...) then focus.name = title end
            if event == "ITEM_DATA_LOAD_RESULT" and tab == "Loot" then ns.UpdateLootName(...) end
        elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
            if tab == "Dungeons" and not focus then return end
        elseif event == "BOSS_KILL" then
            ns.Kill(...)
            if tab ~= "Dungeons" then return end
        elseif event == "QUEST_LOG_UPDATE" then
            if tab ~= "Quests" and not (tab == "Dungeons" and ns.HasQuestStarts(selected)) then return end
        else
            ns.Sync(...)
            if tab == "Quests" then return end
        end
        RequestRefresh()
    end)
    if view then view:Attach(window) end
    EUI.RegisterEscapeClose(window)
end

local validTabs = { Dungeons="Dungeons", Loot="Loot", Quests="Quests", Rolls="Rolls", Wishlist="Wishlist" }
Open = function(name, want, instanceID, query)
    resume = nil
    if closeInline then closeInline() end
    name = name or (view and validTabs[view:Prefs().startTab]) or "Dungeons"
    if not window then Build() end
    ns.List("Dungeons")
    if want then
        local link = select(2, C_Item.GetItemInfo(want)) or ("|Hitem:%d|h[Item %d]|h"):format(want, want)
        ns.Toggle(want, link)
    end
    if not window:IsShown() then
        window:SetScale(math.min(1, UIParent:GetWidth() / 764, UIParent:GetHeight() / 510))
        window:RegisterEvent("BOSS_KILL")
        window:RegisterEvent("QUEST_LOG_UPDATE")
        window:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        window:RegisterEvent("QUEST_DATA_LOAD_RESULT")
        window:RegisterEvent("BAG_UPDATE_DELAYED")
        window:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        if C_LootHistory then
            window:RegisterEvent("LOOT_HISTORY_UPDATE_DROP")
            window:RegisterEvent("LOOT_HISTORY_UPDATE_ENCOUNTER")
        end
        ns.Sync()
        window:Show()
    end
    if window.folded then collapse(false) end
    if query then
        search:SetText(query)
        Refresh()
    else
        Switch(name, instanceID)
    end
end

function EUI.ShowJournalDungeon(id)
    if InCombatLockdown() or issecretvalue(id) or type(id) ~= "number" then return end
    for _, place in ipairs(ns.List("Dungeons")) do
        if place.key == id then
            Open("Dungeons", nil, id)
            window:Raise()
            return true
        end
    end
end

function EUI.OpenDungeonJournal()
    if window and window:IsShown() then
        if window.folded then collapse(false) end
        window:Raise()
        return
    end
    Open()
end

SLASH_EUIJOURNAL1 = "/euijournal"
SlashCmdList.EUIJOURNAL = function(msg)
    local want = tonumber(msg:match("^want%s+(%d+)$"))
    if want and want > 0 and want < 2147483648 then Open("Wishlist", want); return end
    if msg == "" and window and window:IsShown() then window:Hide(); return end
    local names = { loot = "Loot", quests = "Quests", rolls = "Rolls", wishlist = "Wishlist" }
    Open(names[msg:lower()] or (msg ~= "" and "Dungeons" or nil))
end

if EUI.NewPluginWindow then
    view = EUI.NewPluginWindow(addon, "Guide", "Journal", "Dungeon Journal",
        { startTab="Dungeons" }, nil, nil, function(key, v)
            return key ~= "startTab" or validTabs[v] ~= nil
        end)
end

EUI.RegisterPlugin(addon, {
    label = "Dungeon Journal",
    modules = { {
        key = "Guide", title = "Field Guide", pages = { "Journal" },
        description = "Browse bosses and quest rewards. Keep the journal open to record kills and group rolls.",
        buildPage = function(_, parent, y)
            local W = EUI.Widgets
            local function Action(name)
                return { type = "button", text = name, onClick = function() Open(name) end }
            end
            local _, h = W:DualRow(parent, y, Action("Dungeons"), Action("Quests"))
            y = y - h
            _, h = W:DualRow(parent, y, Action("Rolls"), Action("Wishlist"))
            if view then
                y = y - h
                _, h = W:DualRow(parent, y,
                    view:Option("dropdown", "startTab", "Opening tab", { values=validTabs }), EUI.BlankRowCfg())
                return view:Rows(parent, y - h)
            end
            return math.abs(y - h)
        end,
    } },
})
