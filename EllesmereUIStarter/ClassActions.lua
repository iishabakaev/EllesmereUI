if EUI_CLIENT_BLOCKED then return end
local _, ns = ...
if not EllesmereUI.IS_FOREVER then return end

-- Forever 1.60.1.71346 (SpellName, SkillLineAbility and TraitDefinition).
-- Only construct the current class. The first three groups follow talent tab
-- order. Mode tools move up behind the chosen core without duplicating keys.
local classes = {}

function classes.WARRIOR(add, tree, mode)
    if tree == 1 then
        -- Charge, Mortal Strike, Spearing Strike, Overpower, Rend, Execute
        add("Arms", 100, 12294, 1310222, 7384, 772, 5308)
        -- Sweeping Strikes, Heroic Strike
        add("Arms", 12292, 78)
    elseif tree == 2 then
        -- Charge, Bloodthirst, Whirlwind, Execute, Heroic Strike, Death Wish
        add("Fury", 100, 23881, 1680, 5308, 78, 12328)
        -- Reckless Swings, Piercing Howl
        add("Fury", 1329555, 12323)
    elseif tree == 3 then
        -- Taunt, Shield Slam, Revenge, Sunder Armor, Shield Block, Thunder Clap
        add("Protection", 355, 23922, 6572, 7386, 2565, 6343)
        -- Shield Bash, Last Stand
        add("Protection", 72, 12975)
    end
    if not mode then return end
    if mode == "solo" then
        -- Battle Shout, Bloodrage, Hamstring, Retaliation
        add("Solo", 6673, 2687, 1715, 20230)
    elseif mode == "party" then
        -- Battle Shout, Demoralizing Shout, Shield Bash, Disarm
        add("Party", 6673, 1160, 72, 676)
    elseif mode == "dungeon" then
        -- Shield Bash, Demoralizing Shout, Taunt, Challenging Shout, Shield Wall
        add("Dungeon", 72, 1160, 355, 1161, 871)
    elseif mode == "raid" then
        -- Pummel, Recklessness, Sunder Armor, Shield Wall, Challenging Shout
        add("Raid", 6552, 1719, 7386, 871, 1161)
    elseif mode == "pvp" then
        -- Hamstring, Pummel, Intercept, Intimidating Shout, Berserker Rage
        add("PvP", 1715, 6552, 20252, 5246, 18499)
    end
    -- Battle Stance, Defensive Stance, Berserker Stance
    add("Stance", 2457, 71, 2458)
    -- Shield Wall, Berserker Rage, Retaliation, Disarm, Last Stand
    add("Defense", 871, 18499, 20230, 676, 12975)
    -- Shield Bash, Pummel, Hamstring, Intercept, Concussion Blow, Intimidating Shout
    add("Control", 72, 6552, 1715, 20252, 12809, 5246)
    -- Piercing Howl
    add("Control", 12323)
    -- Heroic Strike, Cleave, Slam, Whirlwind, Charge, Rend
    add("Combat", 78, 845, 1464, 1680, 100, 772)
    -- Overpower, Execute, Thunder Clap, Taunt, Revenge, Sunder Armor
    add("Combat", 7384, 5308, 6343, 355, 6572, 7386)
    -- Shield Block, Mocking Blow, Challenging Shout, Demoralizing Shout, Battle Shout, Bloodrage
    add("Combat", 2565, 694, 1161, 1160, 6673, 2687)
    -- Recklessness
    add("Combat", 1719)
end

