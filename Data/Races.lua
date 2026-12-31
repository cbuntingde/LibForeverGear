-- Race data for LibForeverGear: the 10 Forever playable races, their class
-- lists, racials, and heuristic stat-weight modifiers.
-- Source: https://wowforevertalents.com/racials/ (racials and class lists read
-- from the Forever client, build 1.60.1.71427, with server hotfixes through
-- 2026-12-17; fetched 2026-12-20). The `modifiers` values are INFERRED
-- heuristic tweaks derived from passive/active racial effects, not a DPS sim.

local Lib = LibForeverGear
if not Lib then return end

Lib.RegisterMeta("racesSource",
    "wowforevertalents.com/racials, client build 1.60.1.71427 + 2026-12-17 hotfixes, fetched 2026-12-20")
Lib.RegisterMeta("raceModifierBasis",
    "INFERRED heuristic stat-weight tweaks from racial passives and actives; not a DPS simulation")

Lib.RegisterRace(1, {
    name = "Human",
    faction = "Alliance",
    classes = { 1, 2, 3, 4, 5, 8, 9 },
    modifiers = { CRIT_RATING = 1.01, SPIRIT = 1.10 },
    modifierBasis = "Ruthless +1% crit (CRIT_RATING x1.01); The Human Spirit +10% Spirit (SPIRIT x1.10)",
    racials = {
        {
            key = "perception", name = "Perception", kind = "active", cooldown = 180,
            description = "Dramatically increases stealth detection for 20 sec.",
        },
        {
            key = "will_to_survive", name = "Will to Survive", kind = "active", cooldown = 180,
            description = "Instantly removes all Stun effects.",
        },
        {
            key = "ruthless", name = "Ruthless", kind = "passive",
            description = "Increases your critical strike chance with all spells and attacks by 1%.",
        },
        {
            key = "human_spirit", name = "The Human Spirit", kind = "passive",
            description = "Spirit increased by 10%.",
        },
    },
})

Lib.RegisterRace(3, {
    name = "Dwarf",
    faction = "Alliance",
    classes = { 1, 2, 3, 4, 5, 7 },
    modifiers = { HIT_RATING = 1.01, CLASSIC_ATTACK_POWER_VS_BEAST = 1.05 },
    modifierBasis = "Artisan's Precision +1% hit (HIT_RATING x1.01); Big Game Hunter +5% damage vs Beasts "
        .. "(CLASSIC_ATTACK_POWER_VS_BEAST x1.05)",
    racials = {
        {
            key = "find_treasure", name = "Find Treasure", kind = "toggle",
            description = "Sense nearby treasure, making it appear on the minimap and sometimes increasing treasure found. Lasts until cancelled.",
        },
        {
            key = "stoneform", name = "Stoneform", kind = "active", cooldown = 180,
            description = "Instantly removes and grants immunity to all Bleed, Poison, and Disease effects, and reduces all Physical damage taken by 10% for 8 sec.",
        },
        {
            key = "artisans_precision", name = "Artisan's Precision", kind = "passive",
            description = "Increases your chance to hit with all spells and attacks by 1%.",
        },
        {
            key = "big_game_hunter", name = "Big Game Hunter", kind = "passive",
            description = "Damage dealt versus Beasts increased by 5%.",
        },
    },
})

Lib.RegisterRace(4, {
    name = "Night Elf",
    faction = "Alliance",
    classes = { 1, 3, 4, 5, 11 },
    modifiers = { DODGE_RATING = 1.01 },
    modifierBasis = "Quickness +1% dodge (DODGE_RATING x1.01)",
    racials = {
        {
            key = "elunes_light", name = "Elune's Light", kind = "active", cooldown = 180,
            description = "Increases your critical strike chance with all spells and attacks by 10% for 15 sec.",
        },
        {
            key = "shadowmeld", name = "Shadowmeld", kind = "active", cooldown = 10,
            description = "Slip into the shadows, reducing the chance for enemies to detect your presence. Lasts until cancelled or upon moving. Using it in combat discourages enemies from attacking you but increases the cooldown to 2 min.",
        },
        {
            key = "quickness", name = "Quickness", kind = "passive",
            description = "Dodge chance increased by 1% and movement speed increased by 2%. Night Elf Rogues and Druids are harder to detect in Stealth as if they were 1 level higher.",
        },
        {
            key = "wisp_spirit", name = "Wisp Spirit", kind = "passive",
            description = "Transform into a wisp upon death, increasing movement speed by 75%.",
        },
    },
})

