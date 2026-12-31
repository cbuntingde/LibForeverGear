-- LibForeverGear: embedded gear and consumable advisor data plus scoring helpers
-- for WoW Forever (1.60.1, Interface 16001).
-- Schema and API: docs/API.md. Data in Data/ is generated; do not edit those files.

local addonName, ns = ...
local Lib = {}

Lib.name = "LibForeverGear"
Lib.VERSION = "0.2.2"
Lib.SCHEMA_VERSION = 1

if type(ns) == "table" then
    ns.LibForeverGear = Lib
end
LibForeverGear = Lib

-- Display/iteration order: weapons first, then armor.
Lib.SLOTS = {
    "MAINHAND", "OFFHAND", "RANGED",
    "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS",
    "WAIST", "LEGS", "FEET", "FINGER", "TRINKET",
}
Lib.SLOT_INDEX = {}
for index, slot in ipairs(Lib.SLOTS) do
    Lib.SLOT_INDEX[slot] = index
end

Lib.BRACKETS = {
    { key = "1-9", min = 1, max = 9 },
    { key = "10-19", min = 10, max = 19 },
    { key = "20-29", min = 20, max = 29 },
    { key = "30-39", min = 30, max = 39 },
    { key = "40-49", min = 40, max = 49 },
    { key = "50-59", min = 50, max = 59 },
    { key = "60", min = 60, max = 60 },
}

-- Server ItemModType ids (TrinityCore ItemTemplate.h) -> canonical stat keys.
Lib.STAT_TYPES = {
    [0] = "MANA",
    [1] = "HEALTH",
    [3] = "AGILITY",
    [4] = "STRENGTH",
    [5] = "INTELLECT",
    [6] = "SPIRIT",
    [7] = "STAMINA",
    [12] = "DEFENSE_SKILL_RATING",
    [13] = "DODGE_RATING",
    [14] = "PARRY_RATING",
    [15] = "BLOCK_RATING",
    [16] = "HIT_MELEE_RATING",
    [17] = "HIT_RANGED_RATING",
    [18] = "HIT_SPELL_RATING",
    [19] = "CRIT_MELEE_RATING",
    [20] = "CRIT_RANGED_RATING",
    [21] = "CRIT_SPELL_RATING",
    [28] = "HASTE_MELEE_RATING",
    [29] = "HASTE_RANGED_RATING",
    [30] = "HASTE_SPELL_RATING",
    [31] = "HIT_RATING",
    [32] = "CRIT_RATING",
    [36] = "HASTE_RATING",
    [37] = "EXPERTISE_RATING",
    [38] = "ATTACK_POWER",
    [39] = "RANGED_ATTACK_POWER",
    [40] = "VERSATILITY",
    [41] = "SPELL_HEALING_DONE",
    [42] = "SPELL_DAMAGE_DONE",
    [43] = "MANA_REGENERATION",
    [44] = "ARMOR_PENETRATION_RATING",
    [45] = "SPELL_POWER",
    [46] = "HEALTH_REGEN",
    [47] = "SPELL_PENETRATION",
    [48] = "BLOCK_VALUE",
    [49] = "MASTERY_RATING",
    [50] = "EXTRA_ARMOR",
    [51] = "FIRE_RESISTANCE",
    [52] = "FROST_RESISTANCE",
    [53] = "HOLY_RESISTANCE",
    [54] = "SHADOW_RESISTANCE",
    [55] = "NATURE_RESISTANCE",
    [56] = "ARCANE_RESISTANCE",
    [57] = "PVP_POWER",
    [71] = "AGI_STR_INT",
    [72] = "AGI_STR",
    [73] = "AGI_INT",
    [74] = "STR_INT",
    [83] = "CLASSIC_PHYSICAL_DAMAGE_DONE",
    [84] = "CLASSIC_HOLY_DAMAGE_DONE",
    [85] = "CLASSIC_FIRE_DAMAGE_DONE",
    [86] = "CLASSIC_NATURE_DAMAGE_DONE",
    [87] = "CLASSIC_FROST_DAMAGE_DONE",
    [88] = "CLASSIC_SHADOW_DAMAGE_DONE",
    [89] = "CLASSIC_ARCANE_DAMAGE_DONE",
    [90] = "CLASSIC_TWOHANDED_AXES",
    [91] = "CLASSIC_TWOHANDED_MACES",
    [92] = "CLASSIC_TWOHANDED_SWORDS",
    [93] = "CLASSIC_AXES",
    [94] = "CLASSIC_BOWS",
    [95] = "CLASSIC_CROSSBOWS",
    [96] = "CLASSIC_DAGGERS",
    [97] = "CLASSIC_DUAL_WIELD",
    [98] = "CLASSIC_FIST_WEAPONS",
    [99] = "CLASSIC_GUNS",
    [100] = "CLASSIC_MACES",
    [101] = "CLASSIC_POLEARMS",
    [102] = "CLASSIC_STAVES",
    [103] = "CLASSIC_SWORDS",
    [104] = "CLASSIC_THROWN",
    [105] = "CLASSIC_WANDS",
    [106] = "CLASSIC_ALCHEMY",
    [107] = "CLASSIC_BLACKSMITHING",
    [108] = "CLASSIC_ENCHANTING",
    [109] = "CLASSIC_ENGINEERING",
    [110] = "CLASSIC_JEWELCRAFTING",
    [111] = "CLASSIC_LEATHERWORKING",
    [112] = "CLASSIC_HERBALISM",
    [113] = "CLASSIC_MINING",
    [114] = "CLASSIC_SKINNING",
    [115] = "CLASSIC_COOKING",
    [116] = "CLASSIC_FIRST_AID",
    [117] = "CLASSIC_FISHING",
    [118] = "CLASSIC_TAILORING",
    [119] = "CLASSIC_FIRE_PENETRATION",
    [120] = "CLASSIC_NATURE_PENETRATION",
    [121] = "CLASSIC_FROST_PENETRATION",
    [122] = "CLASSIC_SHADOW_PENETRATION",
    [123] = "CLASSIC_ARCANE_PENETRATION",
    [124] = "CLASSIC_RESISTANCE_ALL_SCHOOLS",
    [125] = "CLASSIC_ATTACK_POWER_VS_HUMANOID",
    [126] = "CLASSIC_ATTACK_POWER_VS_ELEMENTAL",
    [127] = "CLASSIC_ATTACK_POWER_VS_DEMON",
    [128] = "CLASSIC_ATTACK_POWER_VS_UNDEAD",
    [129] = "CLASSIC_ATTACK_POWER_VS_DRAGONKIN",
    [130] = "CLASSIC_ATTACK_POWER_VS_GIANT",
    [131] = "CLASSIC_ATTACK_POWER_VS_BEAST",
    [132] = "CLASSIC_ATTACK_POWER_VS_MECHANICAL",
    [133] = "CLASSIC_SPELL_DAMAGE_VS_HUMANOID",
    [134] = "CLASSIC_SPELL_DAMAGE_VS_ELEMENTAL",
    [135] = "CLASSIC_SPELL_DAMAGE_VS_DEMON",
    [136] = "CLASSIC_SPELL_DAMAGE_VS_UNDEAD",
    [137] = "CLASSIC_SPELL_DAMAGE_VS_DRAGONKIN",
    [138] = "CLASSIC_SPELL_DAMAGE_VS_GIANT",
    [139] = "CLASSIC_SPELL_DAMAGE_VS_BEAST",
}