function classes.PALADIN(add, tree, mode)
    if tree == 1 then
        -- Flash of Light, Holy Light, Holy Shock, Cleanse, Divine Favor, Light's Vigil
        add("Holy", 19750, 635, 1311606, 4987, 20216, 1310911)
        -- Oath of Light, Lay on Hands
        add("Holy", 1328548, 633)
    elseif tree == 2 then
        -- Righteous Fury, Seal of Fury, Judgement, Consecration, Holy Shield, Hammer of the Righteous
        add("Protection", 25780, 1311656, 20271, 20116, 20925, 407632)
        -- Shield of Righteousness, Templar's Bulwark, Swift Judgement
        add("Protection", 440658, 1311015, 1310994)
    elseif tree == 3 then
        -- Seal of Command, Judgement, Seal of Righteousness, Consecration, Hammer of Wrath, Hammer of Justice
        add("Retribution", 20375, 20271, 20154, 20116, 24275, 853)
        -- Repentance, Holy Strike
        add("Retribution", 20066, 679)
    end
    if not mode then return end
    if mode == "solo" then
        -- Blessing of Might, Retribution Aura, Holy Light, Divine Shield
        add("Solo", 19740, 7294, 635, 642)
    elseif mode == "party" then
        -- Blessing of Kings, Redemption, Cleanse, Blessing of Protection
        add("Party", 20217, 7328, 4987, 1022)
    elseif mode == "dungeon" then
        -- Hammer of Justice, Cleanse, Blessing of Protection, Redemption, Devotion Aura
        add("Dungeon", 853, 4987, 1022, 7328, 465)
    elseif mode == "raid" then
        -- Greater Blessing of Kings, Greater Blessing of Wisdom, Greater Blessing of Might, Cleanse, Blessing of Sacrifice, Divine Intervention
        add("Raid", 25898, 25894, 25782, 4987, 6940, 19752)
    elseif mode == "pvp" then
        -- Blessing of Freedom, Hammer of Justice, Repentance, Divine Shield, Cleanse
        add("PvP", 1044, 853, 20066, 642, 4987)
    end
    -- Flash of Light, Holy Light, Lay on Hands, Cleanse, Purify, Redemption
    add("Support", 19750, 635, 633, 4987, 1152, 7328)
    -- Divine Shield, Divine Protection, Blessing of Protection, Blessing of Freedom, Blessing of Sacrifice, Divine Intervention
    add("Support", 642, 498, 1022, 1044, 6940, 19752)
    -- Seal of Righteousness, Judgement, Consecration, Hammer of Justice, Hammer of Wrath, Exorcism
    add("Combat", 20154, 20271, 20116, 853, 24275, 879)
    -- Holy Wrath, Turn Undead, Righteous Fury, Seal of Fury, Hammer of the Righteous, Shield of Righteousness
    add("Combat", 2812, 5627, 25780, 1311656, 407632, 440658)
    -- Holy Strike
    add("Combat", 679)
    -- Seal of Light, Seal of Wisdom, Seal of Justice, Seal of the Crusader
    add("Seal", 20165, 20166, 20164, 20162)
    -- Blessing of Might, Blessing of Wisdom, Blessing of Kings, Greater Blessing of Kings, Greater Blessing of Wisdom, Greater Blessing of Might
    add("Blessing", 19740, 19742, 20217, 25898, 25894, 25782)
    -- Devotion Aura, Retribution Aura, Concentration Aura, Shadow Resistance Aura, Fire Resistance Aura, Frost Resistance Aura
    add("Aura", 465, 7294, 19746, 19876, 19891, 19888)
    -- Sense Undead, Summon Charger, Summon Warhorse
    add("Utility", 5502, 23214, 13819)
end

