if EUI_CLIENT_BLOCKED then return end
local E = EllesmereUI
if not E.IS_FOREVER or E.ItemScores then return end

-- Relative stat points for vanilla talent trees, not a damage simulation.
local cached, names
function E.ItemScoreTrees()
    if names then return names end
    local _, class = UnitClass("player")
    names = ({
        WARRIOR = { "Arms", "Fury", "Protection" },
        PALADIN = { "Holy", "Protection", "Retribution" },
        HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
        ROGUE = { "Assassination", "Combat", "Subtlety" },
        PRIEST = { "Discipline", "Holy", "Shadow" },
        SHAMAN = { "Elemental", "Enhancement", "Restoration" },
        MAGE = { "Arcane", "Fire", "Frost" },
        WARLOCK = { "Affliction", "Demonology", "Destruction" },
        DRUID = { "Balance", "Feral", "Restoration" },
    })[class]
    return names
end

function E.ItemScores()
    if cached then return cached end
    local trees = E.ItemScoreTrees()
    if not trees then return end
    local _, class = UnitClass("player")
    -- Str, Agi, Sta, Int, Spirit, AP, ranged AP, spell power, healing, armor, DPS.
    local weights = ({
        WARRIOR = {{1,.6,.35,0,0,.5,0,0,0,.01,4},{1,.8,.25,0,0,.5,0,0,0,.01,5},{.5,.7,1,0,0,.2,0,0,0,.05,1}},
        PALADIN = {{0,0,.4,1,.6,0,0,.8,1,.01,0},{.5,.5,1,.4,0,.2,0,.5,0,.05,1},{1,.6,.4,.3,0,.5,0,.3,0,.01,4}},
        HUNTER = {{.1,1,.5,.5,.1,.4,.5,0,0,0,4},{0,1,.3,.4,.1,.5,.5,0,0,0,5},{.5,1,.6,.3,.1,.5,.3,0,0,0,3}},
        ROGUE = {{.6,1,.35,0,0,.6,0,0,0,0,4},{.7,1,.25,0,0,.7,0,0,0,0,5},{.6,1,.7,0,0,.6,0,0,0,0,3}},
        PRIEST = {{0,0,.5,1,.8,0,0,.7,.8,0,0},{0,0,.3,.8,1,0,0,.8,1,0,0},{0,0,.5,1,.5,0,0,1,0,0,0}},
        SHAMAN = {{0,0,.4,1,.4,0,0,1,0,0,0},{1,.7,.5,.4,.1,.5,0,.25,0,0,4},{0,0,.3,1,.7,0,0,.8,1,0,0}},
        MAGE = {{0,0,.3,1,.7,0,0,.9,0,0,0},{0,0,.3,.8,.25,0,0,1,0,0,0},{0,0,.45,.85,.35,0,0,1,0,0,0}},
        WARLOCK = {{0,0,.7,.8,.4,0,0,1,0,0,0},{0,0,1,.8,.3,0,0,.8,0,0,0},{0,0,.6,1,.25,0,0,1,0,0,0}},
        DRUID = {{0,0,.4,1,.6,0,0,1,0,0,0},{1,.9,.7,.1,0,.5,0,0,0,.02,0},{0,0,.3,.85,1,0,0,.8,1,0,0}},
    })[class]
    local keys = { "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT",
        "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPIRIT_SHORT", "ITEM_MOD_ATTACK_POWER_SHORT",
        "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT",
        "RESISTANCE0_NAME", "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" }
    local function Score(stats, w, slot)
        local score = 0
        for i, key in ipairs(keys) do
            local value = stats[key]
            if issecretvalue(value) then return end
            if i == 8 and not value then
                value = stats.ITEM_MOD_SPELL_DAMAGE_DONE_SHORT
                if issecretvalue(value) then return end
            end
            if value and (i ~= 11 or class ~= "HUNTER" or slot == 18) then score = score + value * w[i] end
        end
        return score
    end
    cached = { trees = trees, weights = weights, Score = Score }
    return cached
end
