if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
if not EllesmereUI.IS_FOREVER then return end

-- Base ranks only. ResolveSpell supplies the actual learned rank and name.
function ns.ProfessionActions()
    local actions = {}
    local function add(id, label, role, skill, alternate)
        actions[#actions + 1] = {
            id = id, label = label, role = role, profession = true,
            skill = skill, alternate = alternate,
        }
    end
    add(2259, "Alchemy", "Craft")
    add(2018, "Blacksmithing", "Craft")
    add(7411, "Enchanting", "Craft")
    add(13262, "Disenchant", "Enchanting")
    add(4036, "Engineering", "Craft")
    add(2108, "Leatherworking", "Craft")
    add(3908, "Tailoring", "Craft")
    add(2366, "Herbalism", "Gather", 182, 2944)
    add(2383, "Find Herbs", "Herbalism")
    add(2575, "Mining", "Gather", 186, 2946)
    add(2580, "Find Minerals", "Mining")
    add(2656, "Smelting", "Mining")
    add(8613, "Skinning", "Gather", 393, 2947)
    add(2550, "Cooking", "Secondary")
    add(818, "Basic Campfire", "Cooking")
    add(3273, "First Aid", "Secondary")
    add(7620, "Fishing", "Secondary")
    add(43308, "Find Fish", "Fishing")
    add(2842, "Poisons", "Rogue")
    add(1804, "Pick Lock", "Rogue")
    return actions
end
