if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local E = EllesmereUI
if not E.IS_FOREVER then return end
local lifecycle = E.Lite.NewAddon(addon)
local events = CreateFrame("Frame")
local dock, title, owner, buttons
local showing, pending, writing, bindingSig, full, petChanged, bagChanged
local attrs = { spell = "spell", pet = "action", macro = "macrotext", item = "item" }

function ns.Data(create)
    return E.CharData("starter", create)
end

function ns.Conflict(key)
    local base = GetBindingAction(key)
    if base and base ~= "" then return base end
    local active = GetBindingAction(key, true)
    if active and active ~= "" and not active:match("^CLICK EUIStarterAction%d+:") then return active end
end

function ns.CanTrain(row)
    return E.OpenTrainingPlanner and row.spell and not row.kind and not row.pet and not row.passive
end

function ns.Tip(button, row)
    local key = row.role and ns.KeyLabel(row)
    if key and row.kind and row.key and E.ActionBarBindingLabel then
        local label = E.ActionBarBindingLabel(ns.Conflict(row.key))
        if label then key = key .. "\n" .. label end
    end
    if row.spell or row.item then
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        if row.spell then GameTooltip:SetSpellByID(row.spell) else GameTooltip:SetItemByID(row.item) end
        if row.kind == "macro" then GameTooltip:AddLine(row.name, E.GetAccentColor()) end
        if key then GameTooltip:AddLine(key, E.GetAccentColor()) end
        if ns.CanTrain(row) then
            GameTooltip:AddLine(EllesmereUI.L("Alt-click to search saved trainer visits."), E.GetAccentColor())
        end
        GameTooltip:Show()
    else
        local text = row.name
        if row.kind == "macro" then text = text .. "\n" .. row.value end
        if key then text = text .. "\n" .. key end
        E.ShowWidgetTooltip(button, text)
    end
end

function ns.Leave(button)
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    E.HideWidgetTooltip()
end

local moving
local function Anchor()
    if not dock then return end
    if InCombatLockdown() then return E.CombatQueue.Defer("EUIStarterAnchor", Anchor) end
    local data = ns.Data()
    local pos = data and data.position
    dock:ClearAllPoints()
    if pos then dock:SetPoint(pos.point, UIParent, pos.relative, pos.x, pos.y)
    else dock:SetPoint("TOP", UIParent, "TOP", 0, -70) end
end

local function SavePosition(pos, parent)
    local data = ns.Data()
    if not data or not (pos or data.position) then return end
    local function Change() data.position = pos end
    if parent and E._UndoDo then
        local label = pos and EllesmereUI.L("Move dock") or EllesmereUI.L("Reset dock position")
        E._UndoDo(parent, EllesmereUI.L("Starter"), label, function() return data end, Anchor, Change)
    else
        Change()
    end
end

local function StopDrag()
    if not moving then return end
    if InCombatLockdown() then return E.CombatQueue.Defer("EUIStarterDrag", StopDrag) end
    moving = nil
    dock:StopMovingOrSizing()
    local point, _, relative, x, y = dock:GetPoint(1)
    if point then SavePosition({ point = point, relative = relative, x = x, y = y }) end
end

function ns.ResetPosition(parent)
    if InCombatLockdown() then
        E.Print(EllesmereUI.L("Starter will update after combat."))
        return E.CombatQueue.Defer("EUIStarterReset", function() ns.ResetPosition(parent) end)
    end
    StopDrag()
    SavePosition(nil, parent)
    Anchor()
end

local function Build()
    owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
    buttons = {}
    dock = CreateFrame("Frame", nil, UIParent)
    dock:SetMovable(true)
    dock:SetClampedToScreen(true)
    dock:EnableMouse(true)
    dock:RegisterForDrag("LeftButton")
    dock:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then
            moving = true
            self:StartMoving()
        end
    end)
    dock:SetScript("OnDragStop", StopDrag)
    local bg = dock:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.025, .04, .05, .96)
    if E.SkinPluginWindow then
        E.SkinPluginWindow(dock, bg, 26)
    else
        E.PP.CreateBorder(dock, .24, .26, .29, 1)
    end
    title = dock:CreateFontString(nil, "OVERLAY")
    E.ApplyModuleFont(title, nil, 12, "essentials")
    title:SetPoint("TOPLEFT", 9, -8)
    title:SetTextColor(E.GetAccentColor())
    if not (E.NewPluginWindow and E.RegisterUnlockElements) then return end
    E:RegisterUnlockElements({ E.MakeUnlockElement({
        key = addon .. "_Dock", label = EllesmereUI.L("Starter dock"), group = "Starter", order = 2,
        getFrame = function() return dock end,
        getSize = function() return dock:GetSize() end,
        isHidden = function() return not dock:IsShown() end,
        savePos = function(_, a, b, x, y) SavePosition({ point=a, relative=b, x=x, y=y }) end,
        loadPos = function()
            local data = ns.Data()
            local p = data and data.position
            if p then return { point=p.point, relPoint=p.relative, x=p.x, y=p.y } end
        end,
        clearPos = function() SavePosition(nil) end,
        applyPos = Anchor, noInitHook = true, noSpecLayout = true,
        noAnchorTo = true, noAnchorTarget = true,
        elementOptions = { module = E.GetPluginModuleKey(addon, "Planner"), page = "Starter" },
    }) }, addon)