function classes.HUNTER(add, tree, mode)
    if tree == 1 then
        -- Auto Shot, Hunter's Mark, Serpent Sting, Arcane Shot, Summon Hawk, Intimidation
        add("Beast Mastery", 75, 1130, 1978, 3044, 1293241, 19577)
        -- Bestial Wrath, Mend Pet
        add("Beast Mastery", 19574, 136)
    elseif tree == 2 then
        -- Auto Shot, Hunter's Mark, Aimed Shot, Sniper Shot, Arcane Shot, Multi-Shot
        add("Marksmanship", 75, 1130, 19434, 1310687, 3044, 2643)
        -- Scatter Shot, Trueshot Aura
        add("Marksmanship", 19503, 1299346)
    elseif tree == 3 then
        -- Auto Shot, Serpent Sting, Raptor Strike, Strider Kick, Mongoose Bite, Counterattack
        add("Survival", 75, 1978, 2973, 1317257, 1495, 19306)
        -- Deterrence, Wing Clip
        add("Survival", 19263, 2974)
    end
    if not mode then return end
    if mode == "solo" then
        -- Call Pet, Mend Pet, Concussive Shot, Freezing Trap
        add("Solo", 883, 136, 5116, 1499)
    elseif mode == "party" then
        -- Hunter's Mark, Freezing Trap, Multi-Shot, Feign Death
        add("Party", 1130, 1499, 2643, 5384)
    elseif mode == "dungeon" then
        -- Freezing Trap, Frost Trap, Feign Death, Tranquilizing Shot
        add("Dungeon", 1499, 13809, 5384, 19801)
    elseif mode == "raid" then
        -- Rapid Fire, Feign Death, Tranquilizing Shot, Hunter's Mark, Volley
        add("Raid", 3045, 5384, 19801, 1130, 1510)
    elseif mode == "pvp" then
        -- Concussive Shot, Flare, Freezing Trap, Wing Clip, Disengage, Viper Sting
        add("PvP", 5116, 1543, 1499, 2974, 781, 3034)
    end
    -- Concussive Shot, Multi-Shot, Serpent Sting, Arcane Shot, Hunter's Mark, Aimed Shot
    add("Combat", 5116, 2643, 1978, 3044, 1130, 19434)
    -- Rapid Fire, Volley, Raptor Strike, Mongoose Bite, Wing Clip, Scorpid Sting
    add("Combat", 3045, 1510, 2973, 1495, 2974, 3043)
    -- Viper Sting, Distracting Shot, Tranquilizing Shot
    add("Combat", 3034, 14274, 19801)
    -- Feign Death, Disengage, Freezing Trap, Frost Trap, Explosive Trap, Immolation Trap
    add("Control", 5384, 781, 1499, 13809, 13813, 13795)
    -- Scare Beast, Flare
    add("Control", 1513, 1543)
    -- Call Pet, Mend Pet, Revive Pet, Feed Pet, Dismiss Pet, Tame Beast
    add("Companion", 883, 136, 982, 6991, 2641, 1515)
    -- Beast Training, Beast Lore, Eyes of the Beast
    add("Companion", 5149, 1462, 1002)
    -- Aspect of the Hawk, Aspect of the Cheetah, Aspect of the Monkey, Aspect of the Pack, Aspect of the Beast, Aspect of the Wild
    add("Aspect", 13165, 5118, 13163, 13159, 13161, 20043)
    -- Track Beasts, Track Demons, Track Dragonkin, Track Elementals, Track Giants, Track Hidden
    add("Tracking", 1494, 19878, 19879, 19880, 19882, 19885)
    -- Track Humanoids, Track Undead, Eagle Eye
    add("Tracking", 19883, 19884, 6197)
    -- Growl, Bite, Claw, Dash, Dive, Prowl
    add("Pet", 2649, 17253, 16827, 23099, 23147, 24450)
    -- Demoralizing Screech, Scorpid Poison, Furious Howl, Lightning Breath, Charge, Shell Shield
    add("Pet", 24423, 24583, 24597, 24844, 7371, 26064)
    -- Thunderstomp, Cower, Swipe, Pinch, Dismember, Tendon Rip
    add("Pet", 26090, 1742, 1264727, 1264745, 1264937, 1265043)
    -- Mine!, Savage Rend, Web, Dust Cloud, Sonic Blast
    add("Pet", 1265059, 1265831, 1265887, 1265907, 1264478)
end

function classes.ROGUE(add, tree, mode)
    if tree == 1 then
        -- Stealth, Garrote, Mutilate, Sinister Strike, Eviscerate, Slice and Dice
        add("Assassination", 1784, 703, 399956, 1752, 2098, 5171)
        -- Rupture, Cold Blood
        add("Assassination", 1943, 14177)
    elseif tree == 2 then
        -- Sinister Strike, Eviscerate, Slice and Dice, Riposte, Blade Flurry, Adrenaline Rush
        add("Combat", 1752, 2098, 5171, 14251, 13877, 13750)
        -- Rupture, Kick
        add("Combat", 1943, 1766)
    elseif tree == 3 then
        -- Stealth, Premeditation, Ambush, Hemorrhage, Ghostly Strike, Death Mark
        add("Subtlety", 1784, 14183, 8676, 16511, 14278, 1316709)
        -- Preparation, Eviscerate
        add("Subtlety", 14185, 2098)
    end
    if not mode then return end
    if mode == "solo" then
        -- Gouge, Evasion, Pick Pocket, Sprint
        add("Solo", 1776, 5277, 921, 2983)
    elseif mode == "party" then
        -- Sap, Kick, Feint, Blind
        add("Party", 6770, 1766, 1966, 2094)
    elseif mode == "dungeon" then
        -- Kick, Sap, Distract, Disarm Trap, Feint
        add("Dungeon", 1766, 6770, 1725, 1842, 1966)
    elseif mode == "raid" then
        -- Kick, Feint, Expose Armor, Vanish, Slice and Dice
        add("Raid", 1766, 1966, 8647, 1856, 5171)
    elseif mode == "pvp" then
        -- Cheap Shot, Kidney Shot, Blind, Vanish, Kick, Sprint
        add("PvP", 1833, 408, 2094, 1856, 1766, 2983)
    end
    -- Kick, Cheap Shot, Kidney Shot, Gouge, Blind, Sap
    add("Control", 1766, 1833, 408, 1776, 2094, 6770)
    -- Distract
    add("Control", 1725)
    -- Stealth, Sinister Strike, Backstab, Eviscerate, Slice and Dice, Rupture
    add("Combat", 1784, 1752, 53, 2098, 5171, 1943)
    -- Garrote, Ambush, Expose Armor, Shank
    add("Combat", 703, 8676, 8647, 1329283)
    -- Evasion, Vanish, Sprint, Feint
    add("Defense", 5277, 1856, 2983, 1966)
    -- Pick Pocket, Disarm Trap, Eureka!
    add("Utility", 921, 1842, 1259812)
