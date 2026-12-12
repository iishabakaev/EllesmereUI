if EUI_CLIENT_BLOCKED then return end
local addon = ...
local EUI = EllesmereUI
local view
local function Prefs() return view and view:Prefs() or EllesmereUIDB end
if not (EUI and EUI.IS_FOREVER and EUI.RegisterPlugin and EUI.CharData) then return end

local events = CreateFrame("Frame")
local panel, live, recipes, atTrainer, queued, tipOwner
local GENERAL, TRADE, PET = Enum.TrainerType.General, Enum.TrainerType.Tradeskills, Enum.TrainerType.Pet

local function Enabled()
    return Prefs() and Prefs().trainingVisits or false
end

local function Data()
    local data = EUI.CharData("trainingPlanner", true)
    if not data then return end
    local locale = GetLocale()
    if not data[locale] then data[locale] = { skills = {}, skipped = {} } end
    return data[locale]
end

local function TrainerSpell(index, name)
    if not (C_TooltipInfo and C_TooltipInfo.GetTrainerService) then return end
    local tip = C_TooltipInfo.GetTrainerService(index)
    if tip and not EUI.IsSecret(tip.type) and tip.type == Enum.TooltipDataType.Spell and not EUI.IsSecret(tip.id)
       and tip.id and C_Spell.GetSpellName(tip.id) == name then
        return tip.id
    end
end

-- A trainer interaction gives us the player's location, not the NPC's spawn.
local function RememberVisit(data, source)
    if not EUI.PlanTravelRoute then return end
    local map = C_Map.GetBestMapForUnit("player")
    if issecretvalue(map) or not map then return end
    local p = C_Map.GetPlayerMapPosition(map, "player")
    if issecretvalue(p) or not p or issecretvalue(p.x) or issecretvalue(p.y) then return end
    if not p.x or not p.y or p.x < 0 or p.x > 1 or p.y < 0 or p.y > 1 or (p.x == 0 and p.y == 0) then return end
    data.visits = data.visits or {}
    data.visits[source] = { map = map, x = p.x, y = p.y }
end

local function Visit(data, skill)
    return EUI.PlanTravelRoute and skill and not skill.recipe and data and data.visits and data.visits[skill.source]
end

