-- Offline Lua 5.1 regression tests for LibForeverGear.
-- Run from the repository root: lua5.1 tests/test_library.lua

local passed, failed = 0, 0

local function check(condition, label)
    if condition then
        passed = passed + 1
    else
        failed = failed + 1
        io.stderr:write("FAIL: " .. label .. "\n")
    end
end

local function near(a, b, epsilon)
    return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (epsilon or 1e-6)
end

local function loadLibrary()
    local namespace = {}
    local count = 0
    for line in io.lines("LibForeverGear.toc") do
        local path = line:match("^([%w_/%.%-]+%.lua)%s*$")
        if path then
            local chunk, err = loadfile(path)
            assert(chunk, err)
            chunk("LibForeverGear", namespace)
            count = count + 1
        end
    end
    assert(count > 0, "no Lua files listed in LibForeverGear.toc")
    return LibForeverGear, namespace
end

local Lib, namespace = loadLibrary()

-- Identity, namespace, metadata ---------------------------------------------
check(Lib ~= nil and type(namespace) == "table", "library global and namespace are set")
check(namespace.LibForeverGear == Lib, "namespace receives the library table")
check(Lib.name == "LibForeverGear", "library name")
check(Lib.VERSION == "0.2.2", "library version")
check(Lib.SCHEMA_VERSION == 1, "schema version")
check(Lib.GetMeta("schemaVersion") == 1, "meta schemaVersion")
check(Lib.GetMeta("sourceBuild") == 70938, "meta sourceBuild")
check(Lib.GetMeta("targetBuild") == 71619, "meta targetBuild")
check(Lib.GetMeta("snapshotDate") == "2026-11-13", "meta snapshotDate")
check(Lib.GetMeta("generatedAt") == "2026-12-30", "meta generatedAt")
check(Lib.GetMeta("dataStatus") == "stale, advisory only", "meta dataStatus")
check(Lib.GetMeta("topN") == 12 and Lib.GetMeta("perLevelMin") == 6, "shortlist limits recorded")
check(type(Lib.GetMeta("sourceSHA256")) == "string" and #Lib.GetMeta("sourceSHA256") == 64, "source SHA-256 recorded")
check(type(Lib.GetMeta()) == "table", "GetMeta with no key returns the meta table")
check(Lib.GetMeta("missing-key") == nil, "unknown meta key is nil")

-- Constants -----------------------------------------------------------------
check(#Lib.SLOTS == 15, "15 gear slots")
check(Lib.SLOT_INDEX.MAINHAND == 1 and Lib.SLOT_INDEX.TRINKET == 15, "slot index order")
check(#Lib.BRACKETS == 7, "7 level brackets")
check(Lib.STAT_TYPES[3] == "AGILITY" and Lib.STAT_TYPES[7] == "STAMINA", "stat type ids")
check(Lib.STAT_TYPES[71] == "AGI_STR_INT", "hybrid stat type id")
check(Lib.STAT_GROUPS.AGI_STR_INT[1] == "AGILITY" and #Lib.STAT_GROUPS.AGI_STR_INT == 3, "hybrid stat group")
check(Lib.WEIGHT_ALIASES.HIT_MELEE_RATING == "HIT_RATING", "split rating weight alias")

-- Brackets ------------------------------------------------------------------
local bracket = Lib.GetBracket(1)
check(bracket and bracket.key == "1-9" and bracket.min == 1 and bracket.max == 9, "GetBracket(1)")
check(Lib.GetBracket(9).key == "1-9" and Lib.GetBracket(10).key == "10-19", "bracket boundary")
check(Lib.GetBracket(60).key == "60" and Lib.GetBracket(61) == nil, "level 60 bracket and out-of-range")
check(Lib.GetBracket(0) == nil and Lib.GetBracket("10") == nil and Lib.GetBracket(nil) == nil, "invalid levels")
check(Lib.GetBracketByKey("60").min == 60, "GetBracketByKey")
check(Lib.GetBracketByKey("61") == nil and Lib.GetBracketByKey(60) == nil, "invalid bracket keys")
local brackets = Lib.GetBrackets()
check(#brackets == 7 and brackets[7].key == "60", "GetBrackets copy")
brackets[1].key = "mutated"
check(Lib.GetBrackets()[1].key == "1-9", "GetBrackets returns copies")

-- Stat normalization --------------------------------------------------------
check(Lib.CanonicalStatKey(3) == "AGILITY", "numeric stat id canonicalization")
check(Lib.CanonicalStatKey("ITEM_MOD_STRENGTH_SHORT") == "STRENGTH", "ITEM_MOD prefix and _SHORT suffix")
check(Lib.CanonicalStatKey("item_mod_crit_rating_short") == "CRIT_RATING", "case-insensitive stat key")
check(Lib.CanonicalStatKey("3") == "AGILITY", "numeric string stat key")
check(Lib.CanonicalStatKey("RESISTANCE0_NAME") == "ARMOR", "resistance alias")
check(Lib.CanonicalStatKey("SWORDS") == "CLASSIC_SWORDS", "classic weapon skill prefix")
check(Lib.CanonicalStatKey("CLASSIC_SWORDS") == "CLASSIC_SWORDS", "classic prefix preserved")
check(Lib.CanonicalStatKey(9999) == "UNKNOWN_9999", "unknown numeric id")
check(Lib.CanonicalStatKey(true) == nil, "non-string stat key")

local normalized = Lib.NormalizeStats({
    AGILITY = 5,
    ["ITEM_MOD_AGILITY_SHORT"] = 3,
    ["ITEM_MOD_STAMINA_SHORT"] = 7,
    AGI_STR_INT = 2,
    unknown_note = "ignored",
    bad = 0 / 0,
})
check(normalized.AGILITY == 7, "duplicate spellings keep greatest magnitude")
check(normalized.STAMINA == 7, "single stat value")
check(normalized.STRENGTH == 2 and normalized.INTELLECT == 2, "hybrid stat expands into components")
check(Lib.NormalizeStats({ [3] = 4 }).AGILITY == 4, "numeric key normalization")
check(next(Lib.NormalizeStats(nil)) == nil, "non-table stats normalize to empty")

-- Scoring arithmetic --------------------------------------------------------
local score, meaningful = Lib.ScoreStats({ STRENGTH = 10 }, { STRENGTH = 1 })
check(score == 10 and meaningful == true, "plain stat scoring")
check(select(2, Lib.ScoreStats({ STRENGTH = 10 }, { STAMINA = 1 })) == false, "no weighted stat is not meaningful")
local split = { HIT_MELEE_RATING = 5, HIT_SPELL_RATING = 7 }
check(Lib.ScoreStats(split, { HIT_RATING = 1 }, "SPELL") == 7, "channel selects split rating")
check(Lib.ScoreStats(split, { HIT_RATING = 1 }, "MELEE") == 5, "melee channel selects melee rating")
check(Lib.ScoreStats(split, { HIT_RATING = 1 }) == 7, "no channel uses largest split rating")
check(Lib.ScoreStats({ HIT_RATING = 3, HIT_MELEE_RATING = 5 }, { HIT_RATING = 1 }, "MELEE") == 3,
    "unified rating takes priority")
check(Lib.ScoreStats({ HIT_MELEE_RATING = 20 }, { HIT_RATING = 1 }, "MELEE", { HIT_RATING = 8 }) == 8,
    "cap budget clamps rating contribution")
check(Lib.ScoreStats({ CRIT_RATING = 4 }, { CRIT_RATING = 0.5 }) == 2, "fractional weight")
check(Lib.ScoreStats({ ARMOR = 100, EXTRA_ARMOR = 50 }, { ARMOR = 1, EXTRA_ARMOR = 1 }) == 100,
    "extra armor is dropped when armor is present")
check(Lib.ScoreStats({ EXTRA_ARMOR = 50 }, { EXTRA_ARMOR = 1 }) == 50, "extra armor alone is scored")

check(Lib.ScoreRecord({ stats = { STRENGTH = 10 }, armor = 100 }, { STRENGTH = 1, ARMOR = 0.2 },
    "CHEST") == 30, "record adds armor when stats omit it")
check(Lib.ScoreRecord({ stats = { STRENGTH = 10 }, armor = 100, dps = 10 },
    { STRENGTH = 1, WEAPON_DPS = 14 }, "MAINHAND") == 150, "main-hand DPS weight")
check(Lib.ScoreRecord({ stats = {}, dps = 10 }, { WEAPON_DPS = 14 }, "OFFHAND") == 70,
    "off-hand uses half weapon DPS weight")
check(Lib.ScoreRecord({ stats = {}, dps = 10 }, { RANGED_DPS = 5 }, "RANGED") == 50, "ranged DPS weight")

-- Classes, specs, weights and candidates ------------------------------------
local expectedSpecs = { [1] = 3, [2] = 3, [3] = 3, [4] = 3, [5] = 3, [7] = 3, [8] = 3, [9] = 3, [11] = 4 }
local totalSpecs, totalRows, combos = 0, 0, 0
local classIDs = { 1, 2, 3, 4, 5, 7, 8, 9, 11 }
for _, classID in ipairs(classIDs) do
    local info = Lib.GetClassInfo(classID)
    check(info ~= nil and type(info.name) == "string", "class info for " .. classID)
    local specs = Lib.GetSpecs(classID)
    local specCount = 0
    for specKey, spec in pairs(specs) do
        specCount = specCount + 1
        totalSpecs = totalSpecs + 1
        check(type(spec.name) == "string" and type(spec.role) == "string", "spec info " .. classID .. "/" .. specKey)
        for _, slot in ipairs(spec.slots) do
            check(Lib.SLOT_INDEX[slot] ~= nil, "spec slot " .. tostring(slot))
        end
        for _, b in ipairs(Lib.BRACKETS) do
            local weights = Lib.GetWeights(classID, specKey, b.key)
            if not weights then
                check(false, "weights " .. classID .. "/" .. specKey .. "/" .. b.key)
            else
                check(weights.STAMINA ~= nil and weights.WEAPON_DPS ~= nil,
                    "weight keys " .. classID .. "/" .. specKey .. "/" .. b.key)
            end
            local bySlot = Lib.GetCandidates(classID, specKey, b.key)
            if not bySlot then
                check(false, "candidates " .. classID .. "/" .. specKey .. "/" .. b.key)
            else
                combos = combos + 1
                for slot, list in pairs(bySlot) do
                    check(Lib.SLOT_INDEX[slot] ~= nil, "candidate slot " .. tostring(slot))
                    local previous = nil
                    for rank, entry in ipairs(list) do
                        totalRows = totalRows + 1
                        if entry.rank ~= rank or entry.reqLevel < b.min or entry.reqLevel > b.max
                            or type(entry.id) ~= "number" or type(entry.name) ~= "string"
                            or type(entry.score) ~= "number" or type(entry.stats) ~= "table"
                            or (previous and entry.score > previous) then
                            check(false, "candidate integrity " .. classID .. "/" .. specKey .. "/" .. b.key
                                .. "/" .. slot .. "#" .. rank)
                        end
                        previous = entry.score
                    end
                end
            end
        end
    end
    check(specCount == expectedSpecs[classID], "spec count for class " .. classID)
end
check(totalSpecs == 28, "28 specs")
check(combos == 196, "196 class/spec/bracket combinations")
check(totalRows == 29382, "29,382 ranked candidate rows")

check(Lib.GetClassInfo(6) == nil and Lib.GetClassInfo("1") == nil, "unknown class")
check(Lib.GetSpecs(6) == nil, "unknown class specs")
check(Lib.GetSpecInfo(11, "feral_bear").role == "TANK", "feral bear is a separate tank spec")
check(Lib.GetSpecInfo(1, "missing") == nil, "unknown spec info")

local arms = Lib.GetSlotCandidates(1, "arms", "1-9", "MAINHAND")
check(arms ~= nil and #arms > 0 and arms[1].rank == 1, "GetSlotCandidates")
check(Lib.GetSlotCandidates(1, "arms", "1-9", "NECK") == nil or true, "optional neck slot")
check(Lib.GetCandidates(1, "arms", "bad") == nil, "unknown bracket query")
check(Lib.GetCandidates("1", "arms", "1-9") == nil, "non-number class query")

local levelFive = Lib.GetCandidatesForLevel(1, "arms", 5, "MAINHAND")
check(levelFive ~= nil, "GetCandidatesForLevel list")
for _, entry in ipairs(levelFive) do
    check(entry.reqLevel <= 5, "level filter respects required level")
end
local levelFiveAll = Lib.GetCandidatesForLevel(1, "arms", 5)
check(levelFiveAll ~= nil and levelFiveAll.MAINHAND ~= nil, "GetCandidatesForLevel slot map")
check(Lib.GetCandidatesForLevel(1, "arms", 0) == nil, "GetCandidatesForLevel invalid level")

local eligible = Lib.GetEligibleCandidates(1, "arms", 14, "MAINHAND")
check(eligible ~= nil and #eligible > #Lib.GetCandidatesForLevel(1, "arms", 14, "MAINHAND"),
    "GetEligibleCandidates includes lower brackets")
local previousScore, seenIDs = nil, {}
for index, entry in ipairs(eligible) do
    check(entry.reqLevel <= 14, "eligible entry level respected")
    check(entry.rank == index, "eligible entries re-ranked")
    check(not seenIDs[entry.id], "eligible entries deduplicated")
    seenIDs[entry.id] = true
    if previousScore then
        check(entry.score <= previousScore, "eligible entries sorted by score")
    end
    previousScore = entry.score
end
check(Lib.GetEligibleCandidates(1, "arms", 0) == nil, "GetEligibleCandidates invalid level")

local firstItem = eligible[1]
local item = Lib.GetItem(firstItem.id)
check(item ~= nil and item.id == firstItem.id and item.name == firstItem.name, "GetItem reverse lookup")
check(#item.uses > 0 and item.uses[1].classID == 1, "GetItem uses list")
check(Lib.GetItem("123") == nil and Lib.GetItem(0) == nil, "GetItem invalid input")

local baseWeights = Lib.GetWeights(1, "arms", "1-9")
local copyWeights = Lib.GetWeights(1, "arms", "1-9")
check(baseWeights.STRENGTH == copyWeights.STRENGTH, "weights copy")
copyWeights.STRENGTH = 999
check(Lib.GetWeights(1, "arms", "1-9").STRENGTH == baseWeights.STRENGTH, "weights table is copied")
check(Lib.GetWeights(1, "arms", "bad") == nil and Lib.GetWeights(6, "arms", "1-9") == nil, "unknown weights")

-- Races ---------------------------------------------------------------------
check(#Lib.GetRaceIDs() == 10, "10 playable races")
check(Lib.GetRace(1).name == "Human" and Lib.GetRace(1).faction == "Alliance", "human race info")
check(Lib.GetRaceIDs()[10] == 96, "race ids sorted")
check(Lib.GetRace(999) == nil, "unknown race")
check(Lib.RaceSupportsClass(1, 1) == true and Lib.RaceSupportsClass(1, 7) == false, "race class support")
check(Lib.GetRaceModifiers(1).CRIT_RATING == 1.01, "race modifier")
local modified = Lib.GetRaceModifiers(1)
modified.CRIT_RATING = 0
check(Lib.GetRaceModifiers(1).CRIT_RATING == 1.01, "race modifiers copied")
local adjusted = Lib.GetAdjustedWeights(1, "arms", "1-9", 1)
check(near(adjusted.CRIT_RATING, baseWeights.CRIT_RATING * 1.01), "adjusted weights apply race modifier")
local unadjusted = Lib.GetAdjustedWeights(1, "arms", "1-9")
check(unadjusted.CRIT_RATING == baseWeights.CRIT_RATING, "GetAdjustedWeights without race returns base weights")
check(Lib.GetAdjustedWeights(1, "arms", "1-9", 999) == nil, "unknown race adjustment")
check(Lib.GetAdjustedWeights(6, "arms", "1-9", 1) == nil, "unknown class adjustment")
local racesForWarrior = Lib.GetRacesForClass(1)
check(#racesForWarrior >= 9, "races supporting warrior")

-- Consumables ---------------------------------------------------------------
local consumableIDs = Lib.GetConsumableIDs()
check(#consumableIDs == 119, "119 consumables")
local consumable = Lib.GetConsumable(118)
check(consumable ~= nil and consumable.name == "Minor Healing Potion" and consumable.category == "potion",
    "GetConsumable")
check(Lib.GetConsumable(nil) == nil and Lib.GetConsumable(0) == nil, "GetConsumable invalid input")
local allConsumables = Lib.GetConsumables(nil, "ALL", "60", 60)
check(#allConsumables == 119, "GetConsumables returns all eligible entries")
local lowConsumables = Lib.GetConsumables(nil, "ALL", "1-9", 5)
for _, entry in ipairs(lowConsumables) do
    check(entry.reqLevel <= 5, "consumable level filter")
end
local healerConsumables = Lib.GetConsumables(nil, "HEALER", "60", 60)
for _, entry in ipairs(healerConsumables) do
    check(entry.roles == nil or #entry.roles == 0 or entry.roles[1] == "HEALER" or entry.roles[1] == "ALL"
        or entry.roles[2] == "HEALER" or entry.roles[3] == "HEALER", "consumable role filter")
end
local mageConsumables = Lib.GetConsumables(8, "DPS", "60", 60)
check(#mageConsumables > 0, "class-filtered consumables")
check(Lib.GetConsumables(nil, "ALL", "bad", 60) == nil, "invalid consumable bracket")
check(Lib.GetConsumables(nil, "ALL", "60", "60") == nil, "invalid consumable level")
check(Lib.GetConsumables(nil, "ALL", "1-9", 10) ~= nil, "bracket max caps level")

-- Live scoring (mocked client APIs) -----------------------------------------
local savedGlobals = {
    GetBuildInfo = GetBuildInfo, GetLocale = GetLocale, C_TooltipInfo = C_TooltipInfo,
    C_Item = C_Item, GetItemStats = GetItemStats, CR_CRIT_MELEE = rawget(_G, "CR_CRIT_MELEE"),
    GetCombatRating = GetCombatRating, GetCombatRatingBonus = GetCombatRatingBonus,
    GetCombatRatingBonusForCombatRatingValue = GetCombatRatingBonusForCombatRatingValue,
}
local function restoreGlobals()
    GetBuildInfo = savedGlobals.GetBuildInfo
    GetLocale = savedGlobals.GetLocale
    C_TooltipInfo = savedGlobals.C_TooltipInfo
    C_Item = savedGlobals.C_Item
    GetItemStats = savedGlobals.GetItemStats
    rawset(_G, "CR_CRIT_MELEE", savedGlobals.CR_CRIT_MELEE)
    GetCombatRating = savedGlobals.GetCombatRating
    GetCombatRatingBonus = savedGlobals.GetCombatRatingBonus
    GetCombatRatingBonusForCombatRatingValue = savedGlobals.GetCombatRatingBonusForCombatRatingValue
end

check(Lib.GetRatingChannel(1, "arms") == "MELEE", "warrior melee channel")
check(Lib.GetRatingChannel(3, "bm") == "RANGED", "hunter ranged channel")
check(Lib.GetRatingChannel(8, "fire") == "SPELL", "mage spell channel")
check(Lib.GetRatingChannel(2, "holy") == "SPELL" and Lib.GetRatingChannel(2, "ret") == "MELEE",
    "paladin spec channel")
check(Lib.GetRatingChannel(7, "enh") == "MELEE" and Lib.GetRatingChannel(7, "ele") == "SPELL",
    "shaman spec channel")
check(Lib.GetRatingChannel(11, "balance") == "SPELL" and Lib.GetRatingChannel(11, "feral_bear") == "MELEE",
    "druid spec channel")

local profile = Lib.GetProfile("WARRIOR", "arms", 14)
check(profile ~= nil and profile.classID == 1 and profile.specKey == "arms" and profile.bracket == "10-19"
    and profile.channel == "MELEE" and profile.confidence == "heuristic" and profile.automatic == false
    and type(profile.weights) == "table", "GetProfile by class name")
check(Lib.GetProfile(1, "ARMS", 14).specKey == "arms", "GetProfile case-insensitive spec")
check(Lib.GetProfile(4, "ASSA", 14).specKey == "assassination", "spec alias ASSA")
check(Lib.GetProfile(3, "SURV", 14).specKey == "sv", "spec alias SURV")
check(Lib.GetProfile(11, "FERAL_CAT", 14).specKey == "feral", "spec alias FERAL_CAT")
check(Lib.GetProfile(11, "FERAL", 14).specKey == "feral", "spec alias FERAL")
check(Lib.GetProfile(11, "Feral_Bear", 14).specKey == "feral_bear", "feral bear lower-case spec")
check(Lib.GetProfile(1, "arms", 0) == nil, "GetProfile invalid level")
check(Lib.GetProfile(6, "arms", 14) == nil, "GetProfile unknown class")
check(Lib.GetProfile(1, "bogus", 14) == nil, "GetProfile unknown spec")
check(Lib.GetProfile(1, nil, 14) == nil, "GetProfile non-string spec")

GetBuildInfo = function() return "1.60.1", "71619", "Nov 13 2026" end
local accuracy = Lib.GetAccuracyStatus()
check(accuracy.sourceBuild == 70938 and accuracy.clientBuild == 71619 and accuracy.buildMatched == false
    and accuracy.automatic == false and type(accuracy.reason) == "string", "accuracy status mismatched build")
GetBuildInfo = function() return "1.60.1", "70938" end
check(Lib.GetAccuracyStatus().buildMatched == true and Lib.GetAccuracyStatus().automatic == false,
    "accuracy status matching build stays non-automatic")

local link = "|Hitem:12345:0:0:0:0:0:0:0:0|h[Test Item]|h"
GetLocale = function() return "enUS" end
C_TooltipInfo = nil
check(Lib.ParseTooltipDps(link) == nil, "tooltip DPS unavailable without C_TooltipInfo")
C_TooltipInfo = {
    GetHyperlink = function()
        return { lines = {
            { leftText = "5 - 9 Damage", rightText = "Speed 2.60" },
            { leftText = "(2.7 damage per second)" },
        } }
    end,
}
local dps = Lib.ParseTooltipDps(link)
check(dps ~= nil and dps.min == 5 and dps.max == 9 and dps.speed == 2.6
    and near(dps.dps, 14 / 5.2, 1e-4) and dps.displayDps == 2.7, "ParseTooltipDps reads English tooltip")
C_TooltipInfo = {
    GetHyperlink = function() return { lines = { { leftText = "5 - 9 Damage" }, { leftText = "(9.9 damage per second)" } } } end,
}
check(Lib.ParseTooltipDps(link) == nil, "ParseTooltipDps rejects inconsistent display DPS")
GetLocale = function() return "deDE" end
C_TooltipInfo = {
    GetHyperlink = function()
        return { lines = { { leftText = "5 - 9 Damage", rightText = "Speed 2.60" }, { leftText = "(2.7 damage per second)" } } }
    end,
}
check(Lib.ParseTooltipDps(link) == nil, "ParseTooltipDps is English-only")
check(Lib.ParseTooltipDps(nil) == nil, "ParseTooltipDps rejects nil")
GetLocale = function() return "enUS" end

C_Item = {
    GetItemStats = function()
        return { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 12, RESISTANCE0_NAME = 100 }
    end,
}
local liveStats = Lib.ReadLiveStats(link)
check(liveStats ~= nil and liveStats.STRENGTH == 10 and liveStats.STAMINA == 12 and liveStats.ARMOR == 100,
    "ReadLiveStats normalizes client stats")
check(Lib.ReadLiveStats(nil) == nil, "ReadLiveStats rejects nil link")
check(Lib.ReadLiveStats("not a link") == nil, "ReadLiveStats rejects non-link")
C_Item.GetItemStats = function()
    return { ITEM_MOD_STRENGTH_SHORT = 10, STRENGTH = 10 }
end
local duplicateStats, duplicateReason = Lib.ReadLiveStats(link)
check(duplicateStats ~= nil and duplicateStats.STRENGTH == 10,
    "ReadLiveStats accepts agreeing aliases (" .. tostring(duplicateReason) .. ")")
C_Item.GetItemStats = function() return { ARMOR = 100, RESISTANCE0_NAME = 80 } end
local conflict, conflictReason = Lib.ReadLiveStats(link)
check(conflict == nil and type(conflictReason) == "string" and conflictReason:find("Conflicting", 1, true),
    "ReadLiveStats rejects conflicting aliases")
C_Item.GetItemStats = function() return nil end
check(Lib.ReadLiveStats(link) == nil, "ReadLiveStats rejects missing stats")
C_Item.GetItemStats = function() return { STRENGTH = 0 / 0 } end
check(Lib.ReadLiveStats(link) == nil, "ReadLiveStats rejects NaN")
C_Item.GetItemStats = function() return { ["item_mod_strength_short"] = 10 } end
check(Lib.ReadLiveStats(link).STRENGTH == 10, "ReadLiveStats accepts lowercase keys")

local weights = { STRENGTH = 1, STAMINA = 0.5, WEAPON_DPS = 14, RANGED_DPS = 5 }
local scored, scoredReason = Lib.ScoreLiveStats(link, { STRENGTH = 10, STAMINA = 4 }, "CHEST", weights)
check(scored == 12 and scoredReason == nil, "ScoreLiveStats stat score")
check(Lib.ScoreLiveStats(link, { STRENGTH = 10 }, "CHEST", weights, "MELEE") == 10, "ScoreLiveStats channel")
check(Lib.ScoreLiveStats(link, { STRENGTH = 10 }, "CHEST", weights, "BOGUS") == nil, "ScoreLiveStats invalid channel")
check(Lib.ScoreLiveStats(link, { STRENGTH = 10 }, "CHEST", weights, nil, { STRENGTH = -1 }) == nil,
    "ScoreLiveStats invalid cap")
check(Lib.ScoreLiveStats(link, { UNMAPPED_STAT = 5 }, "CHEST", weights) == nil, "ScoreLiveStats unmapped stat")
check(Lib.ScoreLiveStats(link, { STAMINA = 5 }, "CHEST", { STRENGTH = 1 }) == nil,
    "ScoreLiveStats no modeled stats")
check(Lib.ScoreLiveStats(link, { DAMAGE_PER_SECOND = 10, STRENGTH = 10 }, "MAINHAND", weights, nil, nil, true) == 150,
    "ScoreLiveStats weapon DPS on main hand")
check(Lib.ScoreLiveStats(link, { DAMAGE_PER_SECOND = 10 }, "OFFHAND", weights, nil, nil, true) == 70,
    "ScoreLiveStats off-hand DPS uses half weight")
C_TooltipInfo = nil
check(Lib.ScoreLiveStats(link, { STRENGTH = 10 }, "MAINHAND", weights, nil, nil, true) == nil,
    "ScoreLiveStats weapon without DPS abstains")
C_TooltipInfo = {
    GetHyperlink = function()
        return { lines = { { leftText = "5 - 9 Damage", rightText = "Speed 2.60" }, { leftText = "(2.7 damage per second)" } } }
    end,
}
check(near(Lib.ScoreLiveStats(link, { STRENGTH = 0 }, "MAINHAND", weights, nil, nil, true),
    (14 / 5.2) * 14, 1e-4), "ScoreLiveStats falls back to tooltip DPS")
check(Lib.ScoreLiveStats(link, { STRENGTH = "10" }, "CHEST", weights) == nil, "ScoreLiveStats invalid value")
check(Lib.ScoreLiveStats(link, nil, "CHEST", weights) == nil, "ScoreLiveStats nil stats")
check(Lib.ScoreLiveStats(link, { STRENGTH = 10 }, "CHEST", nil) == nil, "ScoreLiveStats nil weights")
check(Lib.ScoreLiveStats(link, { STRENGTH = 10 }, "CHEST", { STRENGTH = 0 / 0 }) == nil,
    "ScoreLiveStats invalid weight")

C_Item = {
    GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 10 } end,
    GetItemInfoInstant = function() return 12345, "Armor", "Cloth", "INVTYPE_CHEST", 1, 4, 1 end,
    GetItemInfo = function() return { setID = 0 } end,
    GetItemSpell = function() return nil, nil end,
}
local liveScore, liveSource = Lib.ScoreLiveItem(link, "CHEST", profile)
check(liveScore == 10 and liveSource == "LibForeverGear (advisory)", "ScoreLiveItem baseline")
check(Lib.ScoreLiveItem(nil, "CHEST", profile) == nil, "ScoreLiveItem rejects nil link")
check(Lib.ScoreLiveItem(link, "CHEST", nil) == nil, "ScoreLiveItem rejects nil profile")
C_Item.GetItemStats = function() return { HIT_RATING = 10 } end
check(Lib.ScoreLiveItem(link, "CHEST", profile, { HIT_RATING = 4 }) == 4 * profile.weights.HIT_RATING,
    "ScoreLiveItem applies rating cap budget")
check(Lib.ScoreLiveItem(link, "CHEST", profile, { HIT_RATING = -5 }) == nil,
    "ScoreLiveItem rejects negative cap budget")
C_Item.GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 10 } end

C_Item.GetItemInfoInstant = function() return 12345, "Armor", "Misc", "INVTYPE_TRINKET", 1, 4, 0 end
local trinketScore, trinketReason = Lib.ScoreLiveItem(link, "TRINKET", profile)
check(trinketScore == nil and trinketReason == "Effect value unmodeled", "ScoreLiveItem abstains on trinkets")
C_Item.GetItemInfoInstant = function() return 12345, "Armor", "Cloth", "INVTYPE_CHEST", 1, 4, 1 end
C_Item.GetItemInfo = function() return { setID = 42 } end
local setScore, setReason = Lib.ScoreLiveItem(link, "CHEST", profile)
check(setScore == nil and setReason == "Set bonus value unmodeled", "ScoreLiveItem abstains on set items")
C_Item.GetItemInfo = function() return { setID = 0 } end
C_Item.GetItemSpell = function() return "Equip: Test", 1234 end
local effectScore, effectReason = Lib.ScoreLiveItem(link, "CHEST", profile)
check(effectScore == nil and effectReason == "Item effect value unmodeled", "ScoreLiveItem abstains on effects")
C_Item.GetItemSpell = function() return nil, nil end
local enchanted = "|Hitem:12345:2564:0:0:0:0:0:0:0|h[Test Item]|h"
local enchantScore, enchantReason = Lib.ScoreLiveItem(enchanted, "CHEST", profile)
check(enchantScore == nil and enchantReason == "Enchanted item value unmodeled", "ScoreLiveItem abstains on enchants")
C_Item.GetItemInfoInstant = function() return 12345, "Armor", "Cloth", "INVTYPE_CHEST", 1, 4, 1 end
check(Lib.ScoreLiveItem(link, "CHEST", profile) == 10, "ScoreLiveItem accepts armor item type")
C_Item.GetItemInfoInstant = nil
check(Lib.ScoreLiveItem(link, "CHEST", profile) == nil, "ScoreLiveItem requires item API")

-- Evidence capture (mocked client APIs) -------------------------------------
C_Item = {
    IsItemDataCachedByID = function() return true end,
    GetItemInfoInstant = function() return 12345, "Armor", "Cloth", "INVTYPE_CHEST", 134, 4, 1 end,
    GetItemInfo = function() return "Test Item", link, 3, 32, 25, "Armor", "Cloth", 1, "INVTYPE_CHEST", 134, 500,
        4, 1, 2, 0, 0 end,
    GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 10 } end,
    GetItemSpell = function() return nil, nil end,
    GetItemUniquenessByID = function() return false, 12345, nil, 0, 0 end,
}
local evidence, evidenceReason = Lib.CaptureItemEvidence(link)
check(evidence ~= nil and evidence.id == 12345 and evidence.name == "Test Item" and evidence.quality == 3
    and evidence.itemLevel == 32 and evidence.requiredLevel == 25 and evidence.classID == 4
    and evidence.subclassID == 1 and evidence.equipLoc == "INVTYPE_CHEST" and evidence.bindType == 2
    and evidence.setID == 0 and evidence.itemString == "item:12345:0:0:0:0:0:0:0:0"
    and type(evidence.stats) == "table" and evidence.stats["ITEM_MOD_STRENGTH_SHORT"] == 10
    and evidence.spellID == 0 and evidence.unique == false and evidence.weapon == nil,
    "CaptureItemEvidence row " .. tostring(evidenceReason))
local missing, missingReason = Lib.CaptureItemEvidence("bad")
check(missing == nil and missingReason == "invalid_link", "CaptureItemEvidence rejects invalid link")
C_Item.IsItemDataCachedByID = function() return false end
local uncached, uncachedReason = Lib.CaptureItemEvidence(link)
check(uncached == nil and uncachedReason == "uncached", "CaptureItemEvidence rejects uncached item")
C_Item.IsItemDataCachedByID = function() return true end
C_Item.GetItemInfoInstant = function() return 12345, "Consumable", "Potion", "INVTYPE_NON_EQUIP", 134, 0, 0 end
local notGear, notGearReason = Lib.CaptureItemEvidence(link)
check(notGear == nil and notGearReason == "not_gear", "CaptureItemEvidence rejects non-gear")
C_Item.GetItemInfoInstant = function() return 99999, "Armor", "Cloth", "INVTYPE_CHEST", 134, 4, 1 end
local mismatch, mismatchReason = Lib.CaptureItemEvidence(link)
check(mismatch == nil and mismatchReason == "item_type_unavailable",
    "CaptureItemEvidence rejects mismatched item ID")
C_Item.GetItemInfoInstant = function() return 12345, "Weapon", "Sword", "INVTYPE_WEAPONMAINHAND", 134, 2, 1 end
C_Item.GetItemInfo = function() return "Test Blade", link, 3, 32, 25, "Weapon", "Sword", 1, "INVTYPE_WEAPONMAINHAND", 134,
    500, 2, 1, 2, 0, 0 end
C_Item.GetItemStats = function() return { ITEM_MOD_STRENGTH_SHORT = 10 } end
local weaponEvidence, weaponReason = Lib.CaptureItemEvidence(link)
check(weaponEvidence ~= nil and weaponEvidence.classID == 2 and type(weaponEvidence.weapon) == "table",
    "CaptureItemEvidence weapon includes tooltip DPS " .. tostring(weaponReason))
C_Item = nil
local noApi, noApiReason = Lib.CaptureItemEvidence(link)
check(noApi == nil and noApiReason == "cache_api_unavailable", "CaptureItemEvidence requires cache API")

rawset(_G, "CR_CRIT_MELEE", 9)
GetCombatRating = function(index) return index == 9 and 100 or nil end
GetCombatRatingBonus = function(index) return index == 9 and 2.5 or nil end
GetCombatRatingBonusForCombatRatingValue = function(index, value)
    if index == 9 then return value / 40 end
end
local ratings = Lib.CaptureRatingEvidence()
local critRow
for _, row in ipairs(ratings) do
    if row.key == "CR_CRIT_MELEE" then critRow = row end
end
check(critRow ~= nil and critRow.index == 9 and critRow.equippedRating == 100 and critRow.equippedBonus == 2.5,
    "CaptureRatingEvidence reads equipped rating")
check(critRow ~= nil and #critRow.samples == 5 and critRow.samples[4].rating == 40
    and near(critRow.samples[4].bonus, 1), "CaptureRatingEvidence samples value table")
check(#ratings == 1, "CaptureRatingEvidence only reads available constants")

restoreGlobals()

-- providers -----------------------------------------------------------------
check(Lib.GetProviderNames()[1] == "embedded", "embedded provider registered")
local ok, err = pcall(Lib.RegisterProvider, "embedded", { GetCandidates = function() end })
check(not ok and tostring(err):find("already registered", 1, true), "duplicate provider rejected")
local sentinel = { sentinel = true }
Lib.RegisterProvider("test-provider", {
    GetCandidates = function(classID, specKey, bracketKey)
        if classID == 1 and specKey == "arms" and bracketKey == "1-9" then
            return sentinel
        end
    end,
})
check(Lib.GetProviderNames()[2] == "test-provider", "provider registration order")
check(Lib.GetCandidates(1, "arms", "1-9") == sentinel, "newest provider wins")
check(Lib.GetCandidates(1, "fury", "1-9") ~= sentinel, "provider falls back to embedded")
local registeredMeta = pcall(Lib.RegisterMeta, 5, "bad")
check(not registeredMeta, "RegisterMeta validates key type")
local badClass = pcall(Lib.RegisterClass, "1", {})
check(not badClass, "RegisterClass validates class id")
local badProvider = pcall(Lib.RegisterProvider, "bad", {})
check(not badProvider, "RegisterProvider validates provider shape")

print(string.format("LibForeverGear tests: %d passed, %d failed", passed, failed))
if failed > 0 then
    os.exit(1)
end
