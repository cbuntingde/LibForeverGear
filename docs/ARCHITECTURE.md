# Architecture, data and provenance

LibForeverGear is a passive Lua 5.1 data library for WoW Forever (1.60.1, Interface 16001). It loads generated data tables once, exposes query and registration functions, and adds advisory scoring helpers for exact live item links. It creates no frames, registers no events, uses no SavedVariables and makes no server requests.

![Architecture diagram](images/architecture.svg)

## Repository layout

```text
LibForeverGear/
  LibForeverGear.toc        TOC manifest, Interface 16001, Version 0.2.2
  Core.lua                  constants, registration, queries, stat normalization, scoring
  Data/
    Races.lua               10 playable races, class lists, racials, inferred modifiers
    Class_<id>_<Name>.lua   9 generated class files (specs, ranked candidates)
    Weights.lua             28 specs × 7 brackets of heuristic weights + metadata
    Consumables.lua         119 consumable entries
  Live.lua                  profiles, exact-link live scoring, tooltip DPS parsing
  Evidence.lua              read-only item and rating evidence capture
  doc/
    README.md               advisory baseline and shared live arithmetic notes
    catalog-70938.json      24,243 exported base item records (offline dev input, not loaded at runtime)
  docs/                     GitHub documentation (this guide, API, integration, install, validation)
  tests/test_library.lua    offline Lua 5.1 regression suite
  tools/                    packaging, docs artwork generation, evidence/source Python tools and tests
  dist/                     local packaged ZIPs (ignored)
  .local/                   ignored local build/capture artifacts
```

Runtime payload: `LibForeverGear.toc`, the 15 Lua files listed in the TOC, and `LICENSE` (17 files in `dist/LibForeverGear-0.2.2.zip`). Everything else is development material and must not be copied into the game AddOns folder.

## Module responsibilities

| Module | Responsibility |
| --- | --- |
| `Core.lua` | Slot/bracket/stat constants; canonical stat keys and alias resolution; `NormalizeStats`; `ScoreStats` and `ScoreRecord`; registration validation; provider chain; all catalog, weight, consumable and race queries |
| `Data/*` | Pure registration calls: `RegisterMeta`, `RegisterClass`, `RegisterCandidates`, `RegisterWeights`, `RegisterConsumables`, `RegisterRace`. Generated files return early if `LibForeverGear` is absent |
| `Live.lua` | `GetRatingChannel`, `GetProfile`, `GetAccuracyStatus`, `ParseTooltipDps`, `ReadLiveStats`, `ScoreLiveStats`, `ScoreLiveItem`. All client reads are guarded with `pcall` and `issecretvalue`; missing or restricted data returns `nil, reason` |
| `Evidence.lua` | `CaptureItemEvidence`, `CaptureRatingEvidence`. Explicit, read-only observation of already-cached client data for build comparison; never scans, never changes equipment |

State lives in a single module-local table (`state`) in `Core.lua`: `meta`, `classes`, `candidates`, `weights`, `consumables`, `consumableIndex`, `races`, and a lazily built `itemIndex`. Providers are kept separately and consulted newest first; the `"embedded"` provider serves the generated tables.

## Data pipeline and provenance

The generated files in `Data/` are produced by the canonical generator in the sibling collection project `D:\wow-forever-addons\ForeverAuction\tools\geargen\` (`build_gear.py`, `catalog.py`, `armory_db.py`). Do not hand-edit `Data/Class_*.lua`, `Data/Weights.lua` or `Data/Consumables.lua`. `Data/Races.lua` is curated manually from its recorded source.

Recorded metadata (available at runtime through `LibForeverGear.GetMeta()`):

| Field | Value |
| --- | --- |
| `schemaVersion` | `1` |
| `sourceSnapshot` | `world_2026-11-13.sql / armory_item (server data build 70938)` |
| `sourceBuild` / `targetBuild` | `70938` / `71619` |
| `snapshotDate` / `generatedAt` | `2026-11-13` / `2026-12-30` |
| `sourceSHA256` | `cdddde0795bc874c885ed5bb6224ab639bd254cc0620b9eab2f6a13e3b982bb5` |
| `dataStatus` | `stale, advisory only` |
| `rankingStatus` | `heuristic, offline, not verified in game` |
| `topN` / `perLevelMin` | `12` / `6` |
| `racesSource` | `wowforevertalents.com/racials, client build 1.60.1.71427 + 2026-12-17 hotfixes, fetched 2026-12-20` |
| `raceModifierBasis` | `INFERRED heuristic stat-weight tweaks from racial passives and actives; not a DPS simulation` |

The generation command recorded in the accuracy audit (run from the collection root `D:\wow-forever-addons`):

```powershell
python ForeverAuction/tools/geargen/build_gear.py --sql 'D:\wow-forever-server\live-server\backup-database\world_2026-11-13.sql' `
  --source-build 70938 --snapshot-date 2026-11-13 --target-build 71619 --allow-stale `
  --generated-at 2026-12-30 --out LibForeverGear/Data --catalog-json LibForeverGear/doc/catalog-70938.json
