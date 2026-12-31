# LibForeverGear API reference

Version 0.2.2, schema version 1, Interface 16001. The library loads through the TOC as a plain Lua 5.1 file set; there is no XML, no frame, no event registration and no SavedVariables. All functions are fields of the global `LibForeverGear` table, which is also stored as `ns.LibForeverGear` when the addon namespace table is available.

Files and load order (from `LibForeverGear.toc`):

1. `Core.lua` — constants, registration, queries, stat normalization and catalog scoring
2. `Data/Races.lua`, `Data/Class_*.lua`, `Data/Weights.lua`, `Data/Consumables.lua` — generated data loaded through the registration API
3. `Live.lua` — profiles, exact-link live scoring and tooltip DPS parsing
4. `Evidence.lua` — read-only observation capture

`Live.lua` and `Evidence.lua` return early if `LibForeverGear` is missing. `Data/` files return early if `LibForeverGear` is missing.

---

## Module fields

| Field | Type | Meaning |
| --- | --- | --- |
| `Lib.name` | string | `"LibForeverGear"` |
| `Lib.VERSION` | string | Library version, e.g. `"0.2.2"` |
| `Lib.SCHEMA_VERSION` | number | Data schema version (`1`) |
| `Lib.SLOTS` | list of strings | Display order: `MAINHAND`, `OFFHAND`, `RANGED`, `HEAD`, `NECK`, `SHOULDER`, `BACK`, `CHEST`, `WRIST`, `HANDS`, `WAIST`, `LEGS`, `FEET`, `FINGER`, `TRINKET` |
| `Lib.SLOT_INDEX` | table | Slot name → index in `Lib.SLOTS` |
| `Lib.BRACKETS` | list of tables | `{ key, min, max }` for `1-9`, `10-19`, `20-29`, `30-39`, `40-49`, `50-59`, `60` |
| `Lib.STAT_TYPES` | table | Server `ItemModType` id → canonical stat key (for example `[3] = "AGILITY"`, `[71] = "AGI_STR_INT"`) |
| `Lib.STAT_GROUPS` | table | Hybrid stat key → list of component keys (`AGI_STR_INT`, `AGI_STR`, `AGI_INT`, `STR_INT`) |
| `Lib.STAT_ALIASES` | table | Extra client `GetItemStats` spellings → canonical key (`RESISTANCE0_NAME` → `ARMOR`, `SPELL_HEALING` → `SPELL_HEALING_DONE`, hybrid names, and localized resistance names when available) |
| `Lib.CLASSIC_STAT_NAMES` | table | Client stat names that map to `CLASSIC_*` dataset columns (weapon skills, resistances, damage schools and similar) |
| `Lib.WEIGHT_ALIASES` | table | Split rating keys → unified weight key (`HIT_MELEE_RATING` → `HIT_RATING`, `CRIT_*` → `CRIT_RATING`, `HASTE_*` → `HASTE_RATING`) |

### Data schemas

**Class registration** (`RegisterClass`):

```lua
{
    name = "Warrior",
    specs = {
        arms = { name = "Arms", role = "DPS", slots = { "MAINHAND", "RANGED", ... } },
    },
}
```

`role` is one of `"DPS"`, `"TANK"`, `"HEALER"`. Every slot must exist in `Lib.SLOTS`.

**Ranked candidate entry** (`RegisterCandidates`):

```lua
{
    id = 284166,                       -- numeric item ID
    name = "Gnarlpine War Staff",
    reqLevel = 8,                      -- must lie inside the bracket
    itemLevel = 13,
    quality = 2,
    score = 66.56,                     -- descending order required per slot list
    dps = 9.08,                        -- optional weapon DPS
    armor = 270,                       -- optional armor value
    stats = { STRENGTH = 3 },          -- canonical stat keys
    reason = "+3 Str, 9.1 DPS",        -- human-readable explanation
}
```

`RegisterCandidates` assigns `entry.rank = index` (1-based) and validates types, slot names, bracket bounds and descending score order.

