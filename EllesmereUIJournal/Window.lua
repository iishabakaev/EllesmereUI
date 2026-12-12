if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
if not ns.List then return end
local EUI = EllesmereUI
local window, tab, selected, left, right, search, tabs, collapse
local count = 12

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
    label:SetFont(EUI.GetFontPath(), size, "")
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    return label
end

local function Button(parent, x, y, width, title, action)
    local f = CreateFrame("Button", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(width, 26)
    f.bg = Fill(f, .15, .16, .18, .8)
    f.label = Text(f, 12, width - 16, 8, 1)
    f.label:SetText(title)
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

local function Display(pane, offset)
    local rows = pane.data
    offset = math.max(0, math.min(offset, #rows - count))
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
    pane.status:SetText(#rows == 0 and "No entries" or
        ("%d - %d  /  %d"):format(offset + 1, math.min(offset + count, #rows), #rows))
end

local empty = {
    Dungeons = "Search dungeons or bosses.",
    Quests = "No matching dungeon or raid quests in your log.",
    Rolls = "No matching group rolls in loot history.",
    Wishlist = "Click a drop or reward to add it. Or type /euijournal want 12345.",
}

local function Refresh(reset)
    local find = search:GetText():lower()
    local rows, current = {}, nil
    for _, row in ipairs(ns.List(tab)) do
        local text = row.search or (row.name .. " " .. (row.link or ""))
        if find == "" or text:lower():find(find, 1, true) then
            rows[#rows + 1] = row
            if row.key == selected then current = row end
        end
    end
    current = current or rows[1]
    if not current or current.key ~= selected then reset = true end
    selected = current and current.key
    left.data = rows
    right.data = current and ns.Details(tab, current) or { { text = empty[tab] } }
    Display(left, left.offset)
    Display(right, reset and 0 or right.offset)
end

local function Switch(name)
    tab, selected = name, nil
    left.offset = 0
    if name == "Dungeons" then
        local id = select(8, GetInstanceInfo())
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
    elseif row.pin then
        EUI.ShowWidgetTooltip(f, row.text .. "\nClick to print a map link.")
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
            ns.Pin(row.pin)
        elseif row.item then
            ns.Toggle(row.item, row.link)
            Refresh()
        end
    end
    for i = 1, count do
        local f = Button(pane, 0, (i - 1) * 28, width, "", Click)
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
    table.insert(UISpecialFrames, "EUIJournalWindow")
    Fill(window, .044, .049, .06, .98)
    local title = Text(window, 16, 330, 16, 10)
    title:SetText("Dungeon Journal")
    title:SetTextColor(EUI.GetAccentColor())
    local sourceButton
    if GetLibQuestieDB then
        local running
        local function Load(button)
            if not window:IsShown() then
                running = false
                button.label:SetText("Resume QuestieDB")
                return
            end
            local text, pending = ns.IndexSources()
            button.label:SetText(text)
            if pending then
                C_Timer.After(0, function() Load(button) end)
            else
                button:Disable()
                Refresh()
            end
        end
        sourceButton = Button(window, 432, 9, 198, "Load QuestieDB", function(self)
            if running then return end
            running = true
            Load(self)
        end)
    end
    local close = Button(window, 698, 9, 30, "X", function() window:Hide() end)
    tabs = {}
    for i, name in ipairs({ "Dungeons", "Quests", "Rolls", "Wishlist" }) do
        tabs[name] = Button(window, 16 + (i - 1) * 111, 46, 108, name, function() Switch(name) end)
    end
    local searchLabel = Text(window, 12, 57, 471, 47)
    searchLabel:SetText("Search")
    search = CreateFrame("EditBox", nil, window)
    search:SetSize(200, 26)
    search:SetPoint("TOPRIGHT", -16, -46)
    search:SetFont(EUI.GetFontPath(), 13, "")
    search:SetAutoFocus(false)
    search:SetTextInsets(7, 7, 0, 0)
    search:SetMaxLetters(80)
    Fill(search, .12, .13, .15, 1)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    search:SetScript("OnTextChanged", function(_, user)
        if user then left.offset = 0; Refresh(true) end
    end)
    left, right = Pane(16, 268), Pane(296, 432)
    local hint = Text(window, 11, 718, 16, 458)
    hint:SetTextColor(.71, .76, .79)
    hint:SetText("Click a reward or drop on the right to toggle its star.   |   Keep open to record kills and rolls.")
    local controls = { left, right, searchLabel, search, hint, sourceButton }
    for _, button in pairs(tabs) do controls[#controls + 1] = button end
    local fold = Button(window, 638, 9, 56, "Fold", function() collapse(not window.folded) end)
    collapse = function(folded)
        if window.folded == folded then return end
        window.folded = folded
        search:ClearFocus()
        local width = folded and 290 or 744
        window:SetSize(width, folded and 44 or 490)
        for _, control in ipairs(controls) do control:SetShown(not folded) end
        fold:ClearAllPoints()
        fold:SetPoint("TOPLEFT", width - 106, -9)
        close:ClearAllPoints()
        close:SetPoint("TOPLEFT", width - 46, -9)
        fold.label:SetText(folded and "Open" or "Fold")
        title:SetText(folded and "Journal tracking" or "Dungeon Journal")
        if not folded and tab then Refresh() end
    end
    window:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        search:ClearFocus()
    end)
    window:SetScript("OnEvent", function(_, event, ...)
        if event == "BOSS_KILL" then
            ns.Kill(...)
        elseif event == "QUEST_LOG_UPDATE" then
            if tab ~= "Quests" then return end
        else
            ns.Sync(...)
            if tab == "Quests" then return end
        end
        if not window.folded then Refresh() end
    end)
end

local function Open(name, want)
    if not window then Build() end
    ns.List("Dungeons")
    if want then
        local link = select(2, C_Item.GetItemInfo(want)) or ("|Hitem:%d|h[Item %d]|h"):format(want, want)
        ns.Toggle(want, link)
    end
    if not window:IsShown() then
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
    Switch(name)
end

SLASH_EUIJOURNAL1 = "/euijournal"
SlashCmdList.EUIJOURNAL = function(msg)
    local want = tonumber(msg:match("^want%s+(%d+)$"))
    if want and want > 0 and want < 2147483648 then Open("Wishlist", want); return end
    if msg == "" and window and window:IsShown() then window:Hide(); return end
    local names = { quests = "Quests", rolls = "Rolls", wishlist = "Wishlist" }
    Open(names[msg:lower()] or "Dungeons")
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
            return math.abs(y - h)
        end,
    } },
})