end

local function Hover(self)
    ns.Tip(self, self.row)
end

local function Make(index)
    local b = CreateFrame("Button", "EUIStarterAction" .. index, dock, "SecureActionButtonTemplate")
    buttons[index] = b
    b:SetSize(43, 35)
    b:SetPoint("TOPLEFT", 7 + ((index - 1) % 12) * 46, -29 - math.floor((index - 1) / 12) * 38)
    b:RegisterForClicks("AnyDown", "AnyUp")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.15, .20, .22, 1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(.07, .93, .15, .85)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.cd:SetDrawEdge(false)
    b.cd:SetHideCountdownNumbers(true)
    b.key = b:CreateFontString(nil, "OVERLAY")
    E.ApplyModuleFont(b.key, nil, 10, "essentials")
    b.key:SetPoint("TOPRIGHT", -1, -1)
    b.key:SetShadowOffset(1, -1)
    b.key:SetShadowColor(0, 0, 0, 1)
    b.glyph = b:CreateFontString(nil, "OVERLAY")
    E.ApplyModuleFont(b.glyph, nil, 10, "essentials")
    b.glyph:SetPoint("BOTTOM", 0, 5)
    b.glyph:SetWidth(43)
    b.glyph:SetWordWrap(false)
    local light = b:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, .2)
    b:SetScript("OnEnter", Hover)
    b:SetScript("OnLeave", ns.Leave)
    return b
end

-- The secure handler owns only this plugin's temporary keys. Never save a
-- Blizzard binding set or edit an action slot. Key names come from presets.
local BIND = [[
    self:ClearBindings()
    for i = 1, self:GetAttribute("total") do
        local key = self:GetAttribute("key" .. i)
        if key then self:SetBindingClick(false, key, "EUIStarterAction" .. i, "LeftButton") end
    end
]]

-- Cosmetic only. Cooldown events must never rebuild the secure buttons.
local cooldownPending, allSpells, items
local dirtySpells = {}
local function Cooldowns(force)
    cooldownPending = nil
    if not showing then return end
    for _, b in ipairs(buttons) do
        local row = b.row
        if not row then break end
        if row.spell and (force or allSpells or dirtySpells[row.spell]) then
            local duration = C_Spell.GetSpellCooldownDuration(row.spell)
            if duration then b.cd:SetCooldownFromDurationObject(duration) else b.cd:Clear() end
        elseif row.item and (force or items) then
            CooldownFrame_Set(b.cd, C_Item.GetItemCooldown(row.item))
        end
    end
    wipe(dirtySpells)
    allSpells, items = nil, nil
end

