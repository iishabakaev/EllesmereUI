if EUI_CLIENT_BLOCKED then return end
local _, M = ...
local E = EllesmereUI
if not E.IS_FOREVER then return end

-- Leave the bottom right corner free for Forever Essentials' vendor badge.
local enabled, hooked, badge, watcher
local function Update()
    if not enabled then return end
    if badge then badge:Hide() end
    if watcher then watcher:UnregisterAllEvents() end
    local rewards = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    if not rewards or not rewards:IsShown() or not rewards.RewardButtons or InCombatLockdown() then return end
    local best, largest, missing
    for _, button in ipairs(rewards.RewardButtons) do
        if button:IsShown() and button.type == "choice" and button.objectType == "item" then
            local index = button:GetID()
            local link, usable
            if QuestInfoFrame.questLog then
                link = GetQuestLogItemLink("choice", index)
                usable = select(5, GetQuestLogChoiceInfo(index))
            else
                link = GetQuestItemLink("choice", index)
                usable = select(5, GetQuestItemInfo("choice", index))
            end
            if usable and link then
                local gain = E.MarketBagGain(link)
                if gain and (not largest or gain > largest) then best, largest = button, gain end
            elseif not link then missing = true end
        end
    end
    if missing then
        if not watcher then
            watcher = CreateFrame("Frame")
            watcher:SetScript("OnEvent", Update)
        end
        watcher:RegisterEvent("GET_ITEM_INFO_RECEIVED")
        return
    end
    if not best then return end
    if not badge then
        badge = CreateFrame("Frame", nil, best)
        badge:SetSize(16, 16)
        local arrow = badge:CreateTexture(nil, "OVERLAY")
        arrow:SetAllPoints()
        arrow:SetAtlas("bags-greenarrow")
    end
    badge:SetParent(best)
    badge:ClearAllPoints()
    badge:SetPoint("TOPLEFT", best, "TOPLEFT", -2, 2)
    badge:Show()
end

function M.SyncReward()
    enabled = M.Settings().rewardUpgrade == true
    if not enabled then
        if badge then badge:Hide() end
        if watcher then watcher:UnregisterAllEvents() end
        return
    end
    if not hooked then
        hooked = true
        hooksecurefunc("QuestInfo_Display", Update)
        hooksecurefunc("QuestInfo_ShowRewards", Update)
    end
    Update()
end