Lib.RegisterRace(7, {
    name = "Gnome",
    faction = "Alliance",
    classes = { 1, 4, 5, 8, 9 },
    modifiers = {},
    modifierBasis = "No persistent stat-weight passive mapped; Expansive Mind (+5% max resource) and Eureka! "
        .. "(10% cost/damage window on a 2 min cooldown) are not modelled",
    racials = {
        {
            key = "escape_artist", name = "Escape Artist", kind = "active", cooldown = 120,
            description = "Instantly escape the effects of any movement impairing effect and gain immunity to those effects for 3 sec.",
        },
        {
            key = "eureka", name = "Eureka!", kind = "active", cooldown = 120,
            description = "One client version per resource: non-periodic damaging abilities cost 10% less Energy, Mana, or Rage and deal 10% more damage for 8 sec (the Mana version also covers healing abilities).",
        },
        {
            key = "engineering_specialization", name = "Engineering Specialization", kind = "passive",
            description = "Engineering devices fail or backfire 20% less often.",
        },
        {
            key = "expansive_mind", name = "Expansive Mind", kind = "passive",
            description = "One client version per resource: maximum Mana, Energy, or Rage increased by 5%.",
        },
    },
})

Lib.RegisterRace(95, {
    name = "High Order Skyborne",
    faction = "Alliance",
    classes = { 1, 3, 4, 8, 11 },
    modifiers = { HASTE_RATING = 1.02 },
    modifierBasis = "Wind Blessed +2% haste (HASTE_RATING x1.02)",
    racials = {
        {
            key = "read_leyline", name = "Read Leyline", kind = "active", cooldown = 120,
            description = "Increases Health and Mana regeneration by 50% for 15 sec. If a leyline is nearby, become Attuned for 1 hour and the effect is increased by 100%.",
        },
        {
            key = "walk_on_air", name = "Walk on Air", kind = "active", cooldown = 90,
            description = "Glide downward through the air for 10 sec while controlling your direction of travel.",
        },
        {
            key = "elemental_insight", name = "Elemental Insight", kind = "passive",
            description = "Damage dealt versus Elementals increased by 5%.",
        },
        {
            key = "wind_blessed", name = "Wind Blessed", kind = "passive",
            description = "Increases your spellcasting, melee, and ranged Haste by 2%.",
        },
    },
})

Lib.RegisterRace(2, {
    name = "Orc",
    faction = "Horde",
    classes = { 1, 3, 4, 7, 8, 9 },
    modifiers = { STRENGTH = 1.0125, ATTACK_POWER = 1.0125 },
    modifierBasis = "Blood Fury +10% Attack Power (and Spell Power) for 15 sec on a 2 min cooldown, "
        .. "treated as about 1.25% sustained (STRENGTH and ATTACK_POWER x1.0125)",
    racials = {
        {
            key = "blood_fury", name = "Blood Fury", kind = "active", cooldown = 120,
            description = "Increases Attack Power and Spell Power by 10% for 15 sec.",
        },
        {
            key = "shatter_curse", name = "Shatter Curse", kind = "active", cooldown = 180,
            description = "Instantly removes all Curses and Banes, and reduces all Magical damage taken by 5% for 8 sec.",
        },
        {
            key = "command", name = "Command", kind = "passive",
            description = "Damage dealt by Hunter and Warlock pets increased by 5%.",
        },
        {
            key = "hardiness", name = "Hardiness", kind = "passive",
            description = "Duration of Stun effects on you reduced by 20%.",
        },
    },
})