-- Hybrid stats apply their value to each listed component.
Lib.STAT_GROUPS = {
    AGI_STR_INT = { "AGILITY", "STRENGTH", "INTELLECT" },
    AGI_STR = { "AGILITY", "STRENGTH" },
    AGI_INT = { "AGILITY", "INTELLECT" },
    STR_INT = { "STRENGTH", "INTELLECT" },
}

-- Extra names accepted from C_Item.GetItemStats after ITEM_MOD_ and _SHORT are
-- stripped. The live client keys GetItemStats by GlobalStrings constant names
-- (RESISTANCE0_NAME, ITEM_MOD_*_SHORT, AGILITY_OR_STRENGTH_OR_INTELLECT).
Lib.STAT_ALIASES = {
    DAMAGE_PER_SECOND_SHORT_RANGED = "DAMAGE_PER_SECOND",
    SPELL_HEALING = "SPELL_HEALING_DONE",
    SPELL_DAMAGE = "SPELL_DAMAGE_DONE",
    MANA_REGEN = "MANA_REGENERATION",
    ARMOR_PENETRATION = "ARMOR_PENETRATION_RATING",
    RESISTANCE0_NAME = "ARMOR",
    RESISTANCE1_NAME = "HOLY_RESISTANCE",
    RESISTANCE2_NAME = "FIRE_RESISTANCE",
    RESISTANCE3_NAME = "NATURE_RESISTANCE",
    RESISTANCE4_NAME = "FROST_RESISTANCE",
    RESISTANCE5_NAME = "SHADOW_RESISTANCE",
    RESISTANCE6_NAME = "ARCANE_RESISTANCE",
    POWER_REGEN0 = "MANA_REGENERATION",
    HEALTH_REGENERATION = "HEALTH_REGEN",
    MELEE_ATTACK_POWER = "ATTACK_POWER",
    AGILITY_OR_STRENGTH_OR_INTELLECT = "AGI_STR_INT",
    AGILITY_OR_STRENGTH = "AGI_STR",
    AGILITY_OR_INTELLECT = "AGI_INT",
    STRENGTH_OR_INTELLECT = "STR_INT",
    SPELL_RESISTANCE_ALL_SCHOOLS = "CLASSIC_RESISTANCE_ALL_SCHOOLS",
}