**Consumable entry** (`RegisterConsumables`):

```lua
{
    id = 118,
    name = "Minor Healing Potion",
    category = "potion",               -- potion, elixir, food, scroll, ammo, weaponstone, bandage
    reqLevel = 1,
    requiredSkill = 0,
    requiredSkillRank = 0,
    roles = { "DPS", "TANK", "HEALER" }, -- or nil, or { "ALL" }
    classes = { 1, 2 },                -- optional; nil or empty means all classes
    effect = "Healing Potion",
    note = "Emergency self-heal; shares the potion cooldown.",
}
```

**Race registration** (`RegisterRace`):

```lua
{
    name = "Human",
    faction = "Alliance",
    classes = { 1, 2, 3, 4, 5, 8, 9 },
    modifiers = { CRIT_RATING = 1.01, SPIRIT = 1.10 }, -- optional multiplicative weights
    modifierBasis = "Ruthless +1% crit; The Human Spirit +10% Spirit",
    racials = {
        { key = "perception", name = "Perception", kind = "active", cooldown = 180,
          description = "Dramatically increases stealth detection for 20 sec." },
    },
}
```

`modifiers` values are inferred heuristic multipliers, not a DPS simulation.

---

## Brackets

### `Lib.GetBracket(level)`
Returns the bracket table (`{ key, min, max }`) containing `level`, or `nil` for non-numbers and levels outside 1–60.

### `Lib.GetBracketByKey(key)`
Returns the bracket table for a bracket key (`"1-9"` … `"60"`), or `nil`.

### `Lib.GetBrackets()`
Returns a fresh list of copied `{ key, min, max }` tables for all seven brackets; mutating the result does not affect the library.

---

## Stats and scoring

### `Lib.CanonicalStatKey(raw)`
Normalizes one stat identifier to its canonical key.

- Numbers (or numeric strings) are looked up in `Lib.STAT_TYPES`; unknown ids become `"UNKNOWN_<id>"`.
- Strings are uppercased, stripped of a leading `ITEM_MOD_` and trailing `_SHORT`, resolved through `Lib.STAT_ALIASES`, and prefixed with `CLASSIC_` when the name is in `Lib.CLASSIC_STAT_NAMES`.
- Any other type returns `nil`.

### `Lib.NormalizeStats(stats)`
Accepts a table keyed by numeric `ItemModType` ids or client stat strings and returns a new table of canonical key → summed value.

- Non-number, NaN and infinite values are ignored.
- Duplicate spellings of the same stat keep the greatest magnitude (ties prefer the larger signed value), so an alias pair is never double counted.
- Hybrid stats (`STAT_GROUPS`) expand their value into each component.

### `Lib.ScoreStats(stats, weights, channel, caps)` → `score, meaningful`
Returns a stat-only score for any stat table (catalog-style or client-style keys).

- `channel` may be `"MELEE"`, `"RANGED"`, `"SPELL"` or `nil`. For the rating families `HIT`, `CRIT` and `HASTE`: a unified key (`HIT_RATING`, `CRIT_RATING`, `HASTE_RATING`) takes priority; otherwise the split key for the requested channel is used; with no channel the largest absolute split value is used as a conservative legacy estimate. Split rating keys are never scored twice.
- `caps` is an optional table of nonnegative marginal budgets keyed by unified rating family (`HIT_RATING`, `CRIT_RATING`, `HASTE_RATING`). Each rating contribution is clamped to `[0, cap]`; caps do not apply to other stats.
- When `ARMOR` is present, `EXTRA_ARMOR` is ignored to avoid double counting armor.
- Weights are looked up by canonical key with `WEIGHT_ALIASES` fallback; missing weights count as `0`.
- `meaningful` is `true` when at least one weighted contribution is nonzero. Armor, weapon DPS and item effects are not part of `stats` and are not scored here. A non-table `weights` returns `0`.