end

function classes.PRIEST(add, tree, mode)
    if tree == 1 then
        -- Power Word: Shield, Penance, Renew, Flash Heal, Dispel Magic, Inner Focus
        add("Discipline", 17, 402174, 139, 2061, 527, 14751)
        -- Power Infusion, Smite
        add("Discipline", 10060, 585)
    elseif tree == 2 then
        -- Flash Heal, Renew, Greater Heal, Prayer of Mending, Prayer of Healing, Holy Nova
        add("Holy", 2061, 139, 2060, 401859, 596, 15237)
        -- Power Word: Shield, Heal
        add("Holy", 17, 2054)
    elseif tree == 3 then
        -- Shadowform, Shadow Word: Pain, Mind Blast, Mind Flay, Vampiric Embrace, Silence
        add("Shadow", 15473, 589, 8092, 15407, 15286, 15487)
        -- Devouring Plague, Power Word: Shield
        add("Shadow", 2944, 17)
    end
    if not mode then return end
    if mode == "solo" then
        -- Smite, Shadow Word: Pain, Inner Fire, Psychic Scream, Lesser Heal
        add("Solo", 585, 589, 588, 8122, 2050)
    elseif mode == "party" then
        -- Power Word: Fortitude, Resurrection, Dispel Magic, Abolish Disease, Renew
        add("Party", 1243, 2006, 527, 552, 139)
    elseif mode == "dungeon" then
        -- Dispel Magic, Abolish Disease, Fade, Shackle Undead, Resurrection
        add("Dungeon", 527, 552, 586, 9484, 2006)
    elseif mode == "raid" then
        -- Prayer of Fortitude, Prayer of Spirit, Prayer of Shadow Protection, Fade, Fear Ward, Dispel Magic
        add("Raid", 21562, 27681, 27683, 586, 6346, 527)
    elseif mode == "pvp" then
        -- Psychic Scream, Dispel Magic, Mana Burn, Mind Control, Power Word: Shield
        add("PvP", 8122, 527, 8129, 605, 17)
    end
    -- Lesser Heal, Heal, Flash Heal, Greater Heal, Renew, Power Word: Shield
    add("Healing", 2050, 2054, 2061, 2060, 139, 17)
    -- Prayer of Healing, Resurrection, Dispel Magic, Abolish Disease, Cure Disease, Desperate Prayer
    add("Healing", 596, 2006, 527, 552, 528, 13908)
    -- Smite, Shadow Word: Pain, Mind Blast, Holy Fire, Psychic Scream, Fade
    add("Combat", 585, 589, 8092, 14914, 8122, 586)
    -- Shackle Undead, Mind Control, Mana Burn, Mind Soothe
    add("Combat", 9484, 605, 8129, 453)
    -- Power Word: Fortitude, Inner Fire, Divine Spirit, Shadow Protection, Fear Ward, Prayer of Fortitude
    add("Buff", 1243, 588, 14752, 976, 6346, 21562)
    -- Prayer of Spirit, Prayer of Shadow Protection
    add("Buff", 27681, 27683)
    -- Dark Sacrifice, Chastise, Divine Grace, Contingency Plan, Confounding Flash, Levitate
    add("Utility", 1277324, 1277331, 1277370, 1277462, 1277455, 1706)
    -- Mind Vision, Starshards, Elune's Grace, Touch of Weakness, Devouring Plague, Hex of Weakness
    add("Utility", 2096, 10797, 2651, 2652, 2944, 9035)
    -- Shadowguard, Feedback
    add("Utility", 18137, 13896)