-- Some client builds key GetItemStats by the localized GlobalStrings value
-- instead of the constant name; accept those spellings too.
do
    local localized = {}
    for literal, canonical in pairs(Lib.STAT_ALIASES) do
        if literal:match("^RESISTANCE%d_NAME$") then
            local value = _G[literal]
            if type(value) == "string" and value ~= literal then
                localized[value:upper()] = canonical
            end
        end
    end
    for key, canonical in pairs(localized) do
        if not Lib.STAT_ALIASES[key] then
            Lib.STAT_ALIASES[key] = canonical
        end
    end
end

-- Client stat names whose dataset column carries the CLASSIC_ prefix.
Lib.CLASSIC_STAT_NAMES = {
    PHYSICAL_DAMAGE_DONE = true, HOLY_DAMAGE_DONE = true, FIRE_DAMAGE_DONE = true,
    NATURE_DAMAGE_DONE = true, FROST_DAMAGE_DONE = true, SHADOW_DAMAGE_DONE = true,
    ARCANE_DAMAGE_DONE = true,
    TWOHANDED_AXES = true, TWOHANDED_MACES = true, TWOHANDED_SWORDS = true,
    AXES = true, BOWS = true, CROSSBOWS = true, DAGGERS = true, DUAL_WIELD = true,
    FIST_WEAPONS = true, GUNS = true, MACES = true, POLEARMS = true, STAVES = true,
    SWORDS = true, THROWN = true, WANDS = true,
    ALCHEMY = true, BLACKSMITHING = true, ENCHANTING = true, ENGINEERING = true,
    JEWELCRAFTING = true, LEATHERWORKING = true, HERBALISM = true, MINING = true,
    SKINNING = true, COOKING = true, FIRST_AID = true, FISHING = true, TAILORING = true,
    FIRE_PENETRATION = true, NATURE_PENETRATION = true, FROST_PENETRATION = true,
    SHADOW_PENETRATION = true, ARCANE_PENETRATION = true,
    ATTACK_POWER_VS_HUMANOID = true, ATTACK_POWER_VS_ELEMENTAL = true,
    ATTACK_POWER_VS_DEMON = true, ATTACK_POWER_VS_UNDEAD = true,
    ATTACK_POWER_VS_DRAGONKIN = true, ATTACK_POWER_VS_GIANT = true,
    ATTACK_POWER_VS_BEAST = true, ATTACK_POWER_VS_MECHANICAL = true,
    SPELL_DAMAGE_VS_HUMANOID = true, SPELL_DAMAGE_VS_ELEMENTAL = true,
    SPELL_DAMAGE_VS_DEMON = true, SPELL_DAMAGE_VS_UNDEAD = true,
    SPELL_DAMAGE_VS_DRAGONKIN = true, SPELL_DAMAGE_VS_GIANT = true,
    SPELL_DAMAGE_VS_BEAST = true, SPELL_DAMAGE_VS_MECHANICAL = true,
}

-- Old split ratings share the unified weight key.
Lib.WEIGHT_ALIASES = {
    HIT_MELEE_RATING = "HIT_RATING",
    HIT_RANGED_RATING = "HIT_RATING",
    HIT_SPELL_RATING = "HIT_RATING",
    CRIT_MELEE_RATING = "CRIT_RATING",
    CRIT_RANGED_RATING = "CRIT_RATING",
    CRIT_SPELL_RATING = "CRIT_RATING",
    HASTE_MELEE_RATING = "HASTE_RATING",
    HASTE_RANGED_RATING = "HASTE_RATING",
    HASTE_SPELL_RATING = "HASTE_RATING",
}

