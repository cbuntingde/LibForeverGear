# Integrating LibForeverGear

This guide is for addon authors who consume LibForeverGear. It describes the supported dependency declarations, the safe calling patterns, what the library decides and what remains the consumer's responsibility. The complete function contract is in [API.md](API.md).

## Declare the dependency

Use a hard dependency only when the addon cannot function without the library:

```toc
## Interface: 16001
## Dependencies: LibForeverGear
```

Use an optional dependency when the addon has its own fallback or can run without library-backed scoring:

```toc
## Interface: 16001
## OptionalDeps: LibForeverGear
```

With `Dependencies`, WoW loads LibForeverGear first. With `OptionalDeps`, LibForeverGear still loads before your addon when it is installed and enabled, but your code must handle its absence:

```lua
local lib = rawget(_G, "LibForeverGear")
if not lib or type(lib.ScoreLiveItem) ~= "function" then
    -- fall back to a manual comparison or disable library-backed features
    return
end
```

LibForeverGear creates no frames, registers no events and exposes no slash commands or settings. It is fully passive; load order in the TOC is the only UI integration needed.

## Read the accuracy posture

Before presenting or acting on any score, expose the library's own status:

```lua
local status = LibForeverGear.GetAccuracyStatus()
-- status.sourceBuild, status.clientBuild, status.buildMatched,
-- status.automatic (false), status.reason
```

In 0.2.2 `automatic` is always `false` and `reason` is `"Live validation and effect models pending"`. The embedded catalog is stamped `dataStatus = "stale, advisory only"` and `rankingStatus = "heuristic, offline, not verified in game"`. Do not describe library scores as validated EP, best-in-slot or a complete item database.

## Three integration patterns

### 1. Catalog lookup by class, spec and level

`GetEligibleCandidates` returns cumulative eligible candidates for the current level across lower brackets, re-ranked by descending score. `GetCandidatesForLevel` restricts to the current bracket. `GetItem` answers "where does this item appear?"

```lua
local list = lib.GetEligibleCandidates(classID, specKey, level, "CHEST")
if not list then return end
for _, entry in ipairs(list) do
    -- entry.id, entry.name, entry.reqLevel, entry.itemLevel, entry.quality,
    -- entry.score, entry.stats, entry.reason, entry.rank
end
```

The catalog is a curated top-N shortlist (`topN = 12`, `perLevelMin = 6`). An item absent from the catalog is unknown, not unusable. Catalog rankings are static; do not use them to replace a live exact-link comparison.

### 2. Live advisory scoring of exact links

Use the exact hyperlink the client provides for a bag, equipped, quest reward or auction item (for example `GetItemInfo(container, slot)` or the `itemLink` from `C_QuestLog`/`GetQuestReward` APIs on the client). Never reconstruct a link from a base item ID, because suffixes and variants change stats.

```lua
local profile = lib.GetProfile("WARRIOR", "arms", UnitLevel("player"))
if not profile then return end

local score, reasonOrSource = lib.ScoreLiveItem(link, slotKey, profile, caps)
if score then
    -- score is a finite number; reasonOrSource is "LibForeverGear (advisory)"
else
    -- reasonOrSource explains why the item was not modeled, e.g.
    -- "Effect value unmodeled", "Enchanted item value unmodeled",
    -- "Weapon DPS unavailable", "No modeled stats", "Item stats unavailable"
    -- Treat the comparison as manual and keep the player's choice.
end
```

- Pass the item's target slot key from `Lib.SLOTS` (`MAINHAND`, `OFFHAND`, `RANGED`, `CHEST`, …). Slot choice matters for weapon DPS weights.
- `caps`, when used, is a table of nonnegative marginal budgets keyed by unified rating family (`HIT_RATING`, `CRIT_RATING`, `HASTE_RATING`). These are caller-supplied budgets, not measured player caps; the library does not compute caps.
- `profile.channel` determines which split rating is scored (`MELEE`, `RANGED`, `SPELL`). `GetProfile` derives it from class and spec, and `GetRatingChannel` exposes the same rule.

### 3. Catalog rescoring with modified weights

For race-aware or alternative weights, copy the base weights and rescore entries relative to their stored score. Do not mutate tables returned by the library.