end

function classes.SHAMAN(add, tree, mode)
    if tree == 1 then
        -- Lightning Bolt, Chain Lightning, Flame Shock, Earth Shock, Frost Shock, Lightning Mastery
        add("Elemental", 403, 421, 8050, 8042, 8056, 16166)
        -- Lightning Shield, Searing Totem
        add("Elemental", 324, 3599)
    elseif tree == 2 then
        -- Stormstrike, Earth Shock, Flame Shock, Windfury Weapon, Rage of the Farseer, Lightning Shield
        add("Enhancement", 17364, 8042, 8050, 8232, 425336, 324)
        -- Strength of Earth Totem, Lightning Bolt
        add("Enhancement", 8075, 403)
    elseif tree == 3 then
        -- Riptide, Healing Wave, Lesser Healing Wave, Chain Heal, Water Shield, Nature's Swiftness
        add("Restoration", 408521, 331, 8004, 1064, 408510, 16188)
        -- Mana Tide Totem, Healing Stream Totem
        add("Restoration", 16190, 5394)
    end
    if not mode then return end
    if mode == "solo" then
        -- Lightning Shield, Healing Wave, Searing Totem, Ghost Wolf
        add("Solo", 324, 331, 3599, 2645)
    elseif mode == "party" then
        -- Windfury Totem, Mana Spring Totem, Ancestral Spirit, Chain Heal
        add("Party", 8512, 5675, 2008, 1064)
    elseif mode == "dungeon" then
        -- Earth Shock, Purge, Tremor Totem, Ancestral Spirit, Grounding Totem
        add("Dungeon", 8042, 370, 8143, 2008, 8177)
    elseif mode == "raid" then
        -- Windfury Totem, Tremor Totem, Mana Spring Totem, Poison Cleansing Totem, Disease Cleansing Totem
        add("Raid", 8512, 8143, 5675, 8166, 8170)
    elseif mode == "pvp" then
        -- Purge, Earth Shock, Grounding Totem, Earthbind Totem, Frost Shock
        add("PvP", 370, 8042, 8177, 2484, 8056)
    end
    -- Lightning Bolt, Chain Lightning, Earth Shock, Flame Shock, Frost Shock, Purge
    add("Combat", 403, 421, 8042, 8050, 8056, 370)
    -- Lightning Shield
    add("Combat", 324)
    -- Healing Wave, Lesser Healing Wave, Chain Heal, Cure Poison, Cure Disease, Ancestral Spirit
    add("Healing", 331, 8004, 1064, 526, 2870, 2008)
    -- Strength of Earth Totem, Stoneskin Totem, Tremor Totem, Earthbind Totem, Stoneclaw Totem
    add("Earth", 8075, 8071, 8143, 2484, 5730)
    -- Windfury Totem, Grounding Totem, Grace of Air Totem, Nature Resistance Totem, Windwall Totem, Sentry Totem
    add("Air", 8512, 8177, 8835, 10595, 15107, 6495)
    -- Totemic Recall, Call of the Elements, Call of the Ancestors, Call of the Spirits
    add("Calls", 36936, 66842, 66843, 66844)
    -- Fire Nova, Searing Totem, Magma Totem, Flametongue Totem, Frost Resistance Totem
    add("Fire", 408341, 3599, 8190, 8227, 8181)
    -- Healing Stream Totem, Mana Spring Totem, Poison Cleansing Totem, Disease Cleansing Totem, Fire Resistance Totem
    add("Water", 5394, 5675, 8166, 8170, 8184)
    -- Windfury Weapon, Rockbiter Weapon, Flametongue Weapon, Frostbrand Weapon
    add("Imbue", 8232, 8017, 8024, 8033)
    -- Ghost Wolf, Astral Recall, Far Sight, Water Breathing, Water Walking
    add("Utility", 2645, 556, 6196, 131, 546)
end

