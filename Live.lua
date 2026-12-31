-- Shared advisory scoring of exact live links. No snapshot substitution.
local Lib = LibForeverGear
if not Lib then return end
local function secret(v) return type(issecretvalue) == "function" and issecretvalue(v) end
local function finite(v) return not secret(v) and type(v) == "number" and v == v and math.abs(v) < math.huge end
local classIDs = { WARRIOR=1, PALADIN=2, HUNTER=3, ROGUE=4, PRIEST=5, SHAMAN=7, MAGE=8, WARLOCK=9, DRUID=11 }
local aliases = { RETRI="ret", SURV="sv", ASSA="assassination", SUB="subtlety", BAL="balance", FERAL_CAT="feral", FERAL_BEAR="feral_bear", FERAL="feral" }
function Lib.GetRatingChannel(classID, key)
    local channel = "MELEE"
    if classID == 3 then channel = "RANGED"
    elseif classID == 5 or classID == 8 or classID == 9 or (classID == 7 and key ~= "enh")
        or (classID == 11 and (key == "balance" or key == "resto")) or (classID == 2 and key == "holy") then channel = "SPELL" end
    return channel
end
function Lib.GetProfile(class, spec, level)
    local classID = classIDs[class] or class
    if type(spec) ~= "string" then return nil end
    local key = aliases[spec:upper()] or spec:lower()
    local bracket = Lib.GetBracket(level)
    local weights = bracket and Lib.GetWeights(classID, key, bracket.key)
    if not weights then return nil end
    local channel = Lib.GetRatingChannel(classID, key)
    return { classID=classID, specKey=key, weights=weights, channel=channel,
        bracket=bracket.key, confidence="heuristic", automatic=false }
end
function Lib.GetAccuracyStatus()
    local build = type(GetBuildInfo) == "function" and select(2, GetBuildInfo()) or nil
    local source = Lib.GetMeta("sourceBuild")
    return { sourceBuild=source, clientBuild=tonumber(build), buildMatched=source ~= nil and source == tonumber(build),
        automatic=false, reason="Live validation and effect models pending" }
end
function Lib.ParseTooltipDps(link)
    if secret(link) or type(link) ~= "string" then
        return nil
    end
    local locale = type(GetLocale) == "function" and GetLocale() or nil
    if locale ~= "enUS" and locale ~= "enGB" then
        return nil
    end
    local tip = C_TooltipInfo
    if type(tip) ~= "table" or type(tip.GetHyperlink) ~= "function" then
        return nil
    end
    local ok, data = pcall(tip.GetHyperlink, link)
    if not ok or secret(data) or type(data) ~= "table" then
        return nil
    end
    local lines = data.lines
    if secret(lines) or type(lines) ~= "table" or #lines > 100 then
        return nil
    end
    local minDamage, maxDamage, speed, displayDps
    for _, line in ipairs(lines) do
        if secret(line) or type(line) ~= "table" then
            return nil
        end
        for _, field in ipairs({ "leftText", "rightText" }) do
            local text = line[field]
            if secret(text) then
                return nil
            end
            if type(text) == "string" then
                local low, high = text:match("^%s*(%d+%.?%d*)%s*%-%s*(%d+%.?%d*)%s+Damage%s*$")
                local spd = text:match("^%s*Speed%s+(%d+%.?%d*)%s*$")
                local shown = text:match("^%s*%((%d+%.?%d*)%s+damage per second%)%s*$")
                if low then
                    if minDamage then return nil end
                    minDamage, maxDamage = tonumber(low), tonumber(high)
                end
                if spd then
                    if speed then return nil end
                    speed = tonumber(spd)
                end
                if shown then
                    if displayDps then return nil end
                    displayDps = tonumber(shown)
                end
            end
        end
    end
    if not minDamage or not maxDamage or maxDamage < minDamage or maxDamage <= 0 then
        return nil
    end
    if not speed or speed < 0.5 or speed > 6 or not displayDps or displayDps <= 0 then
        return nil
    end
    local dps = (minDamage + maxDamage) / (2 * speed)
    if math.abs(dps - displayDps) > 0.15 then
        return nil
    end
    return { min = minDamage, max = maxDamage, speed = speed, dps = dps, displayDps = displayDps }
end

local known = { ARMOR=true, DAMAGE_PER_SECOND=true }
for _, key in pairs(Lib.STAT_TYPES) do known[key]=true end
-- Shared exact-link stat reader: unlike permissive catalog normalization,
-- contradictory aliases cannot authorize a live recommendation.
function Lib.ReadLiveStats(link)
    if secret(link) or type(link) ~= "string" or not link:match("|Hitem:%d+:") then
        return nil, "Exact item link unavailable"
    end
    local getStats = C_Item and C_Item.GetItemStats or GetItemStats
    if type(getStats) ~= "function" then return nil, "Item API unavailable" end
    local ok, raw = pcall(getStats, link)
    if not ok or secret(raw) or type(raw) ~= "table" then return nil, "Item stats unavailable" end
    local clean, count = {}, 0
    for key, value in pairs(raw) do
        count = count + 1
        if count > 128 or secret(key) or not finite(value) or (type(key) ~= "string" and type(key) ~= "number") then
            return nil, "Invalid item stats"
        end
        local canonical = Lib.CanonicalStatKey(key)
        if not canonical then return nil, "Invalid stat key" end
        if clean[canonical] ~= nil and clean[canonical] ~= value then
            return nil, "Conflicting stat aliases: " .. canonical
        end
        clean[canonical] = value
    end
    return Lib.NormalizeStats(clean)
