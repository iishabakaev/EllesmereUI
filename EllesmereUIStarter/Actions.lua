if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
local E = EllesmereUI
if not E.IS_FOREVER then return end

-- All three layouts preserve a slot when a spell is missing or a key is busy.
local pad = { "PAD1", "PAD2", "PAD3", "PAD4", "PADDLEFT", "PADDUP", "PADDRIGHT", "PADDDOWN" }
local keyboard = { "1", "2", "3", "4", "Q", "E", "R", "F", "BUTTON4", "BUTTON5", "G", "T" }
local layers = {
    { "CTRL-ALT-", "CTRL-SHIFT-", "ALT-SHIFT-" },
    { "", "SHIFT-", "ALT-" },
    { "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-" },
}
local function Key(index, device)
    local keys = device == 3 and pad or keyboard
    local prefix = layers[device][math.ceil(index / #keys)]
    if prefix then return prefix .. keys[(index - 1) % #keys + 1] end
end

local function AddSpell(rows, action, known, key)
    local id, name, _, passive = ns.ResolveSpell(action, known)
    local row = { name = name or C_Spell.GetSpellName(action.id) or action.label,
        role = action.role, spell = id or action.id, key = key, passive = passive or action.passive,
        profession = action.profession, pet = action.pet }
    if id and action.pet then
        row.petLearned = true
        rows.petSpells = rows.petSpells or {}
        rows.petSpells[id] = row
    elseif id and not row.passive then
        row.kind, row.value = "spell", id
    end
    rows[#rows + 1] = row
end

-- Pet stance and autocast changes can fire without moving any abilities.
function ns.UpdatePetSlots(rows)
    if not rows.petSpells then return end
    for i = 1, NUM_PET_ACTION_SLOTS do
        local spell = select(7, GetPetActionInfo(i))
        local row = not issecretvalue(spell) and rows.petSpells[spell]
        if row and not row.slot then row.slot = i end
    end
    local changed
    for _, row in pairs(rows.petSpells) do
        if row.value ~= row.slot then changed = true end
        row.kind, row.value, row.slot = row.slot and "pet", row.slot, nil
    end
    return changed
end

local focus = {
    WARRIOR = { 6552, 72, 12809 }, PALADIN = { 853, 20066 }, HUNTER = { 19503, 5116, 1513 },
    ROGUE = { 1766, 2094, 6770 }, PRIEST = { 15487, 9484, 605 }, SHAMAN = { 8042, 8056 },
    MAGE = { 2139, 118 }, WARLOCK = { 19244, 5782, 710 }, DRUID = { 5211, 339, 2637 },
}

local function Tools(rows, class, profile, known)
    local nextKey = 25
    local function Macro(label, text, glyph, shortcut)
        local key
        if shortcut then
            key = Key(nextKey, profile.device)
            nextKey = nextKey + 1
        end
        rows[#rows + 1] = { name = E.L(label), role = "Utility", key = key, kind = "macro", value = text, glyph = glyph }
    end
    Macro("Follow target", "/follow", "Follow", true)
    Macro("Sit / stand", "/sit", "Sit", true)
    Macro("Assist target", "/assist", "Assist", true)
    Macro("Focus target", "/focus", "Focus", true)
    Macro("Previous target", "/targetlasttarget", "Last", true)
    Macro("Stop casting", "/stopcasting", "Stop", true)
    Macro("Target self", "/target [@player]", "Self")
    Macro("Clear focus", "/clearfocus", "Clear")
    Macro("Dismount", "/dismount", "Off")
    for _, id in ipairs(focus[class] or {}) do
        local learned, name = ns.ResolveSpell({ id = id, pet = id == 19244 }, known)
        if learned then
            Macro(EllesmereUI.Lf("Focus: %s", name), "/cast [@focus,harm,nodead] " .. name, "F")
            rows[#rows].spell = learned
        end
    end
    if profile.mode == "party" or profile.mode == "dungeon" then
        for i = 1, 4 do
            Macro(EllesmereUI.Lf("Party member %d", i), "/target [@party" .. i .. ",exists]", "P" .. i)
        end
    end
    if profile.mode == "raid" or profile.mode == "dungeon" then
        Macro("Mark skull", "/tm 8", "Skull")
        Macro("Mark cross", "/tm 7", "Cross")
        Macro("Clear marker", "/tm 0", "None")
    end
    if profile.mode == "pvp" then
        Macro("Target focus", "/target [@focus,exists]", "Focus")
        Macro("Nearest enemy player", "/targetenemyplayer", "Enemy")
    end
    if class == "HUNTER" or class == "WARLOCK" then
        Macro("Pet attack", "/petattack", "Attack")
        Macro("Pet follow", "/petfollow", "Heel")
        Macro("Pet stay", "/petstay", "Stay")
        Macro("Pet passive", "/petpassive", "Calm")
    end
end

function ns.Supplies(rows, profile)
    local function Item(label, ids, index)
        local row = { role = "Supplies", name = E.L(label), key = index and Key(index, profile.device) }
        for _, id in ipairs(ids) do
            local count = C_Item.GetItemCount(id)
            if not issecretvalue(count) and count and count > 0 then
                local _, _, _, _, level = C_Item.GetItemInfo(id)
                if not level then
                    rows.waiting = rows.waiting or {}
                    rows.waiting[id] = true
                end
                local player = UnitLevel("player")
                if not issecretvalue(player) and level and player and level <= player then
                    row.item, row.kind, row.value = id, "item", "item:" .. id
                    row.name = C_Item.GetItemNameByID(id) or row.name
                    break
                end
            end
        end
        rows[#rows + 1] = row
    end
    Item("Healing potion", {13446, 3928, 1710, 929, 858, 118}, 31)
    Item("Mana potion", {13444, 13443, 6149, 3827, 3385, 2455}, 32)
    Item("Food", {8076, 8952, 8932, 8075, 4599, 3771, 1487, 3770, 1114, 2287, 1113, 5349, 117}, 33)
    Item("Drink", {8079, 8766, 8078, 1645, 8077, 1708, 3772, 1205, 2136, 1179, 2288, 5350, 159}, 34)
    Item("Hearthstone", {6948})
end

-- Existing Blizzard controls are references. Do not steal keys from movement or menus.
local function Reference(rows)
    local controls = {
        "TOGGLEPINGLISTENER", "INTERACTTARGET", "TOGGLEAUTORUN", "JUMP", "TARGETNEARESTENEMY",
        "TARGETPREVIOUSENEMY", "NAMEPLATES", "TOGGLEBACKPACK", "OPENALLBAGS",
        "TOGGLECHARACTER0", "TOGGLEWORLDMAP", "TOGGLEQUESTLOG", "TOGGLESPELLBOOK",
        "TOGGLETALENTS", "TOGGLEPROFESSIONBOOK", "TOGGLECOLLECTIONSMOUNTJOURNAL", "TOGGLEGUILDTAB", "TOGGLESOCIAL",
        "DISMOUNT", "FOLLOWTARGET", "SITORSTAND", "FOCUSTARGET",
    }
    for _, action in ipairs(controls) do
        rows[#rows + 1] = { name = _G["BINDING_NAME_" .. action] or action, role = "Controls",
            native = action, key = GetBindingKey(action) }
    end
end

function ns.Rows(class, profile)
    local known, rows = ns.KnownSpells(), {}
    for i, action in ipairs(ns.ClassActions(class, profile.tree, profile.mode)) do
        AddSpell(rows, action, known, i <= 24 and Key(i, profile.device) or nil)
    end
    for _, id in ipairs({ 20580, 20554, 20572, 33697, 33702, 7744, 20549, 1259718, 20594, 20589, 1259705, 1259686 }) do
        local action = { id = id, label = "Racial", role = "Racial" }
        if ns.ResolveSpell(action, known) then AddSpell(rows, action, known) end
    end
    ns.UpdatePetSlots(rows)
    Tools(rows, class, profile, known)
    rows.supplyStart = #rows + 1
    ns.Supplies(rows, profile)
    for _, action in ipairs(ns.ProfessionActions()) do
        if action.role ~= "Rogue" or class == "ROGUE" then AddSpell(rows, action, known) end
    end
    Reference(rows)
    return rows
end