function classes.MAGE(add, tree, mode)
    if tree == 1 then
        -- Arcane Blast, Arcane Missiles, Arcane Wrath, Arcane Explosion, Presence of Mind, Arcane Power
        add("Arcane", 400574, 5143, 1326079, 1449, 12043, 12042)
        -- Fireball, Frostbolt
        add("Arcane", 133, 116)
    elseif tree == 2 then
        -- Fireball, Fire Blast, Scorch, Pyroblast, Blast Wave, Combustion
        add("Fire", 133, 2136, 2948, 11366, 11113, 11129)
        -- Flamestrike, Arcane Explosion
        add("Fire", 2120, 1449)
    elseif tree == 3 then
        -- Frostbolt, Ice Lance, Frost Nova, Cone of Cold, Blizzard, Ice Barrier
        add("Frost", 116, 1312002, 122, 120, 10, 11426)
        -- Ice Block, Cold Snap
        add("Frost", 11958, 12472)
    end
    if not mode then return end
    if mode == "solo" then
        -- Blink, Frost Nova, Arcane Intellect, Frost Armor
        add("Solo", 1953, 122, 1459, 168)
    elseif mode == "party" then
        -- Arcane Intellect, Polymorph, Counterspell, Remove Lesser Curse
        add("Party", 1459, 118, 2139, 475)
    elseif mode == "dungeon" then
        -- Counterspell, Polymorph, Remove Lesser Curse, Blizzard, Frost Nova
        add("Dungeon", 2139, 118, 475, 10, 122)
    elseif mode == "raid" then
        -- Counterspell, Remove Lesser Curse, Evocation, Arcane Brilliance, Mana Shield
        add("Raid", 2139, 475, 12051, 23028, 1463)
    elseif mode == "pvp" then
        -- Blink, Counterspell, Polymorph, Frost Nova, Ice Block
        add("PvP", 1953, 2139, 118, 122, 11958)
    end
    -- Counterspell, Blink, Frost Nova, Polymorph, Remove Lesser Curse
    add("Control", 2139, 1953, 122, 118, 475)
    -- Frostbolt, Fireball, Fire Blast, Arcane Missiles, Arcane Explosion, Blizzard
    add("Combat", 116, 133, 2136, 5143, 1449, 10)
    -- Cone of Cold, Scorch, Flamestrike, Evocation
    add("Combat", 120, 2948, 2120, 12051)
    -- Mana Shield, Fire Ward, Frost Ward, Frost Armor, Ice Armor, Mage Armor
    add("Defense", 1463, 543, 6143, 168, 7302, 6117)
    -- Arcane Intellect, Arcane Brilliance, Slow Fall, Dampen Magic, Amplify Magic
    add("Buff", 1459, 23028, 130, 604, 1008)
    -- Conjure Water, Conjure Food, Conjure Mana Agate, Conjure Mana Jade, Conjure Mana Citrine, Conjure Mana Ruby
    add("Conjure", 5504, 587, 759, 3552, 10053, 10054)
    -- Comprehend Scroll, Study
    add("Study", 1296017, 1302508)
    -- Teleport: Dalaran, Teleport: Stormwind, Teleport: Ironforge, Teleport: Darnassus, Teleport: Orgrimmar, Teleport: Thunder Bluff
    add("Teleport", 1297659, 3561, 3562, 3565, 3567, 3566)
    -- Teleport: Undercity
    add("Teleport", 3563)
    -- Portal: Stormwind, Portal: Ironforge, Portal: Darnassus, Portal: Orgrimmar, Portal: Thunder Bluff, Portal: Undercity
    add("Portal", 10059, 11416, 11419, 11417, 11420, 11418)
end

