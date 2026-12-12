if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local E = EllesmereUI
local view
if not E.IS_FOREVER then return end

local modes = { "solo", "party", "dungeon", "raid", "pvp" }
local modeNames = { EllesmereUI.L("Solo"), EllesmereUI.L("Party"), EllesmereUI.L("Dungeon"), EllesmereUI.L("Raid"), EllesmereUI.L("PvP") }
local devices = { EllesmereUI.L("Chords"), EllesmereUI.L("Classic"), EllesmereUI.L("Gamepad") }
local tabs = { EllesmereUI.L("Class"), EllesmereUI.L("Utility"), EllesmereUI.L("Supplies"),
    EllesmereUI.L("Professions"), EllesmereUI.L("Controls"), EllesmereUI.L("Talents"), EllesmereUI.L("Plugins") }
local links = {
    { "OpenTrainingPlanner", EllesmereUI.L("Training") },
    { "OpenNearbyService", EllesmereUI.L("Nearest trainer"), "TRAINER" },
    { "OpenMarket", EllesmereUI.L("Market") },
    { "OpenNearbyService", EllesmereUI.L("Nearest auctioneer"), "AUCTIONEER" },
    { "OpenQuestAtlas", EllesmereUI.L("Quest Atlas") },
    { "OpenTravelPlanner", EllesmereUI.L("Travel") },
    { "OpenDungeonJournal", EllesmereUI.L("Dungeon Journal") },
}
local panel, status, hint, footer, search, device
local trees, activities, pages, lines = {}, {}, {}, {}
local class, builds, draft, rows
local tab, offset, visible = 1, 0, 10

local function Copy(p)
    if p then return { tree = p.tree, mode = p.mode, device = p.device } end
end

local function Describe(p)
    if not p then return EllesmereUI.L("Off") end
    builds = builds or ns.Builds(class)
    local mode
    for i, key in ipairs(modes) do if key == p.mode then mode = modeNames[i] end end
    return E.L(builds[p.tree].name) .. " / " .. mode .. " / " .. devices[p.device]
end

local function Save(p, parent)
    local data = ns.Data(true)
    if not data or not (p or data.active) then return end
    local function Change()
        data.previous = data.active
        data.active = p
    end
    if parent and E._UndoDo then
        E._UndoDo(parent, EllesmereUI.L("Starter"), Describe(p), function() return data end, ns.Sync, Change)
    else
        Change()
    end
    if p then draft = Copy(p) end
    ns.Sync()
    if InCombatLockdown() then E.Print(EllesmereUI.L("Starter will update after combat.")) end
end

local function Stop(parent)
    Save(nil, parent)
end

local function Apply(profile, parent)
    if not profile then return E.Print(EllesmereUI.L("No previous Starter layout.")) end
    local p, data = Copy(profile), ns.Data()
    if data and data.active and Describe(data.active) == Describe(p) then return ns.Sync() end
    E:ShowConfirmPopup({
        title = EllesmereUI.L("Activate Starter dock?"),
        message = Describe(p) .. "\n" .. EllesmereUI.L("Use free keys for this character until /euistarter stop. Existing bars, bindings and talents stay intact."),
        confirmText = EllesmereUI.L("Activate"), cancelText = EllesmereUI.L("Cancel"),
        undoOwnStep = true, onConfirm = function() Save(p, parent) end,
    })
end

local function Undo(parent)
    local data = ns.Data()
    Apply(data and data.previous, parent)
end

local function Group(row)
    if row.native then return 5 end
    if row.profession then return 4 end
    if row.role == "Supplies" then return 3 end
    if row.kind == "macro" or row.role == "Racial" then return 2 end
    return 1
end

function ns.KeyLabel(row)
    if row.native then return row.key or EllesmereUI.L("Unbound") end
    if row.passive then return EllesmereUI.L("Passive") end
    if row.petLearned and not row.kind then return EllesmereUI.L("Add to pet bar") end
    if not row.kind then return row.role == "Supplies" and EllesmereUI.L("Missing") or EllesmereUI.L("Not learned") end
    if not row.key then return EllesmereUI.L("Click") end
    if ns.Conflict(row.key) then return EllesmereUI.Lf("%s (busy)", row.key) end
    return row.key
end