local state = {
    meta = { schemaVersion = Lib.SCHEMA_VERSION },
    classes = {},
    candidates = {},
    weights = {},
    consumables = {},
    consumableIndex = {},
    races = {},
    itemIndex = nil,
}

local bracketByKey = {}
local bracketByLevel = {}
for _, bracket in ipairs(Lib.BRACKETS) do
    bracketByKey[bracket.key] = bracket
    for level = bracket.min, bracket.max do
        bracketByLevel[level] = bracket
    end
end

local function copyTable(source)
    local out = {}
    for key, value in pairs(source) do
        out[key] = value
    end
    return out
end

-- Brackets -----------------------------------------------------------------

function Lib.GetBracket(level)
    if type(level) ~= "number" then
        return nil
    end
    return bracketByLevel[level]
end

function Lib.GetBracketByKey(key)
    if type(key) ~= "string" then
        return nil
    end
    return bracketByKey[key]
end

function Lib.GetBrackets()
    local out = {}
    for index, bracket in ipairs(Lib.BRACKETS) do
        out[index] = { key = bracket.key, min = bracket.min, max = bracket.max }
    end
    return out
end

-- Stats and scoring --------------------------------------------------------

local function canonicalStatKey(raw)
    if type(raw) == "number" then
        return Lib.STAT_TYPES[raw] or ("UNKNOWN_" .. tostring(raw))
    end
    if type(raw) ~= "string" then
        return nil
    end
    local key = raw:upper()
    if key:match("^%d+$") then
        return canonicalStatKey(tonumber(key))
    end
    key = key:gsub("^ITEM_MOD_", "")
    key = key:gsub("_SHORT$", "")
    key = Lib.STAT_ALIASES[key] or key
    if not key:match("^CLASSIC_") and Lib.CLASSIC_STAT_NAMES[key] then
        key = "CLASSIC_" .. key
    end
    return key
end

Lib.CanonicalStatKey = canonicalStatKey

-- Accepts numeric ItemModType ids or GetItemStats string keys and returns
-- canonical key -> summed value. Hybrid stats expand into their components.
function Lib.NormalizeStats(stats)
    local normalized = {}
    if type(stats) ~= "table" then
        return normalized
    end
    local direct = {}
    for rawKey, value in pairs(stats) do
        if type(value) == "number" and value == value and math.abs(value) < math.huge then
            local key = canonicalStatKey(rawKey)
            if key then
                -- Duplicate spellings describe the same stat, not extra points.
                -- Prefer the greatest magnitude deterministically; conflicting
                -- representations are not verified for automatic decisions.
                local old = direct[key]
                if old == nil or math.abs(value) > math.abs(old)
                    or (math.abs(value) == math.abs(old) and value > old) then direct[key] = value end
            end
        end
    end
    for key, value in pairs(direct) do
        local group = Lib.STAT_GROUPS[key]
        if group then
            for _, part in ipairs(group) do normalized[part] = (normalized[part] or 0) + value end
        else
            normalized[key] = (normalized[key] or 0) + value
        end
    end
    return normalized
end

local function weightFor(weights, key)
    local weight = weights[key]
    if weight == nil then
        local alias = Lib.WEIGHT_ALIASES[key]
        if alias then
            weight = weights[alias]
        end
    end
    if type(weight) ~= "number" then
        return 0
    end
    return weight
end

-- Stat-only fallback score for an item not in the dataset. Armor, weapon DPS,
-- and effects are not part of `stats` and are not scored here.
-- Rating aliases are alternative representations of one rating family.
-- A supplied channel selects the relevant split rating; unified takes priority.
-- Without a channel, the largest absolute split is a conservative legacy estimate.
function Lib.ScoreStats(stats, weights, channel, caps)
    if type(weights) ~= "table" then return 0 end
    local normalized = Lib.NormalizeStats(stats)
    local total, meaningful = 0, false
    for _, family in ipairs({ "HIT", "CRIT", "HASTE" }) do
        local unified = family .. "_RATING"
        local selected, value = unified, normalized[unified]
        for _, split in ipairs({ "MELEE", "RANGED", "SPELL" }) do
            local key = family .. "_" .. split .. "_RATING"
            local amount = normalized[key]
            if normalized[unified] == nil and amount ~= nil and
                ((channel == split) or (not channel and (value == nil or math.abs(amount) > math.abs(value)))) then
                selected, value = key, amount
            end
            normalized[key] = nil
        end
        normalized[unified] = nil
        if value ~= nil then
            local cap = caps and caps[unified]
            if type(cap) == "number" then value = math.min(value, math.max(0, cap)) end
            local contribution = value * weightFor(weights, selected)
            total = total + contribution
            if contribution ~= 0 then meaningful = true end
        end
    end
    if normalized.ARMOR ~= nil then normalized.EXTRA_ARMOR = nil end
    for key, value in pairs(normalized) do
        local contribution = value * weightFor(weights, key)
        total = total + contribution
        if contribution ~= 0 then meaningful = true end
    end
    return total, meaningful