Lib.RegisterRace(5, {
    name = "Undead",
    faction = "Horde",
    classes = { 1, 2, 4, 5, 8, 9 },
    modifiers = {},
    modifierBasis = "No persistent stat-weight passive mapped; Touch of the Grave (proc) and active racials are not modelled",
    racials = {
        {
            key = "cannibalize", name = "Cannibalize", kind = "active", cooldown = 120,
            description = "Regenerates 7% of total Health and 7% of total Mana every 2 sec for 10 sec. Only works on Humanoid or Undead corpses within 5 yds. Any movement, action, or damage taken cancels the effect.",
        },
        {
            key = "will_of_the_forsaken", name = "Will of the Forsaken", kind = "active", cooldown = 120,
            description = "Instantly removes all Charm, Fear and Sleep effects.",
        },
        {
            key = "touch_of_the_grave", name = "Touch of the Grave", kind = "passive",
            description = "The client ships two versions: spells and attacks have a 20% or a 30% chance to drain Health from the target, dealing up to 4% damage and restoring 5% of maximum Health.",
        },
        {
            key = "underwater_breathing", name = "Underwater Breathing", kind = "passive",
            description = "Underwater breath lasts 300% longer than normal.",
        },
    },
})

Lib.RegisterRace(6, {
    name = "Tauren",
    faction = "Horde",
    classes = { 1, 3, 7, 11 },
    modifiers = { STAMINA = 1.05 },
    modifierBasis = "Endurance +5% total Health (STAMINA x1.05)",
    racials = {
        {
            key = "cultivation", name = "Cultivation", kind = "active", cooldown = 900,
            description = "Cultivate a nearby herb, growing a duplicate you can harvest without Herbalism skill. Each herb may only be cultivated once.",
        },
        {
            key = "war_stomp", name = "War Stomp", kind = "active", cooldown = 90,
            description = "Stuns up to 5 enemies within 8 yds for 2 sec.",
        },
        {
            key = "endurance", name = "Endurance", kind = "passive",
            description = "Total Health increased by 5%.",
        },
        {
            key = "plainsrunning", name = "Plainsrunning", kind = "passive",
            description = "Gain 2% increased movement speed every 5 sec spent moving, up to a maximum of 60% increase. Taking damage or standing still reduces this effect.",
        },
    },
})

Lib.RegisterRace(8, {
    name = "Troll",
    faction = "Horde",
    classes = { 1, 3, 4, 5, 7, 8, 9 },
    modifiers = { HASTE_RATING = 1.0083 },
    modifierBasis = "Berserking +10% attack and casting speed for 15 sec on a 3 min cooldown, "
        .. "treated as about 0.83% sustained (HASTE_RATING x1.0083)",
    racials = {
        {
            key = "berserking", name = "Berserking", kind = "active", cooldown = 180,
            description = "Increases your spellcasting and attack speed by 10% for 15 sec.",
        },
        {
            key = "rapid_regeneration", name = "Rapid Regeneration", kind = "active", cooldown = 180,
            description = "Regenerate 50% of your maximum Health over 6 sec. Any movement, action, or damage taken cancels the effect.",
        },
        {
            key = "beast_slaying", name = "Beast Slaying", kind = "passive",
            description = "Damage dealt versus Beasts increased by 5%.",
        },
        {
            key = "regeneration", name = "Regeneration", kind = "passive",
            description = "Health regeneration rate increased by 20%. In addition, 20% of total Health regeneration continues during combat.",
        },
    },
})

Lib.RegisterRace(96, {
    name = "Windshaper Skyborne",
    faction = "Horde",
    classes = { 1, 3, 4, 7, 11 },
    modifiers = { HASTE_RATING = 1.02 },
    modifierBasis = "Wind Blessed +2% haste (HASTE_RATING x1.02)",
    racials = {
        {
            key = "skysight", name = "Skysight", kind = "active", cooldown = 120,
            description = "Increases movement and mounted movement speeds by 15% for 30 sec. If an elemental convergence is nearby, become Charged for 1 hour and the effect is increased by 100%.",
        },
        {
            key = "walk_on_air", name = "Walk on Air", kind = "active", cooldown = 90,
            description = "Glide downward through the air for 10 sec while controlling your direction of travel.",
        },
        {
            key = "elemental_insight", name = "Elemental Insight", kind = "passive",
            description = "Damage dealt versus Elementals increased by 5%.",
        },
        {
            key = "wind_blessed", name = "Wind Blessed", kind = "passive",
            description = "Increases your spellcasting, melee, and ranged Haste by 2%.",
        },
    },
})