end

-- Pure shared scoring policy after the exact-link read. Callers still own
-- eligibility, effects and replacement-set checks. A channel is required for
-- context-aware split ratings; nil preserves legacy generic scoring.
function Lib.ScoreLiveStats(link, normalized, slot, weights, channel, caps, weapon)
    if type(normalized) ~= "table" or type(weights) ~= "table" then return nil, "Profile weights unavailable" end
    for _, weight in pairs(weights) do if not finite(weight) then return nil, "Invalid profile weight" end end
    if channel ~= nil and channel ~= "MELEE" and channel ~= "RANGED" and channel ~= "SPELL" then
        return nil, "Invalid rating channel"
    end
    if caps ~= nil then
        if type(caps) ~= "table" then return nil, "Invalid cap budget" end
        for _, value in pairs(caps) do if not finite(value) or value < 0 then return nil, "Invalid cap budget" end end
    end
    local stats = {}
    for key, value in pairs(normalized) do
        if not finite(value) then return nil, "Invalid item stats" end
        if not known[key] and weights[key] == nil then return nil, "Unmapped stat: " .. key end
        if key ~= "DAMAGE_PER_SECOND" then stats[key] = value end
    end
    local score, meaningful = Lib.ScoreStats(stats, weights, channel, caps)
    local dps = normalized.DAMAGE_PER_SECOND
    if dps ~= nil and dps < 0 then return nil, "Invalid weapon DPS" end
    local dpsWeight = slot == "MAINHAND" and weights.WEAPON_DPS
        or slot == "RANGED" and weights.RANGED_DPS
        or slot == "OFFHAND" and (weights.OFFHAND_DPS or (weights.WEAPON_DPS or 0) * 0.5) or 0
    if weapon and dpsWeight ~= 0 then
        if not finite(dps) or dps <= 0 then
            local parsed = Lib.ParseTooltipDps(link)
            dps = parsed and parsed.dps
        end
        if not finite(dps) or dps <= 0 then return nil, "Weapon DPS unavailable" end
        score = score + dps * dpsWeight
        meaningful = true
    end
    if not meaningful then return nil, "No modeled stats" end
    if not finite(score) then return nil, "Invalid score" end
    return score
end

function Lib.ScoreLiveItem(link, slot, profile, caps)
    if secret(link) or type(link) ~= "string" or not link:match("|Hitem:%d+:") or type(profile) ~= "table" then
        return nil, "Exact item link or profile unavailable"
    end
    local stats, reason = Lib.ReadLiveStats(link)
    if not stats then return nil, reason end
    local weights = profile.weights
    local getInstant = C_Item and C_Item.GetItemInfoInstant
    if type(getInstant) ~= "function" then return nil, "Item API unavailable" end
    local infoOK, _, _, _, loc, _, classID = pcall(getInstant, link)
    if not infoOK or secret(loc) or secret(classID) or type(loc) ~= "string" or type(classID) ~= "number" then return nil, "Item type unavailable" end
    if loc == "INVTYPE_TRINKET" or loc == "INVTYPE_RELIC" then return nil, "Effect value unmodeled" end
    local enchant = tonumber(link:match("|Hitem:%d+:(%d+)"))
    if enchant and enchant > 0 then return nil, "Enchanted item value unmodeled" end
    local info = C_Item and C_Item.GetItemInfo
    if type(info) ~= "function" then return nil, "Set information unavailable" end
    do
        local ok, value = pcall(function()
            local first, _, _, _, _, _, _, _, _, _, _, _, _, _, _, setID = info(link)
            if secret(first) or first == nil then error("restricted or missing item info") end
            if type(first) == "table" then return first.setID end
            return setID
        end)
        if not ok or secret(value) or (value ~= nil and not finite(value)) then return nil, "Set information unavailable" end
        if type(value) == "number" and value > 0 then return nil, "Set bonus value unmodeled" end
    end
    local spell = C_Item and C_Item.GetItemSpell
    if type(spell) ~= "function" then return nil, "Item effect information unavailable" end
    do
        local ok, name, id = pcall(spell, link)
        if not ok or secret(name) or secret(id) or (name ~= nil and type(name) ~= "string")
            or (id ~= nil and not finite(id)) then return nil, "Item effect information unavailable" end
        if name or (type(id) == "number" and id > 0) then return nil, "Item effect value unmodeled" end
    end
    local score, reason = Lib.ScoreLiveStats(link, stats, slot, weights, profile.channel, caps, classID == 2)
    if score == nil then return nil, reason end
    return score, "LibForeverGear (advisory)"
end