function classes.WARLOCK(add, tree, mode)
    if tree == 1 then
        -- Corruption, Bane of Agony, Siphon Life, Wrack, Drain Life, Drain Soul
        add("Affliction", 172, 980, 18265, 1316697, 689, 1120)
        -- Amplify Curse, Curse of Exhaustion
        add("Affliction", 18288, 18223)
    elseif tree == 2 then
        -- Shadow Bolt, Corruption, Immolate, Soul Link, Fel Domination, Demonic Sacrifice
        add("Demonology", 686, 172, 348, 19028, 18708, 18788)
        -- Health Funnel, Life Tap
        add("Demonology", 755, 1454)
    elseif tree == 3 then
        -- Immolate, Incinerate, Conflagrate, Shadowburn, Bane of Havoc, Shadow Bolt
        add("Destruction", 348, 412758, 1293817, 17877, 1225228, 686)
        -- Searing Pain, Soul Fire
        add("Destruction", 5676, 6353)
    end
    if not mode then return end
    if mode == "solo" then
        -- Summon Voidwalker, Drain Life, Fear, Drain Soul
        add("Solo", 697, 689, 5782, 1120)
    elseif mode == "party" then
        -- Summon Imp, Create Healthstone, Create Soulstone, Ritual of Summoning
        add("Party", 688, 6201, 693, 698)
    elseif mode == "dungeon" then
        -- Banish, Curse of Tongues, Create Healthstone, Ritual of Summoning, Create Soulstone
        add("Dungeon", 710, 1714, 6201, 698, 693)
    elseif mode == "raid" then
        -- Curse of the Elements, Bane of Doom, Create Soulstone, Create Healthstone, Ritual of Summoning
        add("Raid", 440892, 603, 693, 6201, 698)
    elseif mode == "pvp" then
        -- Fear, Death Coil, Howl of Terror, Curse of Tongues, Summon Felhunter
        add("PvP", 5782, 6789, 5484, 1714, 691)
    end
    -- Shadow Bolt, Corruption, Immolate, Bane of Agony, Life Tap, Drain Life
    add("Combat", 686, 172, 348, 980, 1454, 689)
    -- Drain Soul, Searing Pain, Soul Fire, Rain of Fire, Hellfire, Drain Mana
    add("Combat", 1120, 5676, 6353, 5740, 1949, 5138)
    -- Bane of Doom
    add("Combat", 603)
    -- Fear, Death Coil, Howl of Terror, Banish, Subjugate Demon, Curse of Tongues
    add("Control", 5782, 6789, 5484, 710, 1098, 1714)
    -- Curse of the Elements, Curse of Recklessness, Curse of Weakness
    add("Control", 440892, 704, 702)
    -- Summon Imp, Summon Voidwalker, Summon Succubus, Summon Incubus, Summon Felhunter, Health Funnel
    add("Demon", 688, 697, 712, 713, 691, 755)
    -- Inferno, Ritual of Doom
    add("Demon", 1122, 18540)
    -- Create Healthstone, Create Soulstone, Ritual of Summoning, Demon Skin, Demon Armor, Shadow Ward
    add("Utility", 6201, 693, 698, 687, 706, 6229)
    -- Unending Breath, Sense Demons, Detect Invisibility, Eye of Kilrogg, Create Spellstone, Create Firestone
    add("Utility", 5697, 5500, 132, 126, 2362, 6366)
    -- Spell Lock, Devour Magic, Seduction, Sacrifice, Firebolt, Blood Pact
    add("Pet", 19244, 19505, 6358, 7812, 3110, 6307)
    -- Soothing Kiss, Torment, Lash of Pain, Lesser Invisibility, Fire Shield, Phase Shift
    add("Pet", 6360, 3716, 7814, 7870, 2947, 4511)
    -- Suffering, Consume Shadows, Tainted Blood, Paranoia
    add("Pet", 17735, 17767, 19478, 19480)
end

function classes.DRUID(add, tree, mode)
    if tree == 1 then
        -- Moonkin Form, Wrath, Moonfire, Starfire, Insect Swarm, Faerie Fire
        add("Balance", 24858, 5176, 8921, 2912, 5570, 770)
        -- Entangling Roots, Hurricane
        add("Balance", 339, 16914)
    elseif tree == 2 then
        -- Cat Form, Rake, Claw, Shred, Rip, Primal Bite
        add("Feral", 768, 1822, 1082, 5221, 1079, 407995)
        -- Feral Charge, Shifting Power
        add("Feral", 1238122, 1322605)
    elseif tree == 3 then
        -- Rejuvenation, Regrowth, Healing Touch, Swiftmend, Wild Growth, Nature's Swiftness
        add("Restoration", 774, 8936, 5185, 18562, 408120, 17116)
        -- Tranquility, Rebirth
        add("Restoration", 740, 20484)
    end
    if not mode then return end
    if mode == "solo" then
        -- Mark of the Wild, Thorns, Healing Touch, Travel Form
        add("Solo", 1126, 467, 5185, 783)
    elseif mode == "party" then
        -- Revive, Mark of the Wild, Rejuvenation, Remove Curse
        add("Party", 1237948, 1126, 774, 2782)
    elseif mode == "dungeon" then
        -- Growl, Swipe, Bash, Remove Curse, Abolish Poison, Revive
        add("Dungeon", 6795, 779, 5211, 2782, 2893, 1237948)
    elseif mode == "raid" then
        -- Rebirth, Gift of the Wild, Remove Curse, Abolish Poison, Barkskin
        add("Raid", 20484, 21849, 2782, 2893, 22812)
    elseif mode == "pvp" then
        -- Entangling Roots, Nature's Grasp, Barkskin, Dash, Bash
        add("PvP", 339, 16689, 22812, 1850, 5211)
    end
    -- Dire Bear Form, Bear Form, Growl, Maul, Lacerate, Swipe
    add("Bear", 9634, 5487, 6795, 6807, 1328617, 779)
    -- Bash, Demoralizing Roar, Enrage, Challenging Roar, Frenzied Regeneration
    add("Bear", 5211, 99, 5229, 5209, 22842)
    -- Cat Form, Prowl, Rake, Claw, Shred, Rip
    add("Cat", 768, 5215, 1822, 1082, 5221, 1079)
    -- Ferocious Bite, Tiger's Fury, Dash, Ravage, Pounce, Cower
    add("Cat", 22568, 5217, 1850, 6785, 9005, 8998)
    -- Track Humanoids
    add("Cat", 5225)
    -- Healing Touch, Rejuvenation, Regrowth, Tranquility, Rebirth, Revive
    add("Healing", 5185, 774, 8936, 740, 20484, 1237948)
    -- Remove Curse, Abolish Poison, Cure Poison
    add("Healing", 2782, 2893, 8946)
    -- Wrath, Moonfire, Starfire, Faerie Fire, Entangling Roots, Hurricane
    add("Combat", 5176, 8921, 2912, 770, 339, 16914)
    -- Barkskin, Nature's Grasp, Hibernate, Soothe Animal
    add("Combat", 22812, 16689, 2637, 2908)
    -- Mark of the Wild, Thorns, Gift of the Wild, Travel Form, Aquatic Form, Teleport: Moonglade
    add("Utility", 1126, 467, 21849, 783, 1066, 18960)
