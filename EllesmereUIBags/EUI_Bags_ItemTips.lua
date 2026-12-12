if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local E = EllesmereUI
if not E.IS_FOREVER then return end

local function MakeComparison()
    local scores = E.ItemScores and E.ItemScores()
    if not scores then return end
    local trees, weights, Score = scores.trees, scores.weights, scores.Score
    local slots = {
        INVTYPE_HEAD=1, INVTYPE_NECK=2, INVTYPE_SHOULDER=3, INVTYPE_CHEST=5, INVTYPE_ROBE=5,
        INVTYPE_WAIST=6, INVTYPE_LEGS=7, INVTYPE_FEET=8, INVTYPE_WRIST=9, INVTYPE_HAND=10,
        INVTYPE_FINGER=11, INVTYPE_TRINKET=13, INVTYPE_CLOAK=15, INVTYPE_WEAPON=16, INVTYPE_2HWEAPON=16,
        INVTYPE_WEAPONMAINHAND=16, INVTYPE_WEAPONOFFHAND=17, INVTYPE_HOLDABLE=17, INVTYPE_SHIELD=17,
        INVTYPE_RANGED=18, INVTYPE_RANGEDRIGHT=18, INVTYPE_THROWN=18, INVTYPE_RELIC=18,
    }
    local function Equipped(slot)
        local link = GetInventoryItemLink("player", slot)
        if issecretvalue(link) then return end
        if not link then return {} end
        return C_Item.GetItemStats(link)
    end
    return function(tip, link)
        local loc = select(4, C_Item.GetItemInfoInstant(link))
        local slot = slots[loc]
        if not slot or ns._bagsInternals.BagsItemUnusable(nil, nil, link) then return end
        local stats, base = C_Item.GetItemStats(link), Equipped(slot)
        if not stats or not base then return end
        local other, both
        if slot == 11 or slot == 13 then
            other = Equipped(slot + 1)
            if not other then return end
        elseif slot == 16 or slot == 17 then
            local main = GetInventoryItemLink("player", 16)
            if issecretvalue(main) then return end
            if main and select(4, C_Item.GetItemInfoInstant(main)) == "INVTYPE_2HWEAPON" and loc ~= "INVTYPE_2HWEAPON" then return end
            if loc == "INVTYPE_2HWEAPON" then
                other, both = Equipped(17), true
                if not other then return end
            end
        end
        local shown
        for i, w in ipairs(weights) do
            local score, old = Score(stats, w, slot), Score(base, w, slot)
            if other then
                local second = Score(other, w, slot)
                if not old or not second then return end
                old = both and old + second or math.min(old, second)
            end
            if score and old and (score > 0 or old > 0) then
                if not shown then
                    tip:AddLine(EllesmereUI.L("Estimated stat points vs equipped"), E.GetAccentColor())
                    shown = true
                end
                local diff = score - old
                local change = old > 0 and ("%+.1f%%"):format(100 * diff / old) or "-"
                local line = ("%.1f > %.1f  (%+.1f / %s)"):format(old, score, diff, change)
                tip:AddDoubleLine(E.L(trees[i]), line, 1, 1, 1, diff > 0 and .3 or 1, diff < 0 and .4 or 1, .5)
            end
        end
    end
end

local function QuestItems()
    local db = E._WorldData and E._WorldData.Questie(addon)
    if not db and not E._WorldData and GetLibQuestieDB then db = GetLibQuestieDB(6, addon) end
    local items = {}
    local function Add(id, quest, title)
        if not id or not quest then return end
        items[id] = items[id] or {}
        items[id][quest] = title
    end
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local q = C_QuestLog.GetInfo(i)
        if q and not q.isHeader and q.questID then
            local link = GetQuestLogSpecialItemInfo(i)
            if link then Add(C_Item.GetItemInfoInstant(link), q.questID, q.title) end
            local targets = db and db.Quest.objectives(q.questID)
            if targets and targets[3] then
                for _, item in ipairs(targets[3]) do
                    Add(type(item) == "table" and item[1] or item, q.questID, q.title)
                end
            end
        end
    end
    return items
