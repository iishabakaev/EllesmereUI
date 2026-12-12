if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
if not ns.List then return end
local EUI = EllesmereUI
local view
local window, tab, selected, left, right, search, tabs, collapse
local count = 12
local pending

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

local function ClampOffset(rows, offset)
    return math.max(0, math.min(offset, #rows - count))
end

local function Display(pane, offset)
    local rows = pane.data
    offset = ClampOffset(rows, offset)
    pane.offset = offset
    for i, button in ipairs(pane.rows) do
        local row = rows[offset + i]
        button.row = row
        if row then
            button.label:SetText(row.text or row.link or row.name)
            Paint(button, row.accent or (pane == left and selected == row.key))
            button:Show()
        else
            button:Hide()
        end
    end
    pane.status:SetText(#rows == 0 and EllesmereUI.L("No entries") or
        ("%d - %d  /  %d"):format(offset + 1, math.min(offset + count, #rows), #rows))
end

local empty = {
    Dungeons = "Search dungeons or bosses.",
    Quests = "No matching dungeon or raid quests in your log.",
    Rolls = "No matching group rolls in loot history.",
    Wishlist = "Click a drop or reward to add it. Or type /euijournal want 12345.",
}

local function Refresh(reset)
    pending = nil
    local find = strlower(search:GetText())
    local rows, current = {}, nil
    for _, row in ipairs(ns.List(tab)) do
        local text = row.search or (row.name .. " " .. (row.link or ""))
        if find == "" or strlower(text):find(find, 1, true) then
            rows[#rows + 1] = row
            if row.key == selected then current = row end
        end
    end
    current = current or rows[ClampOffset(rows, left.offset) + 1]
    if not current or current.key ~= selected then reset = true end
    selected = current and current.key
    left.data = rows
    right.data = current and ns.Details(tab, current) or { { text = EUI.L(empty[tab]) } }
    Display(left, left.offset)
    Display(right, reset and 0 or right.offset)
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
    tab, selected = name, nil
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

local function Pane(x, width)
    local pane = CreateFrame("Frame", nil, window)
    pane:SetPoint("TOPLEFT", x, -86)
    pane:SetSize(width, 368)
    pane.rows, pane.offset = {}, 0
    local function Click(f)
        Leave(f)
        local row = f.row
        if pane == left then
            selected = row.key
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
                collapse(true)
                EUI.OpenMarketItem(row.item)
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
    Button(pane, width - 80, 340, 38, "<", function() Display(pane, pane.offset - count) end)
    Button(pane, width - 40, 340, 38, ">", function() Display(pane, pane.offset + count) end)
    pane:EnableMouseWheel(true)
    pane:SetScript("OnMouseWheel", function(_, delta) Display(pane, pane.offset - delta * 3) end)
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
    Fill(window, .044, .049, .06, .98)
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
                if not window.folded and tab == "Dungeons" then Refresh() end
            end
        end
        sourceButton = Button(window, 376, 9, 228, "Load QuestieDB", function()
            if running then return end
            running = {}
            Load(running)
        end)
    end
    local close = Button(window, 698, 9, 30, "X", function() window:Hide() end)
    tabs = {}
    for i, name in ipairs({ "Dungeons", "Quests", "Rolls", "Wishlist" }) do
        tabs[name] = Button(window, 16 + (i - 1) * 111, 46, 108, name, function() Switch(name) end, true)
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
    local hint = Text(window, 11, 718, 16, 458)
    hint:SetTextColor(.71, .76, .79)
    hint:SetText(EllesmereUI.L("Click a reward or drop on the right to toggle its star.   |   Keep open to record kills and rolls."))
    local controls = { left, right, searchLabel, search, hint, sourceButton }
    for _, button in pairs(tabs) do controls[#controls + 1] = button end
    local fold = Button(window, 612, 9, 82, "Fold", function() collapse(not window.folded) end)
    collapse = function(folded)
        if window.folded == folded then return end
        window.folded = folded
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
        pending = nil
        if running then
            running = nil
            sourceButton.label:SetText(EllesmereUI.L("Resume QuestieDB"))
        end
        search:ClearFocus()
        search:SetText("")
    end)
    window:SetScript("OnEvent", function(_, event, ...)
        if event == "BOSS_KILL" then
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

local validTabs = { Dungeons="Dungeons", Quests="Quests", Rolls="Rolls", Wishlist="Wishlist" }
local function Open(name, want, instanceID)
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
        if C_LootHistory then
            window:RegisterEvent("LOOT_HISTORY_UPDATE_DROP")
            window:RegisterEvent("LOOT_HISTORY_UPDATE_ENCOUNTER")
        end
        ns.Sync()
        window:Show()
    end
    if window.folded then collapse(false) end
    Switch(name, instanceID)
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
    local names = { quests = "Quests", rolls = "Rolls", wishlist = "Wishlist" }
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