end

function ns.ClassActions(class, tree, mode)
    local result, seen = {}, {}
    local plan = classes[class]
    if not plan then return result end
    local function add(role, ...)
        for i = 1, select("#", ...) do
            local id = select(i, ...)
            if not seen[id] then
                seen[id] = true
                result[#result + 1] = {
                    id = id, label = C_Spell.GetSpellName(id) or ("#" .. id),
                    role = role, pet = role == "Pet",
                }
            end
        end
    end
    plan(add, tree, mode or "solo")
    -- Keep off-tree talents accessible for mixed builds.
    for i = 1, 3 do
        if i ~= tree then plan(add, i) end
    end
    return result
end

-- The spellbook is authoritative for learned ranks. A player and their pet
-- can have spells with the same name, so keep the two banks independent.
local function IndexBook(book, bank, offset, count)
    for slot = offset + 1, offset + count do
        local info = C_SpellBook.GetSpellBookItemInfo(slot, bank)
        if info and info.spellID and info.name
            and (bank == Enum.SpellBookSpellBank.Pet or info.itemType == Enum.SpellBookItemType.Spell)
            and not C_SpellBook.IsSpellBookItemLowRank(slot, bank) then
            local entry = { id = info.spellID, name = info.name, slot = slot, passive = info.isPassive }
            book[info.spellID] = entry
            if not info.isPassive or not book[info.name] then book[info.name] = entry end
        end
    end
end

function ns.KnownSpells()
    local known = { player = {}, pet = {}, skills = {} }
    local player = Enum.SpellBookSpellBank.Player
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() or 0 do
        local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
        if info and not info.offSpecID then
            IndexBook(known.player, player, info.itemIndexOffset, info.numSpellBookItems)
        end
    end
    IndexBook(known.pet, Enum.SpellBookSpellBank.Pet, 0, C_SpellBook.HasPetSpells() or 0)
    -- A missing primary can leave a hole before the secondary professions.
    for _, index in pairs({ GetProfessions() }) do
        local name, _, _, _, count, offset, skill = GetProfessionInfo(index)
        if skill then known.skills[skill] = name end
        if count and offset then IndexBook(known.player, player, offset, count) end
    end
    return known
end

function ns.ResolveSpell(action, known)
    local book = action.pet and known.pet or known.player
    local entry = book[action.id] or book[C_Spell.GetSpellName(action.id) or action.label]
    if entry then
        if not entry.passive or action.profession then
            return entry.id, entry.name, entry.slot, entry.passive
        end
    elseif action.skill then
        -- Some gathering skills exist only in the skills panel.
        local name = known.skills[action.skill] or known.skills[action.alternate]
        if name then return action.id, name, nil, true end
    end
end