local function Selected(button, selected)
    button.text:SetText(selected and E.HexColor(E.GetAccentColor()) .. button.label .. "|r" or button.label)
    if not button.indicator and selected then
        local mark = button:CreateTexture(nil, "ARTWORK")
        mark:SetPoint("BOTTOMLEFT", 3, 1)
        mark:SetPoint("BOTTOMRIGHT", -3, 1)
        mark:SetHeight(2)
        button.indicator = mark
    end
    if selected then
        local r, g, b = E.GetAccentColor()
        button.indicator:SetColorTexture(r, g, b, .85)
    end
    if button.indicator then button.indicator:SetShown(selected) end
end

local function Draw()
    local data, build = ns.Data(), builds[draft.tree]
    status:SetText(EllesmereUI.Lf("Active dock    %s", Describe(data and data.active)))
    for i, b in ipairs(trees) do Selected(b, i == draft.tree) end
    for i, b in ipairs(activities) do Selected(b, modes[i] == draft.mode) end
    for i, b in ipairs(pages) do Selected(b, i == tab) end
    device.text:SetText(devices[draft.device])
    local filtered, query = {}, strlower(strtrim(search:GetText() or ""))
    local function Add(row)
        if query == "" or strlower(row.name):find(query, 1, true) then filtered[#filtered + 1] = row end
    end
    if tab == 6 then
        hint:SetText(E.L(build.role) .. "    " .. build.points .. "    " .. build.summary)
        for _, name in ipairs(build.talents) do Add({ name = name }) end
    elseif tab == 7 then
        hint:SetText(EllesmereUI.L("Open an enabled EllesmereUI plugin."))
        for _, link in ipairs(links) do
            if type(E[link[1]]) == "function" and (not link[3] or E.HasNearbyServices and E.HasNearbyServices()) then
                Add({ name = link[2], link = link })
            end
        end
    else
        if tab == 5 then
            hint:SetText(EllesmereUI.L("Current game controls. Edit these in Options > Keybindings."))
        elseif draft.device == 3 then
            hint:SetText(EllesmereUI.L("Gamepad uses Shift, Ctrl and Alt with face buttons and D-pad. Set modifier buttons in gamepad settings."))
        else
            hint:SetText(EllesmereUI.L("Preview only. Learned actions and usable supplies appear on the dock. Busy keys keep their existing action."))
        end
        for _, row in ipairs(rows) do if Group(row) == tab then Add(row) end end
    end
    offset = math.max(0, math.min(offset, #filtered - visible))
    for i, b in ipairs(lines) do
        local row = filtered[i + offset]
        b.row = row
        b:SetShown(row ~= nil)
        if row then
            local texture = row.spell and C_Spell.GetSpellTexture(row.spell) or row.item and C_Item.GetItemIconByID(row.item)
            b.icon:SetShown(texture ~= nil)
            if texture then b.icon:SetTexture(texture) end
            b.nameText:SetWidth(tab == 6 and 710 or 370)
            b.nameText:SetText(row.name)
            b.role:SetText(row.role and E.L(row.role) or "")
            b.key:SetText(row.link and EllesmereUI.L("Open") or row.role and ns.KeyLabel(row) or "")
        end
    end
    if E.UpdatePluginPager then
        E.UpdatePluginPager(panel.prevPage, panel.nextPage, offset, visible, #filtered)
    end
    footer:SetText(#filtered == 0 and EllesmereUI.L("No matches") or
        EllesmereUI.Lf("%d-%d of %d", offset + 1, math.min(offset + visible, #filtered), #filtered))
end

function ns.Redraw()
    if not panel or not panel:IsShown() then return end
    if InCombatLockdown() then return E.CombatQueue.Defer("EUIStarterPreview", ns.Redraw) end
    rows = ns.Preview(class, draft)
    Draw()
end

local function Text(parent, x, y, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if view then view:Font(fs, size) else E.ApplyModuleFont(fs, nil, size, "essentials") end
    fs:SetPoint("TOPLEFT", x, -y)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function Button(x, y, width, label, click)
    local b = CreateFrame("Button", nil, panel)
    b:SetSize(width, 26)
    b:SetPoint("TOPLEFT", x, -y)
    local _, _, fs = E.MakeStyledButton(b, label, 12, E.WB_COLOURS, click, true)
    b.text, b.label = fs, label
    return b
end

local function Scroll(n)
    offset = offset + n
    Draw()
end

local function Visit(b)
    local row = b.row
    if not row or InCombatLockdown() then return end
    if ns.CanTrain(row) and IsAltKeyDown() then
        panel:Hide()
        return E.OpenTrainingPlanner(row.name)
    end
    local link = row.link
    if not link then return end
    panel:Hide()
    if link[3] then E[link[1]](link[3]) else E[link[1]]() end
end

local function Build()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:Hide()
    panel:SetSize(790, 558)
    panel:SetScale(math.min(1, UIParent:GetWidth()/800, UIParent:GetHeight()/568))
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, d) Scroll(-d * 3) end)
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.025, .04, .05, .98)
    if E.SkinPluginWindow then
        E.SkinPluginWindow(panel, bg)
    else
        E.PP.CreateBorder(panel, .24, .26, .29, 1)
    end
    local title = Text(panel, 16, 16, 16)
    title:SetText(EllesmereUI.L("Starter"))
    if view then view:Accent(title) else title:SetTextColor(E.GetAccentColor()) end
    status = Text(panel, 173, 18, 12)
    status:SetWidth(394)
    Button(576, 10, 162, EllesmereUI.L("Reset dock position"), ns.ResetPosition)
    Button(744, 10, 30, "X", function() panel:Hide() end)
    for i, build in ipairs(builds) do
        trees[i] = Button(16 + (i-1)*155, 47, 150, E.L(build.name), function()
            draft.tree, offset = i, 0
            ns.Redraw()
        end)
    end
    local help = {
        EllesmereUI.L("Prioritize self-sufficiency and solo questing."),
        EllesmereUI.L("Group skills and shortcuts to target four party members."),
        EllesmereUI.L("Dungeon skills, four party targets and skull, cross and clear markers."),
        EllesmereUI.L("Raid skills and markers without individual party shortcuts."),
        EllesmereUI.L("PvP skills, target focus and nearest enemy player."),
    }
    for i, label in ipairs(modeNames) do
        activities[i] = Button(16 + (i-1)*93, 79, 88, label, function()
            draft.mode, offset = modes[i], 0
            ns.Redraw()
        end)
        activities[i]:HookScript("OnEnter", function(b) E.ShowWidgetTooltip(b, help[i]) end)
        activities[i]:HookScript("OnLeave", E.HideWidgetTooltip)
    end
    device = Button(496, 47, 136, devices[1], function()
        draft.device = draft.device % #devices + 1
        ns.Redraw()
    end)
    Button(638, 47, 136, EllesmereUI.L("Activate"), function() Apply(draft) end)
    Button(496, 79, 136, EllesmereUI.L("Restore previous"), Undo)
    Button(638, 79, 136, EllesmereUI.L("Stop dock"), Stop)
    for i, label in ipairs(tabs) do
        pages[i] = Button(16 + (i-1)*109, 118, 104, label, function()
            tab, offset = i, 0
            search:SetText("")
            Draw()
        end)
    end
    hint = Text(panel, 19, 156, 12)
    hint:SetWidth(750)
    hint:SetWordWrap(true)
    for i = 1, visible do
        local b = CreateFrame("Button", nil, panel)
        lines[i] = b
        b:SetPoint("TOPLEFT", 16, -192 - (i-1)*31)
        b:SetSize(758, 30)
        local bgRow = b:CreateTexture(nil, "BACKGROUND")
        bgRow:SetAllPoints()
        bgRow:SetColorTexture(1, 1, 1, i % 2 == 0 and .035 or .06)
        local highlight = b:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints()
        highlight:SetColorTexture(1, 1, 1, .1)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(23, 23)
        b.icon:SetPoint("LEFT", 7, 0)
        b.icon:SetTexCoord(.07, .93, .07, .93)
        b.nameText = Text(b, 38, 8, 13)
        b.role = Text(b, 420, 8, 12)
        b.key = Text(b, 550, 8, 12)
        b.role:SetWidth(124)
        b.key:SetWidth(200)
        b.key:SetTextColor(E.GetAccentColor())
        b:SetScript("OnClick", Visit)
        b:SetScript("OnEnter", function(self) ns.Tip(self, self.row) end)
        b:SetScript("OnLeave", ns.Leave)
    end
    Text(panel, 18, 521, 12):SetText(EllesmereUI.L("Search"))
    search = CreateFrame("EditBox", nil, panel)
    search:SetPoint("TOPLEFT", 94, -513)
    search:SetSize(295, 26)
    search:SetTextInsets(6, 6, 0, 0)
    if view then view:Font(search, 12) else search:SetFont(E.GetFontPath(), 12, "") end
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    E.PP.CreateBorder(search, .24, .26, .29, 1)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnTextChanged", function(_, user) if user then offset = 0; Draw() end end)
    footer = Text(panel, 510, 521, 12)
    panel.prevPage = Button(665, 513, 51, "<", function() Scroll(-visible) end)
    panel.nextPage = Button(722, 513, 51, ">", function() Scroll(visible) end)
    panel:SetScript("OnHide", function() search:ClearFocus(); E.HideWidgetTooltip() end)
    if view then view:Attach(panel) end
    E.RegisterEscapeClose(panel)
end

local function Preview()
    local p = view and view:Prefs() or {}
    local mode = "solo"
    for _, key in ipairs(modes) do if key == p.mode then mode = key end end
    return { tree = builds[p.tree] and p.tree or 1, mode = mode, device = devices[p.device] and p.device or 1 }
end

local function Open(preferred, usePreview)
    if panel and panel:IsShown() and not preferred then return panel:Hide() end
    if InCombatLockdown() then return E.Print(EllesmereUI.L("Open Starter after combat.")) end
    if not panel then
        builds = builds or ns.Builds(class)
        if not builds[1] then return end
        Build()
    end
    local data = ns.Data()
    draft = not usePreview and Copy(data and (data.active or data.previous)) or Preview()
    tab, offset = preferred or 1, 0
    panel:Show()
    search:SetText("")
    ns.Redraw()
end

function E.OpenStarter(controls)
    if InCombatLockdown() then return E.Print(EllesmereUI.L("Open Starter after combat.")) end
    if panel and panel:IsShown() then
        if controls then
            tab, offset = 5, 0
            search:SetText("")
            ns.Redraw()
        end
        return panel:Raise()
    end
    Open(controls and 5 or 1)
end

local function BuildPage(_, parent, y)
    local W = E.Widgets
    local _, h = W:SectionHeader(parent, "STARTER", y)
    y = y - h
    _, h = W:DualRow(parent, y,
        { type = "button", text = "Open Starter", noCapture = true, onClick = function() E.OpenStarter() end },
        { type = "button", text = "Stop dock", noCapture = true, onClick = function() Stop(parent) end })
    if view then
        local choices = {}
        for i, key in ipairs(modes) do choices[key] = modeNames[i] end
        y = y - h
        _, h = W:DualRow(parent, y,
            view:Option("dropdown", "mode", "Preview activity", { values=choices }),
            view:Option("dropdown", "device", "Preview controls", { values=devices }))
        y = y - h
        _, h = W:DualRow(parent, y,
            view:Option("dropdown", "tree", "Preview talent tree", { values=ns.TreeNames(class) }),
            { type="button", text="Preview layout", noCapture=true, onClick=function() Open(1, true) end })
        y = y - h
        _, h = W:DualRow(parent, y,
            { type="button", text="Restore previous layout", noCapture=true, onClick=function() Undo(parent) end },
            { type="button", text="Reset dock position", noCapture=true, onClick=function() ns.ResetPosition(parent) end })
        return view:Rows(parent, y - h)
    end
    return math.abs(y - h)
end

class = select(2, UnitClass("player"))
if E.NewPluginWindow then
    view = E.NewPluginWindow(addon, "Planner", "Starter", "Starter",
        { mode="solo", device=1, tree=1 }, nil, nil, function(key, v)
            if key == "tree" or key == "device" then return v == 1 or v == 2 or v == 3 end
            if key ~= "mode" then return true end
            for _, mode in ipairs(modes) do if v == mode then return true end end
            return false
        end)
end

E.RegisterPlugin(addon, {
    label = "Starter",
    modules = { {
        key = "Planner", title = "Starter layout", pages = { "Starter" }, buildPage = BuildPage,
        description = "Preview talent paths and reversible action layouts with /euistarter.",
    } },
})
SLASH_ELLESMEREUISTARTER1 = "/euistarter"
SlashCmdList.ELLESMEREUISTARTER = function(msg)
    if msg == "options" then E.OpenPlugin(addon)
    elseif msg == "stop" then Stop()
    elseif msg == "reset" then ns.ResetPosition()
    elseif msg == "undo" then Undo()
    elseif msg == "build" then Open(6)
    else Open() end
end