end

local function ShowQuests(tip, bag, slot, matches)
    local q = C_Container.GetContainerItemQuestInfo(bag, slot)
    local id = q and q.questID
    if id then
        local title = C_QuestLog.GetTitleForQuestID(id) or ("#" .. id)
        tip:AddLine(q.isActive and EllesmereUI.Lf("Quest: %s", title) or EllesmereUI.Lf("Starts quest: %s", title), 1, .82, 0)
    end
    if matches then
        for quest, title in pairs(matches) do
            if quest ~= id then tip:AddLine(EllesmereUI.Lf("Quest: %s", title), 1, .82, 0) end
        end
    end
    return id or matches or (q and q.isQuestItem)
end

local function ShowValue(tip, item, keep)
    local vendor = select(11, C_Item.GetItemInfo(item.hyperlink))
    if issecretvalue(vendor) or not vendor then return end
    local coin = C_CurrencyInfo.GetCoinTextureString
    if vendor > 0 and not item.hasNoValue then
        tip:AddLine(EllesmereUI.Lf("Vendor per item: %s", coin(vendor)), 1, 1, 1)
    else vendor = 0 end
    if item.isBound then return end
    local price, when, visible
    if E.MarketBagQuote then price, when, visible = E.MarketBagQuote(item.itemID) end
    local essentials = E._ModuleNS and E._ModuleNS.EllesmereUIForeverEssentials
    if not price and essentials and essentials.AuctionPrice then
        price = essentials.AuctionPrice(item.hyperlink)
        when, visible = essentials.PRICE_SOURCES[essentials.PriceSource()], false
    end
    if not price or price <= 0 then
        if not keep then tip:AddLine(EllesmereUI.L("No auction quote available"), .7, .7, .7) end
        return
    end
    if not visible then tip:AddLine(EllesmereUI.Lf("Market per item (%s): %s", when, coin(price)), E.GetAccentColor()) end
    if keep then return end
    if price > vendor then
        tip:AddLine(EllesmereUI.L("Higher price before fees: Auction House"), E.GetAccentColor())
    else
        tip:AddLine(EllesmereUI.L("Sell to a vendor"), E.GetAccentColor())
    end
end