local function Capture()
    if not atTrainer or InCombatLockdown() then return end
    local data = Data()
    if not data then return end
    local kind = C_Trainer.GetTrainerType()
    local npc = EUI.PlainString(UnitName("npc"))
    local zone = EUI.PlainString(GetZoneText())
    local source = (npc or EllesmereUI.L("Trainer")) .. " - " .. (zone or "")
    if npc and zone then RememberVisit(data, source) end
    live = {}
    for i = 1, GetNumTrainerServices() do
        local name, state, icon, level, rank = GetTrainerServiceInfo(i)
        if name and (state == "available" or state == "unavailable" or state == "used") then
            local skill, need, met = GetTrainerServiceSkillReq(i)
            local key = table.concat({ kind, name, rank or "", skill or "", need or 0, level or 0 }, "\031")
            local req = {}
            if skill and not met then req[1] = skill .. " " .. (need or "") end
            for n = 1, GetTrainerServiceNumAbilityReq(i) do
                local ability, known = GetTrainerServiceAbilityReq(i, n)
                if ability and not known then req[#req + 1] = ability end
            end
            local previous = data.skills[key]
            local spell = previous and previous.spell
            if not spell then spell = TrainerSpell(i, name) end
            data.skills[key] = {
                spell = spell,
                key = key, kind = kind, name = name, rank = rank, icon = icon,
                level = level or 0, cost = GetTrainerServiceCost(i),
                state = state, source = source, req = table.concat(req, ", "),
            }
            live[key] = i
        end
    end
end

-- Read only on request. Recipe visibility and source text come from the open profession.
local function Recipes()
    local api = C_TradeSkillUI
    if not (ProfessionsFrame and ProfessionsFrame:IsShown() and api and api.GetRecipeInfo) then return end
    if (api.IsTradeSkillLinked and api.IsTradeSkillLinked()) or
       (api.IsTradeSkillGuild and api.IsTradeSkillGuild()) then return end
    local getIDs = api.GetAllRecipeIDs or api.GetFilteredRecipeIDs
    if not getIDs then return end
    local result = {}
    for _, id in ipairs(getIDs() or {}) do
        local info = api.GetRecipeInfo(id)
        if info and info.name then
            local source = not info.learned and api.GetRecipeSourceText and api.GetRecipeSourceText(id)
            local key = "recipe:" .. id
            result[key] = {
                key = key, name = info.name, icon = info.icon, recipe = id, level = 0,
                source = source or "", state = info.learned and "used" or "recipe",
            }
        end
    end
    return result
end

local function Level()
    local level = UnitLevel("player")
    return not EUI.IsSecret(level) and level or 0
end

local function UpdateKnown()
    if InCombatLockdown() then return end
    local data = Data()
    if not data then return end
    for _, s in pairs(data.skills) do
        if s.spell and s.kind == GENERAL and s.state ~= "used" and C_SpellBook.IsSpellKnown(s.spell) then
            s.state = "used"
        end
    end
end

local function Status(s, skipped, level)
    if s.state == "used" then return 6 end
    if skipped[s.key] then return 5 end
    if s.recipe then return 1 end
    if s.state == "available" then return 1 end
    if s.kind ~= PET and s.level > level then return 3 end
    if s.kind == GENERAL and s.level > 1 and s.req == "" then return 2 end
    return 4
end

local function Price(cost, pet)
    if cost == nil then return EllesmereUI.L("Unknown cost") end
    if pet then return TRAINING_POINTS_ABBREV:format(tostring(cost)) end
    return C_CurrencyInfo.GetCoinTextureString(cost)
end

local function Total(cost, missing, points)
    local text = Price(cost)
    if points and points > 0 then text = text .. "   " .. Price(points, true) end
    if missing > 0 then
        local note = EllesmereUI.Lf("%d unknown", missing)
        if cost == 0 and (not points or points == 0) then return note end
        return text .. " + " .. note
    end
    return text
end

local function HideTip()
    if not tipOwner then return end
    EUI.HideWidgetTooltip()
    if GameTooltip:IsOwned(tipOwner) then GameTooltip:Hide() end
    tipOwner = nil
end

local function ShowTip(row)
    local s = row.skill
    if not s then return end
    tipOwner = row
    local index = live and live[s.key]
    local cost = not s.recipe and Price(s.cost, s.kind == PET)
    local tip = Visit(Data(), s) and EllesmereUI.L("Alt-click to route to your last visit (approximate).")
    if index and not InCombatLockdown() then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetTrainerService(index)
    elseif s.recipe or s.spell then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(s.recipe or s.spell)
    else
        local details = s.name .. " " .. (s.rank or "") .. "\n" .. s.source
        if s.req ~= "" then details = details .. "\n" .. REQUIRES_LABEL .. " " .. s.req end
        if tip then details = details .. "\n" .. tip end
        EUI.ShowWidgetTooltip(row, details, { footer = cost })
        return
    end
    if s.source ~= "" then GameTooltip:AddLine(s.source, .7, .85, .95, true) end
    if s.req and s.req ~= "" then GameTooltip:AddLine(s.req, 1, .5, .3, true) end
    if cost then GameTooltip:AddLine(cost, 1, 1, 1) end
    if tip then GameTooltip:AddLine(tip, EUI.GetAccentColor()) end
    GameTooltip:Show()
end

local function Sort(a, b)
    if a.order ~= b.order then return a.order < b.order end
    if a.skill.level ~= b.skill.level then return a.skill.level < b.skill.level end
    return a.skill.key < b.skill.key
end

local function Paint()
    local p = panel
    HideTip()
    local maxPage = math.max(1, math.ceil(#p.list / #p.rows))
    p.page = math.max(1, math.min(p.page, maxPage))
    p.pages:SetText(p.page .. " / " .. maxPage)
    for i, row in ipairs(p.rows) do
        local item = p.list[(p.page - 1) * #p.rows + i]
        local s = item and item.skill
        row.skill = s
        row:SetShown(s ~= nil)
        if s then
            row.icon:SetTexture(s.icon or 134400)
            row.level:SetText(s.level > 1 and s.level or "")
            row.title:SetText(s.name .. " " .. (s.rank or ""))
            row.detail:SetText(s.req and s.req ~= "" and s.req or s.source)
            row.status:SetText(s.recipe and item.order == 1 and EllesmereUI.L("Unlearned") or p.labels[item.order])
            if item.order == 1 then
                row.status:SetTextColor(EUI.GetAccentColor())
            else
                row.status:SetTextColor(.77, .77, .77)
            end
            row.price:SetText(not s.recipe and s.state ~= "used" and Price(s.cost, s.kind == PET) or "")
        end
    end
end

local function Refresh()
    local p = panel
    if not p or not p:IsShown() then return end
    local data = Data()
    if not data then return end
    local query, level = strlower(p.search:GetText()), Level()
    local copper, points, count, missing = 0, 0, 0, 0
    local nextLevel, nextCost, nextMissing
    local estimates, estimatedCost, estimateMissing = 0, 0, 0
    local skills = data.skills
    if p.tab == "recipes" then skills = recipes or {} end
    wipe(p.list)
    for _, s in pairs(skills) do
        local match = p.tab == "all" or p.tab == s.kind or s.recipe or
            (p.tab == "here" and live and live[s.key])
        if match and (query == "" or strlower(s.name .. " " .. (s.rank or "") .. " " ..
            s.source .. " " .. (s.req or "")):find(query, 1, true)) then
            local order = Status(s, data.skipped, level)
            p.list[#p.list + 1] = { order = order, skill = s }
            if order == 1 and not s.recipe then
                count = count + 1
                if s.cost == nil then missing = missing + 1
                elseif s.kind == PET then points = points + s.cost
                else copper = copper + s.cost end
            elseif order == 2 then
                estimates = estimates + 1
                if s.cost then estimatedCost = estimatedCost + s.cost else estimateMissing = estimateMissing + 1 end
            elseif order == 3 then
                if not nextLevel or s.level < nextLevel then nextLevel, nextCost, nextMissing = s.level, 0, 0 end
                if s.level == nextLevel then
                    if s.cost then nextCost = nextCost + s.cost else nextMissing = nextMissing + 1 end
                end
            end
        end
    end
    table.sort(p.list, Sort)
    p.estimate:SetText(estimates > 0 and EllesmereUI.Lf("Check now (%d)   Estimated cost %s", estimates, Total(estimatedCost, estimateMissing)) or "")
    if p.tab == "recipes" then
        p.summary:SetText(EllesmereUI.L("Open your profession, then click Recipes to refresh."))
    elseif #p.list == 0 then
        p.summary:SetText(EllesmereUI.L("Visit a trainer with all filters checked, or clear your search."))
    else
        local total = EllesmereUI.L("Available") .. " (" .. count .. ")   " .. Total(copper, missing, points)
        if nextLevel then total = total .. "    " .. EllesmereUI.Lf("Level %d", nextLevel) .. "   " .. Total(nextCost, nextMissing) end
        p.summary:SetText(total)
    end
    Paint()
end

local function ToggleSkip(row, button)
    local s, data = row.skill, Data()
    if button == "LeftButton" then
        local p = Visit(data, s)
        if p and IsAltKeyDown() then
            panel:Hide()
            EUI.PlanTravelRoute(p.map, p.x, p.y, EllesmereUI.Lf("Last visit: %s", s.source))
        end
        return
    end
    if button ~= "RightButton" or not data or not s or s.state == "used" then return end
    local skip, all = not data.skipped[s.key], IsControlKeyDown()
    local function Change()
        if all and not s.recipe then
            for key, other in pairs(data.skills) do
                if other.name == s.name and other.kind == s.kind then
                    data.skipped[key] = skip or nil
                end
            end
        else
            data.skipped[s.key] = skip or nil
        end
    end
    if EUI._UndoDo then
        EUI._UndoDo(panel, EllesmereUI.L("Training"), s.name, function() return data.skipped end, Refresh, Change)
    else
        Change()
    end
    Refresh()
end

local function Text(parent, x, y, width, size, align)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if view then view:Font(fs, size) else EUI.ApplyModuleFont(fs, nil, size) end
    fs:SetPoint("TOPLEFT", x, -y)
    fs:SetWidth(width)
    fs:SetWordWrap(false)
    fs:SetJustifyH(align or "LEFT")
    return fs
end

local function Button(label, x, y, w, click)
    local b = CreateFrame("Button", nil, panel)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(w, 25)
    local _, _, title = EUI.MakeStyledButton(b, label, 12, EUI.WB_COLOURS, click, true)
    return title
end

local function SelectTab(key)
    panel.tab, panel.page = key, 1
    recipes = key == "recipes" and Recipes() or nil
    local accent = EUI.HexColor(EUI.GetAccentColor())
    for tab, label in pairs(panel.tabs) do
        label:SetText(key == tab and accent .. label.caption .. "|r" or label.caption)
    end
    Refresh()
end

local function Tab(key, label, x, width)
    local title = Button(label, x, 48, width, function() SelectTab(key) end)
    title.caption = EUI.L(label)
    panel.tabs[key] = title
end

local function WatchPlayer(visible)
    if visible then events:RegisterEvent("SPELLS_CHANGED") else events:UnregisterEvent("SPELLS_CHANGED") end
    if visible or (Enabled() and Prefs().trainingReminder) then
        events:RegisterEvent("PLAYER_LEVEL_UP")
    else
        events:UnregisterEvent("PLAYER_LEVEL_UP")
    end
end

local function Build()
    local p = CreateFrame("Frame", nil, UIParent)
    panel = p
    p:Hide()
    p:SetSize(572, 521)
    p:SetPoint("CENTER", UIParent, "CENTER", 160, 0)
    p:SetClampedToScreen(true)
    p:SetFrameStrata("DIALOG")
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", p.StopMovingOrSizing)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, d) p.page = p.page - d; Paint() end)
    p:SetScript("OnHide", function()
        WatchPlayer(false)
        HideTip()
        p.search:ClearFocus()
        p.search:SetText("")
        recipes = nil
        wipe(p.list)
        for _, row in ipairs(p.rows) do row.skill = nil end
    end)
    if view then view:Attach(p) end
    EUI.RegisterEscapeClose(p)
    local bg = p:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.045, .052, .063, .98)
    EUI.PP.CreateBorder(p, 1, 1, 1, .24)
    local title = Text(p, 14, 14, 98, 17)
    title:SetText(EllesmereUI.L("Training"))
    if view then view:Accent(title) else title:SetTextColor(EUI.GetAccentColor()) end
    if EUI.HasNearbyServices and EUI.HasNearbyServices() then
        Button("Find trainer", 118, 10, 112, function() EUI.OpenNearbyService("TRAINER") end)
    end
    Text(p, 235, 16, 65, 12, "RIGHT"):SetText(EllesmereUI.L("Search"))
    local search = CreateFrame("EditBox", nil, p)
    p.search = search
    search:SetSize(201, 25)
    search:SetPoint("TOPLEFT", 308, -10)
    search:SetAutoFocus(false)
    if view then view:Font(search, 13) else search:SetFont(EUI.GetFontPath(), 13, "") end
    search:SetTextInsets(6, 6, 0, 0)
    search:SetMaxLetters(60)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    search:SetScript("OnTextChanged", function() p.page = 1; Refresh() end)
    EUI.PP.CreateBorder(search, 1, 1, 1, .25)
    Button("X", 530, 10, 28, function() p:Hide() end)
    p.list, p.rows, p.tabs = {}, {}, {}
    p.labels = { EllesmereUI.L("Available"), EllesmereUI.L("Check now"), EllesmereUI.L("Upcoming"),
        EllesmereUI.L("Requires"), EllesmereUI.L("Skipped"), EllesmereUI.L("Known") }
    Tab("all", "All", 14, 49)
    Tab("here", "Here", 68, 61)
    Tab(GENERAL, "General", 134, 97)
    Tab(TRADE, "Professions", 236, 119)
    Tab(PET, "Pet", 360, 66)
    Tab("recipes", "Recipes", 431, 127)
    p.summary = Text(p, 14, 77, 544, 13)
    p.estimate = Text(p, 14, 94, 544, 12)
    for i = 1, 9 do
        local row = CreateFrame("Button", nil, p)
        p.rows[i] = row
        row:SetPoint("TOPLEFT", 14, -112 - (i - 1) * 38)
        row:SetSize(544, 37)
        local fill = row:CreateTexture(nil, "BACKGROUND")
        fill:SetAllPoints()
        fill:SetColorTexture(1, 1, 1, .04)
        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, .08)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(29, 29)
        row.icon:SetPoint("LEFT", 4, 0)
        row.icon:SetTexCoord(.07, .93, .07, .93)
        row.level = Text(row, 34, 11, 33, 13, "CENTER")
        row.title = Text(row, 69, 4, 251, 13)
        row.detail = Text(row, 69, 20, 251, 11)
        row.detail:SetTextColor(.65, .68, .71)
        row.status = Text(row, 322, 11, 97, 12)
        row.price = Text(row, 420, 11, 118, 12, "RIGHT")
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", ToggleSkip)
        row:SetScript("OnEnter", ShowTip)
        row:SetScript("OnLeave", HideTip)
    end
    Text(p, 14, 464, 544, 12):SetText(EllesmereUI.L("Last seen prices and requirements. Right-click to skip or restore. Ctrl for all ranks."))
    Text(p, 14, 492, 393, 11):SetText(EllesmereUI.L("Skipped skills still count for the separate Train All button."))
    Button("<", 416, 484, 32, function() p.page = p.page - 1; Paint() end)
    p.pages = Text(p, 450, 490, 74, 12, "CENTER")
    Button(">", 526, 484, 32, function() p.page = p.page + 1; Paint() end)
end

local function Open(query)
    if not Enabled() then EUI.OpenPlugin(addon); return end
    if not panel then Build() end
    UpdateKnown()
    if not view then
        panel:SetScale(math.min(1, UIParent:GetWidth() / 592, UIParent:GetHeight() / 541))
    elseif panel:IsShown() then
        view:Update()
    end
    WatchPlayer(true)
    panel.search:SetText(type(query) == "string" and query or "")
    panel:Show()
    SelectTab("all")
end

function EUI.OpenTrainingPlanner(query)
    if not panel or not panel:IsShown() or query then Open(query) end
    if panel and panel:IsShown() then panel:Raise() end
end

local function Remind(level)
    local data = Data()
    if not data or not level then return end
    local total, count, missing = 0, 0, 0
    for key, s in pairs(data.skills) do
        if s.kind == GENERAL and s.level == level and s.req == "" and not data.skipped[key] and s.state ~= "used" then
            count = count + 1
            if s.cost then total = total + s.cost else missing = missing + 1 end
        end
    end
    if count > 0 then
        EUI.Print(EllesmereUI.L("Training") .. "  " ..
            EllesmereUI.Lf("Skills to check at your trainer: %d", count) .. "  " .. Total(total, missing) .. "  /euitrain")
    end
end

local function RefreshPlayer()
    if not panel or not panel:IsShown() then return end
    if InCombatLockdown() then
        EUI.CombatQueue.Defer("EUITrainingPlayer", RefreshPlayer)
        return
    end
    UpdateKnown()
    Refresh()
end

local capturePending, reminderLevel
local function Scan()
    queued = nil
    if capturePending and atTrainer then Capture() end
    capturePending = nil
    RefreshPlayer()
    if reminderLevel and Enabled() and Prefs().trainingReminder then
        if not panel or not panel:IsShown() then UpdateKnown() end
        Remind(reminderLevel)
    end
    reminderLevel = nil
end

local function OnEvent(_, event, arg)
    if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if arg ~= Enum.PlayerInteractionType.Trainer then return end
        event = event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "TRAINER_SHOW" or "TRAINER_CLOSED"
    end
    if event == "TRAINER_CLOSED" then
        if not atTrainer then return end
        live, atTrainer, capturePending = nil, nil, nil
        Refresh()
        return
    elseif event == "PLAYER_LEVEL_UP" then
        if Prefs().trainingReminder then reminderLevel = tonumber(arg) end
    elseif event ~= "SPELLS_CHANGED" then
        if event == "TRAINER_SHOW" then atTrainer = true end
        if not atTrainer then return end
        live, capturePending = nil, true
    end
    if not queued then
        queued = true
        C_Timer.After(0, Scan)
    end
end

local function Apply()
    events:UnregisterAllEvents()
    if not Enabled() then
        if panel then panel:Hide() end
        live, atTrainer, capturePending, reminderLevel = nil, nil, nil, nil
        return
    end
    events:SetScript("OnEvent", OnEvent)
    events:RegisterEvent("TRAINER_SHOW")
    events:RegisterEvent("TRAINER_UPDATE")
    events:RegisterEvent("TRAINER_SERVICE_INFO_NAME_UPDATE")
    events:RegisterEvent("TRAINER_CLOSED")
    events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
    events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
    WatchPlayer(panel and panel:IsShown())
    if ClassTrainerFrame and ClassTrainerFrame:IsShown() then
        atTrainer = true
        Capture()
    end
end

local function BuildPage(_, parent, y)
    local W = EUI.Widgets
    local _, h = W:SectionHeader(parent, "TRAINING", y)
    y = y - h
    _, h = W:DualRow(parent, y,
        { type = "toggle", text = "Remember trainer visits",
          tooltip = "Visit trainers with all filters checked. Open /euitrain to review skills and prices.",
          getValue = Enabled,
          setValue = function(v) Prefs().trainingVisits = v; Apply(); EUI:RefreshPage() end },
        { type = "toggle", text = "Level-up reminder",
          tooltip = "Report saved general trainer skills that match your new level.",
          disabled = function() return not Enabled() end,
          getValue = function() return Prefs() and Prefs().trainingReminder or false end,
          setValue = function(v) Prefs().trainingReminder = v; Apply() end })
    y = y - h
    _, h = W:DualRow(parent, y,
        { type = "button", text = "Open planner", onClick = Open, disabled = function() return not Enabled() end },
        { type = "label", text = "/euitrain" })
    if view then
        return view:Rows(parent, y - h)
    end
    return math.abs(y - h)
end

if EUI.NewPluginWindow then
    view = EUI.NewPluginWindow(addon, "Planner", "Training", "Training",
        { trainingVisits=false, trainingReminder=false }, Apply, function(p)
        p.trainingVisits = EllesmereUIDB and EllesmereUIDB.trainingVisits == true or false
        p.trainingReminder = EllesmereUIDB and EllesmereUIDB.trainingReminder == true or false
    end)
end

EUI.RegisterPlugin(addon, {
    label = "Training",
    modules = { {
        key = "Planner", title = "Planner", pages = { "Training" }, buildPage = BuildPage,
        description = "Review trainer visits and profession recipes with /euitrain.",
    } },
})
SLASH_ELLESMEREUITRAINING1 = "/euitrain"
SlashCmdList.ELLESMEREUITRAINING = function(msg)
    if msg == "options" then EUI.OpenPlugin(addon) else Open() end
end
if Enabled() then Apply() end