### `Lib.ScoreRecord(entry, weights, slot, channel, caps)` → `score`
Scores one catalog entry: copies `entry.stats`, adds `entry.armor` as `ARMOR` when absent, calls `ScoreStats`, then adds weapon DPS multiplied by the slot weight:

| Slot | DPS weight |
| --- | --- |
| `MAINHAND` | `weights.WEAPON_DPS` |
| `RANGED` | `weights.RANGED_DPS` |
| `OFFHAND` | `weights.OFFHAND_DPS` or `weights.WEAPON_DPS * 0.5` |
| other slots | `0` |

---

## Registration

### `Lib.RegisterMeta(key, value)` / `Lib.GetMeta(key)`
Stores metadata in `state.meta` (initialized with `schemaVersion = Lib.SCHEMA_VERSION`). `RegisterMeta` asserts that `key` is a string. `GetMeta()` with no key returns the whole meta table; `GetMeta(key)` returns one value or `nil`.

Generated metadata keys currently include `schemaVersion`, `generatedAt`, `sourceSnapshot`, `sourceBuild`, `targetBuild`, `snapshotDate`, `sourceSHA256`, `dataStatus`, `weightBasis`, `rankingStatus`, `topN`, `perLevelMin`, `racesSource` and `raceModifierBasis`.

### `Lib.RegisterClass(classID, info)` / `Lib.RegisterCandidates(classID, specKey, bracketKey, bySlot)` / `Lib.RegisterWeights(classID, specKey, bracketKey, weights)`
Register class/spec structure, ranked candidates and stat weights. Each asserts its inputs:

- `classID` must be a number; `info` needs `name` and `specs`; every spec needs `name`, `role`, `slots`.
- Candidates need a known class/spec, known bracket and slot names; entries must be well-formed, `reqLevel` inside the bracket, and ordered by descending score. Valid callers are the generated `Data/Class_*.lua` files.
- Weights must map strings to numbers and reference a known class/spec and bracket. `Data/Weights.lua` registers every spec for all seven brackets.

### `Lib.RegisterConsumables(entries)` / `Lib.RegisterRace(raceID, info)`
Additional data registration with shape assertions. Consumables are de-duplicated by `id` while preserving first-registration order; an updated entry replaces the stored one in place.

### `Lib.RegisterProvider(name, provider)` / `Lib.GetProviderNames()`
Layers an extra candidate source over the embedded data.

- `name` must be a unique non-empty string; `provider` must have a `GetCandidates` function.
- Providers are consulted newest first; the first non-`nil` result wins. A provider returning `nil` falls through to earlier providers.
- The built-in `"embedded"` provider is registered at load time; duplicate names raise an error.

```lua
Lib.RegisterProvider("my-source", {
    GetCandidates = function(classID, specKey, bracketKey)
        return myCache[classID] and myCache[classID][specKey] and myCache[classID][specKey][bracketKey]
    end,
})
```

---

## Queries

All query functions return internal tables (except where noted); treat results as read-only. Copies are returned by `GetBrackets`, `GetWeights`, `GetAdjustedWeights`, `GetRaceModifiers`, `GetConsumableIDs` and `GetRaceIDs`.