-- Only the player's own open profession has reliable recipe data.
local function IndexRecipes(bySkill, owned)
    local api = C_TradeSkillUI
    if not api or not api.GetBaseProfessionInfo or not api.GetRecipeSchematic
        or (api.IsDataSourceChanging and api.IsDataSourceChanging())
        or (api.IsTradeSkillLinked and api.IsTradeSkillLinked())
        or (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
        or (api.IsNPCCrafting and api.IsNPCCrafting()) then return end
    local prof = api.GetBaseProfessionInfo()
    local skill = prof and prof.professionID
    local getIDs = api.GetAllRecipeIDs or api.GetFilteredRecipeIDs
    if not owned[skill] or not getIDs then return end
    local ids = getIDs()
    if not ids or #ids == 0 then return end
    local index = api.GetAllRecipeIDs and {} or bySkill[skill] or {}
    bySkill[skill] = index
    local cursor = 0
    local function Batch()
        if bySkill[skill] ~= index or not owned[skill] or InCombatLockdown() then return end
        local current = api.GetBaseProfessionInfo()
        if not current or current.professionID ~= skill then return end
        for i = cursor + 1, math.min(cursor + 20, #ids) do
            local id = ids[i]
            local recipe = api.GetRecipeInfo(id)
            local data = recipe and recipe.learned and api.GetRecipeSchematic(id, false)
            if data and data.reagentSlotSchematics then
                for _, slot in ipairs(data.reagentSlotSchematics) do
                    for _, reagent in ipairs(slot.reagents or {}) do
                        local item = reagent.itemID
                        if item then
                            local entry = index[item] or { count = 0, name = recipe.name }
                            if not entry[id] then entry[id], entry.count = true, entry.count + 1 end
                            index[item] = entry
                        end
                    end
                end
            end
            cursor = i
        end
        if cursor < #ids then C_Timer.After(0, Batch) end
    end
    Batch()
    return true
end

local function Enable()
    local frame = CreateFrame("Frame")
    local active, compare, quests, recipes, owned, pending
    local function Skills()
        wipe(owned)
        for _, index in pairs({ GetProfessions() }) do
            local name, _, _, _, _, _, skill = GetProfessionInfo(index)
            if skill then owned[skill] = name end
        end
        for skill in pairs(recipes) do if not owned[skill] then recipes[skill] = nil end end
    end
    frame:SetScript("OnEvent", function(_, event)
        if event == "QUEST_LOG_UPDATE" then quests = nil
        elseif event == "SKILL_LINES_CHANGED" then Skills()
        elseif event == "TRADE_SKILL_SHOW" or event == "NEW_RECIPE_LEARNED" then pending = true
        elseif event == "TRADE_SKILL_LIST_UPDATE" and pending and not InCombatLockdown() then
            pending = not IndexRecipes(recipes, owned)
        end
    end)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data)
        if not active or tip ~= GameTooltip or tip:IsForbidden() or InCombatLockdown() then return end
        if issecretvalue(data) or not data or issecretvalue(data.id) or not data.id then return end
        local info = tip:GetPrimaryTooltipInfo()
        if not info or issecretvalue(info.getterName) or info.getterName ~= "GetBagItem" then return end
        local args = info.getterArgs
        if issecretvalue(args) or not args or issecretvalue(args[1]) or issecretvalue(args[2]) then return end
        local bag, slot = args[1], args[2]
        if not bag or not slot then return end
        local item = C_Container.GetContainerItemInfo(bag, slot)
        if not item or issecretvalue(item.itemID) or item.itemID ~= data.id or issecretvalue(item.hyperlink) or not item.hyperlink then return end
        local keep
        if active.bagQuestTips then
            quests = quests or QuestItems()
            keep = ShowQuests(tip, bag, slot, quests[data.id])
        end
        if active.bagSpecTips and compare then compare(tip, item.hyperlink) end
        if recipes then
            for skill, index in pairs(recipes) do
                local entry = index[data.id]
                if entry and owned[skill] then
                    keep = true
                    tip:AddLine(EllesmereUI.Lf("%s: %d learned recipes (%s)", owned[skill], entry.count, entry.name), E.GetAccentColor())
                end
            end
        end
        if active.bagValueTips and not issecretvalue(item.isBound) and not issecretvalue(item.hasNoValue) then
            if not active.bagQuestTips then
                local q = C_Container.GetContainerItemQuestInfo(bag, slot)
                keep = keep or (q and (q.isQuestItem or q.questID))
            end
            ShowValue(tip, item, keep)
        end
    end)
    return function(p)
        active, quests = p, nil
        frame:UnregisterAllEvents()
        if p and p.bagQuestTips then frame:RegisterEvent("QUEST_LOG_UPDATE") end
        if p and p.bagSpecTips then compare = compare or MakeComparison() end
        if p and p.bagProfessionTips then
            recipes, owned, pending = recipes or {}, owned or {}, true
            Skills()
            frame:RegisterEvent("SKILL_LINES_CHANGED")
            frame:RegisterEvent("TRADE_SKILL_SHOW")
            frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
            frame:RegisterEvent("NEW_RECIPE_LEARNED")
        elseif recipes then
            wipe(recipes)
            recipes, owned, pending = nil, nil, nil
        end
    end
end

local sync
function ns.SyncItemTips()
    local p = ns._bagsInternals.BP()
    if p.bagQuestTips or p.bagSpecTips or p.bagValueTips or p.bagProfessionTips then
        sync = sync or Enable()
        sync(p)
    elseif sync then sync(nil) end
end