end

function Lib.ScoreRecord(entry, weights, slot, channel, caps)
    local stats = copyTable(entry.stats or {})
    if stats.ARMOR == nil and (entry.armor or 0) > 0 then stats.ARMOR = entry.armor end
    local score = Lib.ScoreStats(stats, weights, channel, caps)
    local dpsWeight = slot == "MAINHAND" and weights.WEAPON_DPS
        or slot == "RANGED" and weights.RANGED_DPS
        or slot == "OFFHAND" and (weights.OFFHAND_DPS or (weights.WEAPON_DPS or 0) * 0.5) or 0
    return score + (entry.dps or 0) * (dpsWeight or 0)
end

-- Registration -------------------------------------------------------------

function Lib.RegisterMeta(key, value)
    assert(type(key) == "string", "LibForeverGear.RegisterMeta: key must be a string")
    state.meta[key] = value
end

function Lib.GetMeta(key)
    if key == nil then
        return state.meta
    end
    return state.meta[key]
end

function Lib.RegisterClass(classID, info)
    assert(type(classID) == "number", "LibForeverGear.RegisterClass: classID must be a number")
    assert(type(info) == "table" and type(info.name) == "string" and type(info.specs) == "table",
        "LibForeverGear.RegisterClass: info with name and specs expected")
    for specKey, spec in pairs(info.specs) do
        assert(type(specKey) == "string" and type(spec) == "table"
            and type(spec.name) == "string" and type(spec.role) == "string"
            and type(spec.slots) == "table",
            "LibForeverGear.RegisterClass: malformed spec " .. tostring(specKey))
        for _, slot in ipairs(spec.slots) do
            assert(Lib.SLOT_INDEX[slot],
                "LibForeverGear.RegisterClass: unknown slot " .. tostring(slot) .. " in spec " .. specKey)
        end
    end
    state.classes[classID] = info
end

function Lib.RegisterCandidates(classID, specKey, bracketKey, bySlot)
    local classInfo = state.classes[classID]
    local specInfo = classInfo and classInfo.specs[specKey]
    local bracket = bracketByKey[bracketKey]
    assert(specInfo, "LibForeverGear.RegisterCandidates: unknown class/spec "
        .. tostring(classID) .. "/" .. tostring(specKey))
    assert(bracket, "LibForeverGear.RegisterCandidates: unknown bracket " .. tostring(bracketKey))
    assert(type(bySlot) == "table", "LibForeverGear.RegisterCandidates: slot table expected")
    for slot, entries in pairs(bySlot) do
        assert(Lib.SLOT_INDEX[slot], "LibForeverGear.RegisterCandidates: unknown slot " .. tostring(slot))
        assert(type(entries) == "table", "LibForeverGear.RegisterCandidates: list expected for " .. slot)
        local previousScore
        for rank, entry in ipairs(entries) do
            assert(type(entry) == "table"
                and type(entry.id) == "number"
                and type(entry.name) == "string"
                and type(entry.reqLevel) == "number"
                and type(entry.itemLevel) == "number"
                and type(entry.quality) == "number"
                and type(entry.score) == "number"
                and type(entry.stats) == "table"
                and type(entry.reason) == "string",
                "LibForeverGear.RegisterCandidates: malformed entry " .. slot .. "#" .. rank)
            assert(entry.reqLevel >= bracket.min and entry.reqLevel <= bracket.max,
                "LibForeverGear.RegisterCandidates: reqLevel " .. entry.reqLevel
                .. " outside bracket " .. bracketKey .. " for " .. slot .. "#" .. rank)
            if previousScore ~= nil then
                assert(entry.score <= previousScore,
                    "LibForeverGear.RegisterCandidates: entries not ordered by descending score in "
                    .. slot .. "#" .. rank)
            end
            previousScore = entry.score
            entry.rank = rank
        end
    end
    state.candidates[classID] = state.candidates[classID] or {}
    state.candidates[classID][specKey] = state.candidates[classID][specKey] or {}
    state.candidates[classID][specKey][bracketKey] = bySlot
    state.itemIndex = nil
end