| Function | Returns |
| --- | --- |
| `GetClassInfo(classID)` | Class info table or `nil` |
| `GetSpecs(classID)` | Spec key → spec table, or `nil` |
| `GetSpecInfo(classID, specKey)` | Spec table or `nil` |
| `GetCandidates(classID, specKey, bracketKey)` | Slot → ranked entry list via providers, or `nil`; non-number/non-string arguments return `nil` |
| `GetSlotCandidates(classID, specKey, bracketKey, slotKey)` | Ranked entry list for one slot, or `nil` |
| `GetCandidatesForLevel(classID, specKey, level, slotKey)` | Resolves the bracket for `level`; with `slotKey` returns a filtered list, without it returns a slot → list map with only `reqLevel <= level` entries; `nil` for invalid level or missing data |
| `GetEligibleCandidates(classID, specKey, level, slotKey)` | Cumulative eligibility: gathers candidates from every bracket with `min <= level`, keeps `reqLevel <= level`, de-duplicates by item ID (current bracket provider data first), re-scores entries whose source bracket weights differ from the current bracket weights, sorts by score descending (ties: lower `reqLevel`, then lower `id`), and assigns fresh `rank` values. Returns a list or slot → list map |
| `GetItem(itemID)` | Reverse lookup in the embedded candidate index: `{ id, name, reqLevel, itemLevel, quality, uses = { { classID, specKey, bracketKey, slot, rank, score }, ... } }` or `nil`. Built lazily and invalidated when candidates are registered |
| `GetWeights(classID, specKey, bracketKey)` | Copy of the weight table or `nil` |
| `GetAdjustedWeights(classID, specKey, bracketKey, raceID)` | Copy of the weights with race modifiers multiplied in; `raceID = nil` returns the base copy; returns `nil` for unknown class/spec/bracket, unknown race, or a race that cannot be that class |
| `GetConsumables(classID, role, bracketKey, level)` | List of consumable entries. `bracketKey` must be valid (else `nil`). `level` is optional and non-number values return `nil`; the level bound is `min(bracket.max, level)`. Entries must satisfy `reqLevel <= bound`, match `role` (an entry with `roles` matches when `role` or `"ALL"` appears; `role = "ALL"` disables role filtering), and match `classID` when the entry lists classes. Entries without `roles`/`classes` match every role/class |
| `GetConsumable(itemID)` | Consumable entry or `nil` (non-number returns `nil`) |
| `GetConsumableIDs()` | Copy of the consumable ID list in registration order |
| `GetRace(raceID)` | Race info table or `nil` |
| `GetRaceModifiers(raceID)` | Copy of the modifier table (empty table when none) or `nil` for unknown race |
| `RaceSupportsClass(raceID, classID)` | Boolean; `false` for unknown race |
| `GetRaceIDs()` | Sorted list of race IDs |
| `GetRacesForClass(classID)` | Sorted list of race IDs that support the class |

---

## Live scoring (`Live.lua`)

Live scoring is advisory and exact-link only. It never substitutes a catalog snapshot for a live item, never changes equipment, and never writes data. Client API payloads that may be restricted are checked with `issecretvalue` when available and rejected instead of being evaluated.

### `Lib.GetRatingChannel(classID, key)` → `"MELEE" | "RANGED" | "SPELL"`
Returns the rating channel for a class and spec key: Hunter (`3`) is `RANGED`; Priest, Mage, Warlock, Shaman except `enh`, Druid `balance`/`resto`, and Paladin `holy` are `SPELL`; everything else is `MELEE`.

### `Lib.GetProfile(class, spec, level)` → profile or `nil`
Builds a scoring profile for a class (display name such as `"WARRIOR"` or numeric class ID), a spec string and a level.

- Specs accept exact keys (`arms`, `prot`, `feral_bear`, …), common aliases (`ASSA` → `assassination`, `SUB` → `subtlety`, `SURV` → `sv`, `RETRI` → `ret`, `BAL` → `balance`, `FERAL_CAT`/`FERAL` → `feral`, `FERAL_BEAR` → `feral_bear`), case-insensitive.
- Returns `nil` when the level has no bracket or no weights exist for that class/spec/bracket.

Profile shape:

```lua
{
    classID = 1, specKey = "arms", bracket = "10-19",
    weights = { ... copy of GetWeights ... },
    channel = "MELEE",
    confidence = "heuristic", automatic = false,
}
```

### `Lib.GetAccuracyStatus()` → table
Reports whether the embedded catalog source build matches the running client:

```lua
{
    sourceBuild = 70938,        -- GetMeta("sourceBuild")
    clientBuild = 71619,        -- tonumber(select(2, GetBuildInfo())) when available
    buildMatched = false,       -- true only when sourceBuild == clientBuild
    automatic = false,          -- always false in 0.2.2
    reason = "Live validation and effect models pending",
}
```