```lua
local base = lib.GetWeights(classID, specKey, bracketKey)
local adjusted = lib.GetAdjustedWeights(classID, specKey, bracketKey, raceID)
if base and adjusted then
    local before = lib.ScoreRecord(entry, base, slotKey)
    local after = lib.ScoreRecord(entry, adjusted, slotKey)
    local newScore = entry.score + after - before -- same pattern as ForeverAuction
end
```

Race modifiers are inferred heuristic multipliers. Expose them as such.

## Consumer responsibilities

LibForeverGear deliberately stops at the score. Your addon owns everything that can affect the player or the game state:

- **Eligibility:** class, race, level, required skill/rank, unique-equipped limits, binding (BoE/BoP), item type, slot and weapon setup (one-hand/off-hand/two-hand/ranged), ammunition/relic rules and any server-specific restrictions.
- **Proficiency:** do not trust `IsEquippableItem` or `IsUsableItem` alone on Forever. Check learned armor/weapon skills or the spellbook; waiting until a proficiency is trained (for example Mail/Plate at level 40) must be explicit consumer policy.
- **Replacement sets:** evaluate complete loadouts (for example two-hand vs main-hand plus off-hand), not isolated slots.
- **Automation policy:** any automatic equip, quest reward claim or vendor action is the consumer's decision. Require user opt-in, check `InCombatLockdown()`, protect encrypted/protected slots and confirm the client actually performed an action before continuing.
- **Unmodeled value:** when `ScoreLiveItem` returns `nil`, do not substitute item level, a catalog score or a zero. Ask the player or keep the current item.
- **Caching:** cache per exact link and slot inside a single decision pass; the library does no caching and reads client APIs on each call.

## Secret values and restricted data

Health, power and aura payloads and some item data may be secret on Forever. The library guards every client API call with `pcall` and `issecretvalue` when available, and returns `nil, reason` instead of evaluating restricted values. Consumers must apply the same rules:

- Never do arithmetic, comparisons, boolean tests, table indexing, table-key use or string formatting on a possibly secret value.
- Check `type(issecretvalue) == "function" and issecretvalue(value)` before using untrusted payloads.
- Pass secrets only to accepting widgets (such as `StatusBar:SetValue`).
- Do not read or write secrets through SavedVariables.

## Evidence capture

`Lib.CaptureItemEvidence(link)` and `Lib.CaptureRatingEvidence()` support opt-in, out-of-combat evidence collection for build comparisons. They never scan, never request uncached items and never modify equipment. If a consumer persists captured rows, validate them before trusting them and keep raw captures out of public issues. The accompanying tools in this repository are:

- `tools/validate_evidence.py` — validates AutoGear's `AGE1:` evidence payloads from SavedVariables without executing Lua.
- `tools/inspect_client_source.py` — records installed build/cache provenance and inspects optional decoded SQLite exports.

## Consumers in this collection

| Addon | Pattern | Notes |
| --- | --- | --- |
| AutoGear | Live scoring (`GetProfile` + `ScoreLiveItem`), evidence capture | Declares `## Dependencies: LibForeverGear`. Uses `GetAccuracyStatus().automatic` as an extra gate for any user-selected automation. Pawn comparisons are separate and never mixed within a decision |
| ForeverAuction | Catalog rescoring (`ScoreRecord`, `GetAdjustedWeights`), consumables | Declares `## OptionalDeps: LibForeverGear` and carries a synchronized bundled copy of the library for distribution |

Keep bundled copies synchronized from the canonical source in this repository; do not fork the scoring arithmetic.

## Versioning and compatibility

- Additive APIs keep the existing query functions working; `0.2.2` added `ReadLiveStats`, `ScoreLiveStats`, `GetProfile`, `GetAccuracyStatus`, `ScoreRecord` and the evidence capture API while retaining the earlier catalog queries.
- Read `Lib.VERSION` and `Lib.SCHEMA_VERSION` if your addon displays library information. `GetMeta("schemaVersion")` reflects the loaded data schema.
- The library targets Lua 5.1 and Interface 16001; bump the TOC interface only after verifying a new client build.