```

`doc/catalog-70938.json` (9.7 MB) is the complete export of 24,243 base records from the same snapshot (all item types, not only shortlisted gear). It is an offline development input for regeneration and diffing, not a runtime asset.

### Current data facts

- 9 classes, 28 specs (Feral Cat `feral` and Feral Bear `feral_bear` are separate), 7 level brackets → 196 class/spec/bracket combinations.
- 29,382 ranked candidate rows covering 2,707 distinct item IDs; Feral Bear adds the 28th spec relative to earlier previews.
- 119 consumables across 7 categories (elixir, potion, food, scroll, ammo, weaponstone, bandage).
- 10 races: Human, Orc, Dwarf, Night Elf, Undead, Tauren, Gnome, Troll, High Order Skyborne, Windshaper Skyborne.

### Weight model

- Relative heuristic weights per spec with the primary stat normalized to `1.0`; every bracket currently reuses the same weights for a spec (brackets are not yet context-specific for leveling, raid or PvP).
- `WEAPON_DPS` values are based on 14 attack power per DPS / 2 AP per Strength; `RANGED_DPS` is the ranged-slot equivalent; off-hand DPS falls back to half `WEAPON_DPS`.
- Caster DPS profiles carry a provisional hit weight. Weights are not copied from third-party scale lists and are not validated EP tables.
- Race modifiers multiply selected weights (`ATTACK_POWER`, `CLASSIC_ATTACK_POWER_VS_BEAST`, `CRIT_RATING`, `DODGE_RATING`, `HASTE_RATING`, `HIT_RATING`, `SPIRIT`, `STAMINA`, `STRENGTH`) as bounded heuristic tweaks.

## Shared live scoring

![Advisory live scoring flow](images/scoring-flow.svg)

`Core.lua` owns the shared arithmetic:

- `CanonicalStatKey` / `NormalizeStats` unify numeric `ItemModType` ids, client `GetItemStats` spellings (including localized resistance names when present), hybrid stats and `CLASSIC_*` names.
- `ScoreStats` resolves rating families once: unified key first, then the requested channel's split key, else the largest split. Cap budgets clamp rating contributions only. `EXTRA_ARMOR` is dropped when `ARMOR` is present.
- `ScoreRecord` adds armor and slot-aware DPS for catalog entries.

`Live.lua` layers exact-link reading on top:

- `ReadLiveStats` rejects conflicting aliases, restricted values and non-finite numbers instead of guessing.
- `ScoreLiveStats` rejects unmapped stats and non-finite weights, applies slot-aware weapon DPS (falling back to English tooltip parsing), and returns `nil, reason` when nothing was modeled.
- `ScoreLiveItem` abstains on trinkets, relics, any enchant, set bonuses and item effects, and requires available item metadata. The result is advisory (`"LibForeverGear (advisory)"`); `GetAccuracyStatus().automatic` is always `false` in 0.2.2.

Both AutoGear and ForeverAuction call this shared arithmetic. They keep distinct eligibility, replacement-set, effect and automation policies, and ForeverAuction retains separate rounding/snapshot concordance logic. Equivalent profiles and stats share arithmetic, not every recommendation.

## Refresh gates for a current build

The ranked catalog is stale for the installed client build 1.60.1.71619 (snapshot build 70938). To refresh:

1. Obtain an authorized, build-matched item/effect/set/rating snapshot for the installed build; record source build, snapshot date and content hash.
2. Regenerate `Data/` without `--allow-stale`, diff the new `catalog-<build>.json` against the previous catalog, and review added/changed/removed items.
3. Revisit heuristic weights against current class changes, including caster hit, bracket-specific priorities and Feral Cat/Bear separation; document confidence.
4. Extend or replace the unmodeled abstentions only with testable models.
5. Run the offline checks in [VALIDATION.md](VALIDATION.md), then verify in the live client with `/reload`, BugSack/BugGrabber and real comparisons before describing data as current.

## Design constraints

- Strict Lua 5.1; no `goto`, bitwise operators, `_ENV` or `table.pack`.
- Only the shared library table `LibForeverGear` (and `ns.LibForeverGear`) is exposed; no other globals are created.
- All generated files validate their own shapes on registration through assertions; malformed data fails loudly at load instead of misranking later.
- Client reads are read-only, wrapped in `pcall`, bounded (entry and line limits) and secret-aware.
- Runtime code performs no UI creation, no event registration, no protected actions and no network or file access.
