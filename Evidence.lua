-- Explicit, read-only evidence collection. Never scans arbitrary item IDs,
-- requests uncached data, changes equipment or asserts that observations are a full DB.
local Lib = LibForeverGear
if not Lib then return end
local function restricted(v) return type(issecretvalue)=="function" and issecretvalue(v) end
local function finite(v) return not restricted(v) and type(v)=="number" and v==v and math.abs(v)<math.huge end
local function integer(v, min, max) return finite(v) and v%1==0 and v>=min and v<=max end
local function stringOK(v, max) return not restricted(v) and type(v)=="string" and #v>0 and #v<=max end
local function bool(v) return not restricted(v) and type(v)=="boolean" end
local ratingKeys = { "CR_DEFENSE_SKILL", "CR_DODGE", "CR_PARRY", "CR_BLOCK", "CR_HIT_MELEE", "CR_HIT_RANGED", "CR_HIT_SPELL",
    "CR_CRIT_MELEE", "CR_CRIT_RANGED", "CR_CRIT_SPELL", "CR_HASTE_MELEE", "CR_HASTE_RANGED", "CR_HASTE_SPELL",
    "CR_EXPERTISE", "CR_ARMOR_PENETRATION" }
local sampleValues = { 0, 10, 20, 40, 100 }
local function readNumber(fn, ...)
    if type(fn)~="function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and finite(value) then return value end
end
-- This is a measurement of client-reported bonus units, not a cap or EP table.
-- Report absence/restrictions as missing instead of substituting zero.
function Lib.CaptureRatingEvidence()
    local out = {}
    for _, key in ipairs(ratingKeys) do
        local index = _G[key]
        if integer(index, 1, 100) then
            local row = { key=key, index=index, samples={} }
            row.equippedRating = readNumber(GetCombatRating, index)
            row.equippedBonus = readNumber(GetCombatRatingBonus, index)
            for _, value in ipairs(sampleValues) do
                local bonus = readNumber(GetCombatRatingBonusForCombatRatingValue, index, value)
                if bonus~=nil then row.samples[#row.samples+1]={rating=value,bonus=bonus} end
            end
            out[#out+1]=row
        end
    end
    return out
end

-- Capture exact link evidence, preserving variant fields. `name` is the item
-- name from item info, never a character name; no tooltip text is persisted.
function Lib.CaptureItemEvidence(link)
    if not stringOK(link, 2048) then return nil,"invalid_link" end
    local itemString = link:match("|H(item:%d+:[%d:%-]*)|h")
    if not itemString or #itemString>512 then return nil,"invalid_link" end
    local id = tonumber(itemString:match("^item:(%d+):"))
    if not integer(id,1,2147483647) then return nil,"invalid_id" end
    local api = C_Item
    if not api or type(api.IsItemDataCachedByID)~="function" then return nil,"cache_api_unavailable" end
    local ok, cached = pcall(api.IsItemDataCachedByID, link)
    if not ok or not bool(cached) or not cached then return nil,"uncached" end
    if type(api.GetItemInfoInstant)~="function" or type(api.GetItemInfo)~="function" then return nil,"item_api_unavailable" end
    local instant, itemID, _, _, loc, _, classID, subclassID = pcall(api.GetItemInfoInstant, link)
    if not instant or not integer(itemID,1,2147483647) or itemID~=id or not stringOK(loc,64)
        or not integer(classID,0,100) or not integer(subclassID,0,100) then return nil,"item_type_unavailable" end
    if (classID~=2 and classID~=4) or loc=="" or loc=="INVTYPE_NON_EQUIP_IGNORE" then return nil,"not_gear" end
    local read, name, _, quality, itemLevel, reqLevel, _, _, _, _, _, _, _, _, bind, _, setID = pcall(api.GetItemInfo, link)
    if not read or not stringOK(name,256) or not integer(quality,0,8) or not integer(itemLevel,0,10000)
        or not integer(reqLevel,0,1000) or not integer(bind,0,100) or restricted(setID)
        or (setID~=nil and not integer(setID,0,2147483647)) then return nil,"item_info_unavailable" end
    local row={ id=id,itemString=itemString,name=name,quality=quality,itemLevel=itemLevel,requiredLevel=reqLevel,
        classID=classID,subclassID=subclassID,equipLoc=loc,bindType=bind,setID=setID or 0 }
    if type(api.GetItemStats)=="function" then
        local valid, raw=pcall(api.GetItemStats,link)
        if valid and not restricted(raw) and type(raw)=="table" then
            local stats,n={},0
            for k,v in pairs(raw) do
                n=n+1
                if n>128 or not finite(v) or not (stringOK(k,128) or integer(k,0,100000)) then stats=nil; break end
                local key=tostring(k)
                if stats[key]~=nil then stats=nil; break end
                stats[key]=v
            end
            row.stats=stats
        end
    end
    if type(api.GetItemSpell)=="function" then
        local success, spellName, spellID=pcall(api.GetItemSpell,link)
        if success and not restricted(spellName) and not restricted(spellID) then
            if spellName==nil and spellID==nil then row.spellID=0
            elseif integer(spellID,1,2147483647) then row.spellID=spellID end
        end
    end
    if type(api.GetItemUniquenessByID)=="function" then
        local success, unique, _, limitCount, limitID=pcall(api.GetItemUniquenessByID,link)
        if success and bool(unique) and not restricted(limitCount) and not restricted(limitID)
            and (limitCount==nil or integer(limitCount,0,10000)) and (limitID==nil or integer(limitID,0,2147483647)) then
            row.unique=unique; row.limitCount=limitCount or 0; row.limitID=limitID or 0
        end
    end
    if classID==2 then
        local success, weapon=pcall(Lib.ParseTooltipDps,link)
        if success then row.weapon=weapon end
    end
    return row
end