### `Lib.ParseTooltipDps(link)` → table or `nil`
Reads weapon damage, speed and displayed DPS from the client's English tooltip via `C_TooltipInfo.GetHyperlink(link)`.

- Returns `nil` unless the locale is `enUS` or `enGB`, `C_TooltipInfo.GetHyperlink` is available, the tooltip has at most 100 lines, and it contains exactly one `min - max Damage` line, one `Speed x` line and one `(x damage per second)` line.
- Computes `dps = (min + max) / (2 * speed)` and rejects results that disagree with the displayed DPS by more than `0.15`, or malformed amounts (max < min, max <= 0, speed outside `0.5–6`).
- Returns `{ min, max, speed, dps, displayDps }`. Any restricted value or error returns `nil`.

### `Lib.ReadLiveStats(link)` → normalized stats or `nil, reason`
Reads `C_Item.GetItemStats(link)` for an exact item link and normalizes the stats.

- Requires a string matching `|Hitem:%d+:` and a stats table.
- Rejects tables with more than 128 entries, restricted keys or values, non-finite values, or non-string/non-number keys.
- Each key must canonicalize via `Lib.CanonicalStatKey`; two different raw keys that canonicalize to the same stat with different values return `nil, "Conflicting stat aliases: <key>"`.
- Returns the result of `Lib.NormalizeStats`.

Common failure reasons: `"Exact item link unavailable"`, `"Item API unavailable"`, `"Item stats unavailable"`, `"Invalid item stats"`, `"Invalid stat key"`, `"Conflicting stat aliases: …"`.

### `Lib.ScoreLiveStats(link, normalized, slot, weights, channel, caps, weapon)` → score or `nil, reason`
Pure scoring policy applied to already-normalized live stats.

- Rejects non-table `normalized`/`weights`, non-finite or negative caps, invalid channels and non-finite weights.
- Every stat key must be a known stat or present in `weights`, otherwise `nil, "Unmapped stat: <key>"`. `DAMAGE_PER_SECOND` is excluded from the stat score.
- Calls `ScoreStats(stats, weights, channel, caps)`. For `weapon == true`, the slot's DPS weight (`MAINHAND` → `WEAPON_DPS`, `RANGED` → `RANGED_DPS`, `OFFHAND` → `OFFHAND_DPS` or half `WEAPON_DPS`) is applied to `normalized.DAMAGE_PER_SECOND`, falling back to `ParseTooltipDps(link).dps` when DPS is missing or nonpositive. If no DPS can be determined the call returns `nil, "Weapon DPS unavailable"`.
- If no weighted stat was meaningful and no weapon DPS was added, returns `nil, "No modeled stats"`.

### `Lib.ScoreLiveItem(link, slot, profile, caps)` → `score, "LibForeverGear (advisory)"` or `nil, reason`
High-level advisory score for one exact item link and profile. Steps and abstentions:

1. Validates link and profile (`"Exact item link or profile unavailable"`).
2. `ReadLiveStats(link)` — returns its reason on failure.
3. Requires `C_Item.GetItemInfoInstant` (`"Item API unavailable"`), reading equipment location and class ID; rejects restricted/invalid results (`"Item type unavailable"`).
4. Abstains on `INVTYPE_TRINKET` and `INVTYPE_RELIC` (`"Effect value unmodeled"`).
5. Parses the enchant id from the link; any nonzero enchant returns `nil, "Enchanted item value unmodeled"`.
6. Requires `C_Item.GetItemInfo` (`"Set information unavailable"`); accepts both table and multi-return shapes for the set ID; a set ID greater than `0` returns `nil, "Set bonus value unmodeled"`.
7. Requires `C_Item.GetItemSpell` (`"Item effect information unavailable"`); any spell name or positive spell ID returns `nil, "Item effect value unmodeled"`.
8. Calls `ScoreLiveStats(link, stats, slot, profile.weights, profile.channel, caps, classID == 2)` and returns its score with the source label `"LibForeverGear (advisory)"`, or its `nil, reason`.