function Lib.RegisterWeights(classID, specKey, bracketKey, weights)
    local classInfo = state.classes[classID]
    local specInfo = classInfo and classInfo.specs[specKey]
    assert(specInfo, "LibForeverGear.RegisterWeights: unknown class/spec "
        .. tostring(classID) .. "/" .. tostring(specKey))
    assert(bracketByKey[bracketKey], "LibForeverGear.RegisterWeights: unknown bracket " .. tostring(bracketKey))
    assert(type(weights) == "table", "LibForeverGear.RegisterWeights: weights table expected")
    for key, value in pairs(weights) do
        assert(type(key) == "string" and type(value) == "number",
            "LibForeverGear.RegisterWeights: weights must map strings to numbers")
    end
    state.weights[classID] = state.weights[classID] or {}
    state.weights[classID][specKey] = state.weights[classID][specKey] or {}
    state.weights[classID][specKey][bracketKey] = weights
end

function Lib.RegisterConsumables(entries)
    assert(type(entries) == "table", "LibForeverGear.RegisterConsumables: list expected")
    for _, entry in ipairs(entries) do
        assert(type(entry) == "table"
            and type(entry.id) == "number"
            and type(entry.name) == "string"
            and type(entry.category) == "string"
            and type(entry.reqLevel) == "number",
            "LibForeverGear.RegisterConsumables: malformed entry")
        if entry.roles ~= nil then
            assert(type(entry.roles) == "table", "LibForeverGear.RegisterConsumables: roles must be a list")
        end
        if entry.classes ~= nil then
            assert(type(entry.classes) == "table", "LibForeverGear.RegisterConsumables: classes must be a list")
        end
        if state.consumableIndex[entry.id] == nil then
            state.consumables[#state.consumables + 1] = entry.id
        end
        state.consumableIndex[entry.id] = entry
    end
end

function Lib.RegisterRace(raceID, info)
    assert(type(raceID) == "number", "LibForeverGear.RegisterRace: raceID must be a number")
    assert(type(info) == "table" and type(info.name) == "string"
        and type(info.faction) == "string" and type(info.classes) == "table"
        and type(info.racials) == "table",
        "LibForeverGear.RegisterRace: info needs name, faction, classes, racials")
    for _, racial in ipairs(info.racials) do
        assert(type(racial) == "table" and type(racial.key) == "string"
            and type(racial.name) == "string" and type(racial.kind) == "string"
            and type(racial.description) == "string",
            "LibForeverGear.RegisterRace: malformed racial for race " .. raceID)
    end
    if info.modifiers ~= nil then
        assert(type(info.modifiers) == "table", "LibForeverGear.RegisterRace: modifiers must be a table")
        for key, value in pairs(info.modifiers) do
            assert(type(key) == "string" and type(value) == "number",
                "LibForeverGear.RegisterRace: modifiers must map strings to numbers")
        end
    end
    state.races[raceID] = info
end

-- Providers ----------------------------------------------------------------
-- Extra data sources can be layered on top of the embedded tables. Providers
-- are consulted newest first; the first non-nil GetCandidates result wins.

local providers = {}

function Lib.RegisterProvider(name, provider)
    assert(type(name) == "string" and name ~= "", "LibForeverGear.RegisterProvider: name must be a string")
    assert(type(provider) == "table" and type(provider.GetCandidates) == "function",
        "LibForeverGear.RegisterProvider: provider.GetCandidates function expected")
    for _, existing in ipairs(providers) do
        assert(existing.name ~= name,
            "LibForeverGear.RegisterProvider: provider already registered: " .. name)
    end
    providers[#providers + 1] = { name = name, provider = provider }
end

function Lib.GetProviderNames()
    local names = {}
    for index, entry in ipairs(providers) do
        names[index] = entry.name
    end
    return names
end

Lib.RegisterProvider("embedded", {
    GetCandidates = function(classID, specKey, bracketKey)
        local byClass = state.candidates[classID]
        local bySpec = byClass and byClass[specKey]
        return bySpec and bySpec[bracketKey] or nil
    end,
})

-- Queries ------------------------------------------------------------------

function Lib.GetClassInfo(classID)
    return state.classes[classID]
end

function Lib.GetSpecs(classID)
    local info = state.classes[classID]
    return info and info.specs or nil
end

function Lib.GetSpecInfo(classID, specKey)
    local specs = Lib.GetSpecs(classID)
    return specs and specs[specKey] or nil
end

-- Returns slot -> ranked entry list for a class/spec/bracket, or nil.
function Lib.GetCandidates(classID, specKey, bracketKey)
    if type(classID) ~= "number" or type(specKey) ~= "string" or type(bracketKey) ~= "string" then
        return nil
    end
    for index = #providers, 1, -1 do
        local found = providers[index].provider.GetCandidates(classID, specKey, bracketKey)
        if found ~= nil then
            return found
        end
    end
    return nil
end

function Lib.GetSlotCandidates(classID, specKey, bracketKey, slotKey)
    local bySlot = Lib.GetCandidates(classID, specKey, bracketKey)
    if not bySlot then
        return nil
    end
    return bySlot[slotKey]
end

-- Level-aware lookup: resolves the bracket for `level` and keeps only entries
-- whose requiredLevel is at or below `level`. With slotKey, returns a list;
-- without it, returns slot -> list.
function Lib.GetCandidatesForLevel(classID, specKey, level, slotKey)
    local bracket = Lib.GetBracket(level)
    if not bracket then
        return nil
    end
    local bySlot = Lib.GetCandidates(classID, specKey, bracket.key)
    if not bySlot then
        return nil
    end
    local function collect(list)
        local filtered = {}
        for _, entry in ipairs(list) do
            if entry.reqLevel <= level then
                filtered[#filtered + 1] = entry
            end
        end
        return filtered
    end
    if slotKey ~= nil then
        local list = bySlot[slotKey]
        if not list then
            return nil
        end
        return collect(list)
    end
    local out = {}
    for _, slot in ipairs(Lib.SLOTS) do
        if bySlot[slot] then
            out[slot] = collect(bySlot[slot])
        end
    end
    for slot, list in pairs(bySlot) do
        if out[slot] == nil then
            out[slot] = collect(list)
        end
    end
    return out
end

-- Cumulative eligible gear, keeping GetCandidatesForLevel's original
-- bracket-local contract for library consumers. Re-score older candidates
-- against current bracket weights when those weights differ.
function Lib.GetEligibleCandidates(classID, specKey, level, slotKey)
    local bracket = Lib.GetBracket(level)
    local current = bracket and Lib.GetCandidates(classID, specKey, bracket.key)
    if not current then return nil end
    local weights = Lib.GetWeights(classID, specKey, bracket.key)
    if not weights then return nil end
    local function sameWeights(a, b)
        if not a or not b then return false end
        for k, v in pairs(a) do if b[k] ~= v then return false end end
        for k, v in pairs(b) do if a[k] ~= v then return false end end
        return true
    end
    local sources = {}
    -- Prefer the current provider/bracket entry if IDs overlap.
    for index = #Lib.BRACKETS, 1, -1 do
        local source = Lib.BRACKETS[index]
        if source.min <= level then
            local data = Lib.GetCandidates(classID, specKey, source.key)
            if data then
                sources[#sources + 1] = { data = data,
                    rescore = not sameWeights(weights, Lib.GetWeights(classID, specKey, source.key)) }
            end
        end
    end
    local function collect(slot)
        local result, seen = {}, {}
        local exists = false
        for _, source in ipairs(sources) do
            local list = source.data[slot]
            if list then
                exists = true
                for _, entry in ipairs(list) do
                    if entry.reqLevel <= level and not seen[entry.id] then
                        seen[entry.id] = true
                        local candidate = copyTable(entry)
                        if source.rescore then
                            local score = Lib.ScoreRecord(entry, weights, slot)
                            candidate.score = tonumber(string.format("%.2f", score))
                        end
                        result[#result + 1] = candidate
                    end
                end
            end
        end
        if not exists then return nil end
        table.sort(result, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            if a.reqLevel ~= b.reqLevel then return a.reqLevel < b.reqLevel end
            return a.id < b.id
        end)
        for rank, candidate in ipairs(result) do candidate.rank = rank end
        return result
    end
    if slotKey then return collect(slotKey) end
    local result = {}
    for _, slot in ipairs(Lib.SLOTS) do result[slot] = collect(slot) end
    return result
end

local function buildItemIndex()
    local index = {}
    for classID, bySpec in pairs(state.candidates) do
        for specKey, byBracket in pairs(bySpec) do
            for bracketKey, bySlot in pairs(byBracket) do
                for slot, entries in pairs(bySlot) do
                    for _, entry in ipairs(entries) do
                        local item = index[entry.id]
                        if not item then
                            item = {
                                id = entry.id,
                                name = entry.name,
                                reqLevel = entry.reqLevel,
                                itemLevel = entry.itemLevel,
                                quality = entry.quality,
                                uses = {},
                            }
                            index[entry.id] = item
                        end
                        item.uses[#item.uses + 1] = {
                            classID = classID,
                            specKey = specKey,
                            bracketKey = bracketKey,
                            slot = slot,
                            rank = entry.rank,
                            score = entry.score,
                        }
                    end
                end
            end
        end
    end
    for _, item in pairs(index) do
        table.sort(item.uses, function(a, b)
            if a.classID ~= b.classID then return a.classID < b.classID end
            if a.specKey ~= b.specKey then return a.specKey < b.specKey end
            if a.bracketKey ~= b.bracketKey then return a.bracketKey < b.bracketKey end
            if a.slot ~= b.slot then return a.slot < b.slot end
            return a.rank < b.rank
        end)
    end
    state.itemIndex = index
end

-- Reverse lookup for seller tools: where an item appears and its best rank.
function Lib.GetItem(itemID)
    if type(itemID) ~= "number" then
        return nil
    end
    if not state.itemIndex then
        buildItemIndex()
    end
    return state.itemIndex[itemID]
end

function Lib.GetWeights(classID, specKey, bracketKey)
    local byClass = state.weights[classID]
    local bySpec = byClass and byClass[specKey]
    local weights = bySpec and bySpec[bracketKey]
    if not weights then
        return nil
    end
    return copyTable(weights)
end

-- Race modifier layer: multiplies the spec weights for that race. Returns nil
-- when the race, class, spec, or bracket is unknown or the race cannot be the class.
function Lib.GetAdjustedWeights(classID, specKey, bracketKey, raceID)
    local weights = Lib.GetWeights(classID, specKey, bracketKey)
    if not weights then
        return nil
    end
    if raceID == nil then
        return weights
    end
    if not Lib.RaceSupportsClass(raceID, classID) then
        return nil
    end
    local modifiers = state.races[raceID].modifiers
    if modifiers then
        for key, multiplier in pairs(modifiers) do
            if weights[key] ~= nil then
                weights[key] = weights[key] * multiplier
            end
        end
    end
    return weights
end

function Lib.GetConsumables(classID, role, bracketKey, level)
    local bracket = bracketByKey[bracketKey]
    if not bracket then
        return nil
    end
    local maxLevel = bracket.max
    if level ~= nil then
        if type(level) ~= "number" then
            return nil
        end
        if level < maxLevel then
            maxLevel = level
        end
    end
    if role == "ALL" then
        role = nil
    end
    local out = {}
    for _, id in ipairs(state.consumables) do
        local entry = state.consumableIndex[id]
        local matches = entry.reqLevel <= maxLevel
        if matches and role ~= nil and entry.roles ~= nil and #entry.roles > 0 then
            matches = false
            for _, candidateRole in ipairs(entry.roles) do
                if candidateRole == role or candidateRole == "ALL" then
                    matches = true
                    break
                end
            end
        end
        if matches and classID ~= nil and entry.classes ~= nil and #entry.classes > 0 then
            matches = false
            for _, candidateClass in ipairs(entry.classes) do
                if candidateClass == classID then
                    matches = true
                    break
                end
            end
        end
        if matches then
            out[#out + 1] = entry
        end
    end
    return out
end

function Lib.GetConsumable(itemID)
    if type(itemID) ~= "number" then
        return nil
    end
    return state.consumableIndex[itemID]
end

function Lib.GetConsumableIDs()
    local ids = {}
    for index, id in ipairs(state.consumables) do
        ids[index] = id
    end
    return ids
end

-- Races --------------------------------------------------------------------

function Lib.GetRace(raceID)
    return state.races[raceID]
end

function Lib.GetRaceModifiers(raceID)
    local race = state.races[raceID]
    if not race then
        return nil
    end
    return copyTable(race.modifiers or {})
end

function Lib.RaceSupportsClass(raceID, classID)
    local race = state.races[raceID]
    if not race then
        return false
    end
    for _, supported in ipairs(race.classes) do
        if supported == classID then
            return true
        end
    end
    return false
end

function Lib.GetRaceIDs()
    local ids = {}
    for raceID in pairs(state.races) do
        ids[#ids + 1] = raceID
    end
    table.sort(ids)
    return ids
end

function Lib.GetRacesForClass(classID)
    local ids = {}
    for _, raceID in ipairs(Lib.GetRaceIDs()) do
        if Lib.RaceSupportsClass(raceID, classID) then
            ids[#ids + 1] = raceID
        end
    end
    return ids
end