local function Paint()
    local n, assigned, sig = 0, 0, {}
    for _, row in ipairs(showing) do
        if row.kind then
            n = n + 1
            local b = buttons[n] or Make(n)
            if b.actionKind ~= row.kind or b.actionValue ~= row.value then
                if b.actionKind then b:SetAttribute(attrs[b.actionKind], nil) end
                b:SetAttribute("type", row.kind)
                b:SetAttribute(attrs[row.kind], row.value)
                b.actionKind, b.actionValue = row.kind, row.value
            end
            b.row = row
            if not row.spell and not row.item then b.cd:Clear() end
            local texture = row.spell and C_Spell.GetSpellTexture(row.spell) or row.item and C_Item.GetItemIconByID(row.item)
            b.icon:SetTexture(texture)
            b.glyph:SetText(row.glyph and E.L(row.glyph) or "")
            local key = row.key
            if key and ns.Conflict(key) then key = nil end
            if key then
                sig[#sig + 1] = n .. ":" .. key
                assigned = assigned + 1
            end
            owner:SetAttribute("key" .. n, key)
            local short = key and key:gsub("SHIFT%-", "S"):gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("BUTTON", "M"):gsub("PAD", "P")
            b.key:SetText(short or "")
            b:Show()
        end
    end
    for i = n + 1, #buttons do
        local b = buttons[i]
        b:SetAttribute("type", nil)
        if b.actionKind then b:SetAttribute(attrs[b.actionKind], nil) end
        b.row, b.actionKind, b.actionValue = nil, nil, nil
        b:Hide()
    end
    local signature = table.concat(sig, "|")
    if signature ~= bindingSig then
        bindingSig, writing = signature, true
        owner:SetAttribute("total", n)
        owner:Execute(BIND)
        writing = nil
    end
    local height = 35 + 38 * math.ceil(n / 12)
    dock:SetSize(563, height)
    dock:SetScale(math.min(1, UIParent:GetWidth() / 580, UIParent:GetHeight() / (height + 30)))
    title:SetText(EllesmereUI.Lf("Starter    %d actions    %d free keys assigned    /euistarter stop", n, assigned))
    dock:Show()
    Cooldowns(true)
end

local waiting
local function WatchItems(ids)
    local previous = waiting
    waiting = ids
    if waiting then
        events:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        for id in pairs(waiting) do
            if not (previous and previous[id]) then C_Item.RequestLoadItemDataByID(id) end
        end
    elseif previous then
        events:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
    end
end

local function Refresh()
    pending = nil
    if InCombatLockdown() then
        return E.CombatQueue.Defer("EUIStarterDock", Refresh)
    end
    local db = ns.Data()
    if not db or not db.active then
        events:UnregisterAllEvents()
        if owner and showing then
            StopDrag()
            bindingSig, showing = nil, nil
            owner:Execute([[self:ClearBindings()]])
            dock:Hide()
        end
    else
        local restore = not showing
        if not dock then Build() end
        local changed = full or not showing
        if changed then
            showing = ns.Rows(select(2, UnitClass("player")), db.active)
            WatchItems(showing.waiting)
        elseif petChanged then
            changed = ns.UpdatePetSlots(showing)
        end
        if bagChanged and not full then
            local items = {}
            ns.Supplies(items, db.active)
            WatchItems(items.waiting)
            for i, row in ipairs(items) do
                local index = showing.supplyStart + i - 1
                if showing[index].item ~= row.item then
                    showing[index], changed = row, true
                end
            end
        end
        full, petChanged, bagChanged = nil, nil, nil
        if not changed then return end
        Paint()
        if restore then Anchor() end
    end
    if ns.Redraw then ns.Redraw() end
end

events:SetScript("OnEvent", function(_, event, id, second)
    if writing then return end
    if event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
        if event == "BAG_UPDATE_COOLDOWN" then
            items = true
        elseif issecretvalue(id) or issecretvalue(second) or not id then
            allSpells = true
        else
            dirtySpells[id] = true
            if second then dirtySpells[second] = true end
        end
        if not cooldownPending then
            cooldownPending = true
            RunNextFrame(Cooldowns)
        end
        return
    end
    if event == "ITEM_DATA_LOAD_RESULT" then
        if not waiting or not waiting[id] then return end
        if not second then
            waiting[id] = nil
            if not next(waiting) then WatchItems(nil) end
            return
        end
        bagChanged = true
    elseif event == "BAG_UPDATE_DELAYED" then bagChanged = true
    elseif event == "PET_BAR_UPDATE" then petChanged = true
    else full = true end
    if pending then return end
    pending = true
    RunNextFrame(Refresh)
end)

function ns.Sync()
    local db = ns.Data()
    events:UnregisterAllEvents()
    waiting = nil
    if db and db.active then
        events:RegisterEvent("SPELLS_CHANGED")
        events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
        events:RegisterEvent("BAG_UPDATE_COOLDOWN")
        events:RegisterEvent("UPDATE_BINDINGS")
        events:RegisterEvent("BAG_UPDATE_DELAYED")
        events:RegisterEvent("PLAYER_LEVEL_UP")
        local _, class = UnitClass("player")
        if class == "HUNTER" or class == "WARLOCK" then
            events:RegisterUnitEvent("UNIT_PET", "player")
            events:RegisterEvent("PET_BAR_UPDATE")
        end
    end
    full = true
    Refresh()
end

function lifecycle:OnEnable()
    local db = ns.Data()
    if db and db.active then ns.Sync() end
end

function ns.Preview(class, profile)
    local db = ns.Data()
    local active = db and db.active
    if showing and active and active.tree == profile.tree and active.mode == profile.mode and active.device == profile.device then
        return showing
    end
    return ns.Rows(class, profile)
end