Consumers must still check eligibility, uniqueness, binding, armor and weapon proficiency, slot rules, replacement sets, combat state and protected actions. See [INTEGRATION.md](INTEGRATION.md).

---

## Evidence capture (`Evidence.lua`)

Read-only helpers for explicitly requested observations. They never iterate item IDs, never request uncached data, never modify equipment, and do not assert that observations are a complete database. Restricted values are reported as missing instead of zero.

### `Lib.CaptureItemEvidence(link)` → row or `nil, reason`
Captures one cached item from an exact link.

Validation order and reasons:

| Condition | Result |
| --- | --- |
| Non-string, empty, longer than 2048, or link without `|H(item:...)|h` | `nil, "invalid_link"` |
| Item ID not an integer in `1..2147483647` | `nil, "invalid_id"` |
| Missing `C_Item.IsItemDataCachedByID` | `nil, "cache_api_unavailable"` |
| `IsItemDataCachedByID(link)` false or not a boolean | `nil, "uncached"` |
| Missing `GetItemInfoInstant` or `GetItemInfo` | `nil, "item_api_unavailable"` |
| Instant result not an integer ID equal to the link ID, invalid location string, class or subclass ID | `nil, "item_type_unavailable"` |
| Class ID not 2 (weapon) or 4 (armor), empty location, or `INVTYPE_NON_EQUIP_IGNORE` | `nil, "not_gear"` |
| Item info missing or invalid name/quality/itemLevel/reqLevel/bindType/setID | `nil, "item_info_unavailable"` |

Returned row fields:

```lua
{
    id = 12345, itemString = "item:12345:0:0:0:0:0:0:0:0", name = "Test Item",
    quality = 3, itemLevel = 32, requiredLevel = 25, classID = 4, subclassID = 1,
    equipLoc = "INVTYPE_CHEST", bindType = 2, setID = 0,
    stats = { ["ITEM_MOD_STRENGTH_SHORT"] = 10 }, -- raw keys; nil when the raw table is unsafe
    spellID = 0,        -- 0 when both spell name and id are nil; positive id otherwise; omitted when unsafe
    unique = false, limitCount = 0, limitID = 0, -- when GetItemUniquenessByID is available and valid
    weapon = { ... },   -- class ID 2 only: result of ParseTooltipDps (may be nil)
}
```

### `Lib.CaptureRatingEvidence()` → list of rows
Measures client-reported combat-rating bonuses for each rating constant present in `_G` as an integer in `1..100`, among `CR_DEFENSE_SKILL`, `CR_DODGE`, `CR_PARRY`, `CR_BLOCK`, `CR_HIT_MELEE`, `CR_HIT_RANGED`, `CR_HIT_SPELL`, `CR_CRIT_MELEE`, `CR_CRIT_RANGED`, `CR_CRIT_SPELL`, `CR_HASTE_MELEE`, `CR_HASTE_RANGED`, `CR_HASTE_SPELL`, `CR_EXPERTISE`, `CR_ARMOR_PENETRATION`.

Each row is `{ key, index, equippedRating, equippedBonus, samples }` where `equippedRating`/`equippedBonus` come from `GetCombatRating(index)` and `GetCombatRatingBonus(index)` and `samples` holds `{ rating, bonus }` pairs for ratings `0, 10, 20, 40, 100` from `GetCombatRatingBonusForCombatRatingValue(index, value)`. Missing or restricted values are omitted; the result is a measurement of client-reported units, not a cap or EP table.

---

## Compatibility notes

- Target client: World of Warcraft: Forever 1.60.1, Interface 16001. Live helpers use `C_Item` and `C_TooltipInfo` with `pcall` and secret-value guards; they do not touch retail-only namespaces beyond these guarded calls.
- Strict Lua 5.1: no `goto`, bitwise operators, `table.pack` or `_ENV`.
- No globals are created except `LibForeverGear` (by design, as the shared library table).
- Data is immutable after load unless a caller registers entries or a provider; query results should not be mutated.
