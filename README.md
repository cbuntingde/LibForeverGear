<p align="center">
  <img src="docs/images/banner.png" alt="LibForeverGear — gear, consumable and race data with shared scoring helpers for World of Warcraft: Forever" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-yellow.svg"></a>
  <a href="https://github.com/cbuntingde/LibForeverGear/actions/workflows/validate.yml"><img alt="Validate library" src="https://github.com/cbuntingde/LibForeverGear/actions/workflows/validate.yml/badge.svg"></a>
  <img alt="World of Warcraft Forever 1.60.1" src="https://img.shields.io/badge/WoW%20Forever-1.60.1-orange.svg">
  <img alt="Interface 16001" src="https://img.shields.io/badge/Interface-16001-blue.svg">
  <img alt="Lua 5.1" src="https://img.shields.io/badge/Lua-5.1-blue.svg">
</p>

# LibForeverGear

**Embedded gear, consumable and race data with shared scoring helpers for World of Warcraft: Forever addons.**

LibForeverGear is a passive Lua 5.1 library for WoW Forever (1.60.1, Interface 16001). It packages a ranked per-spec gear catalog, heuristic stat weights, consumables and races, then provides one shared implementation of stat normalization and advisory live scoring for exact item links. It creates no frames, registers no events and performs no protected actions.

**Version 0.2.2.** Target: Forever 1.60.1 / Interface 16001 (installed client verified at 1.60.1.71619). Offline checks pass; live in-game acceptance of the ranked catalog and weights is still pending. See [STATUS.md](STATUS.md) for the exact verification state. Licensed under the [MIT License](LICENSE).

> **Advisory data, not validated theorycraft.** The ranked catalog was generated from a November 13, 2026 server snapshot (source build 70938) against target build 71619, uses heuristic stat weights and is marked `stale, advisory only`. `GetAccuracyStatus()` reports `automatic = false`. Consumers must keep their own eligibility, replacement-set and automation rules.

[API reference](docs/API.md) · [Integration guide](docs/INTEGRATION.md) · [Architecture and data](docs/ARCHITECTURE.md) · [Installation](docs/INSTALLATION.md) · [Validation](docs/VALIDATION.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

## Contents

- [What it provides](#what-it-provides)
- [Data coverage](#data-coverage)
- [Accuracy posture and limits](#accuracy-posture-and-limits)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Diagrams](#diagrams)
- [Consumers](#consumers)
- [Validation and development](#validation-and-development)
- [Project docs](#project-docs)
- [License](#license)

## What it provides

| Area | API | Notes |
| --- | --- | --- |
| Ranked gear catalog | `GetCandidates`, `GetSlotCandidates`, `GetCandidatesForLevel`, `GetEligibleCandidates`, `GetItem` | 9 classes, 28 specs, 7 level brackets; ranked entries carry id, name, required level, item level, quality, score, stats and reason |
| Stat weights | `GetWeights`, `GetAdjustedWeights`, `GetRatingChannel` | Heuristic relative weights per spec (primary stat = 1.0); optional race modifier layer |
| Stat normalization | `CanonicalStatKey`, `NormalizeStats` | Accepts numeric `ItemModType` ids or `C_Item.GetItemStats` keys; expands hybrid stats; maps client aliases and `CLASSIC_*` names |
| Shared scoring arithmetic | `ScoreStats`, `ScoreRecord`, `ScoreLiveStats` | Channel-aware split ratings (melee/ranged/spell), optional rating cap budgets, slot-aware weapon DPS |
| Advisory live scoring | `GetProfile`, `ReadLiveStats`, `ScoreLiveItem`, `ParseTooltipDps`, `GetAccuracyStatus` | Scores exact item links only; abstains with `nil, reason` for unmodeled effects, enchants, set bonuses, trinkets, relics and missing weapon DPS |
| Consumables | `GetConsumables`, `GetConsumable`, `GetConsumableIDs` | 119 entries filtered by class, role, level and bracket |
| Races | `GetRace`, `GetRaceModifiers`, `RaceSupportsClass`, `GetRaceIDs`, `GetRacesForClass` | 10 playable races with class lists, racials and inferred heuristic modifiers |
| Registration and providers | `RegisterMeta`, `RegisterClass`, `RegisterCandidates`, `RegisterWeights`, `RegisterConsumables`, `RegisterRace`, `RegisterProvider` | Generated `Data/` files register themselves; extra providers can layer on top newest-first |
| Evidence capture | `CaptureItemEvidence`, `CaptureRatingEvidence` | Read-only capture of explicitly requested cached items and client combat-rating measurements; never scans, requests uncached data or changes equipment |

The full contract is in [docs/API.md](docs/API.md).

## Data coverage

Counts verified by loading every TOC-listed file with Lua 5.1.5 (see `tests/test_library.lua`):

| Data | Count | Source and state |
| --- | --- | --- |
| Classes | 9 | Warrior, Paladin, Hunter, Rogue, Priest, Shaman, Mage, Warlock, Druid |
| Specs | 28 | Feral Cat (`feral`) and Feral Bear (`feral_bear`) are separate profiles |
| Level brackets | 7 | `1-9`, `10-19`, `20-29`, `30-39`, `40-49`, `50-59`, `60` |
| Ranked candidate rows | 29,382 | 196 class/spec/bracket combinations; top-N shortlist (`topN = 12`, `perLevelMin = 6`) |
| Distinct item IDs in the catalog | 2,707 | Derived from 24,243 exported base records in `doc/catalog-70938.json` |
| Consumables | 119 | `Data/Consumables.lua`, validated against the same snapshot |
| Playable races | 10 | Class lists and racials from the Forever client / public racial reference; modifiers are inferred heuristics |

Provenance metadata is registered by the data files and exposed through `GetMeta()`:

| Key | Value |
| --- | --- |
| `schemaVersion` | `1` |
| `sourceSnapshot` | `world_2026-11-13.sql / armory_item (server data build 70938)` |
| `sourceBuild` / `targetBuild` | `70938` / `71619` |
| `snapshotDate` / `generatedAt` | `2026-11-13` / `2026-12-30` |
| `dataStatus` | `stale, advisory only` |
| `rankingStatus` | `heuristic, offline, not verified in game` |
| `racesSource` | `wowforevertalents.com/racials, client build 1.60.1.71427 + 2026-12-17 hotfixes, fetched 2026-12-20` |

The generator lives in the sibling collection at `ForeverAuction/tools/geargen/` (`build_gear.py`, `catalog.py`); `Data/` files are generated and must not be edited by hand. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the schema, generation command and refresh gates.

## Accuracy posture and limits

- **Stale snapshot:** the catalog predates the installed build (70938 vs 71619) and does not include items, talent or effect changes made after November 13, 2026.
- **Heuristic weights:** weights are relative per-spec estimates authored for the leveling gear generator, not validated EP tables, and are currently identical across every bracket. Caster DPS profiles carry a provisional hit weight.
- **Shortlist, not a database:** the catalog keeps a curated top-N per spec, slot and bracket. Never rank a live item using only its base item ID or treat an absent item as unusable.
- **Unmodeled value:** trinkets, relics, item effects, enchants and set bonuses are deliberately not valued. `ScoreLiveItem` returns `nil, reason` instead of guessing, and weapon item level is never substituted for DPS.
- **Consumer responsibilities:** eligibility (class, race, level, trained armor/weapon proficiency, uniqueness, binding), whole-loadout replacement sets, combat and protected-action rules remain in each consumer.

## Installation

LibForeverGear is a library, not a standalone gameplay addon. Install it under `_forever_/Interface/AddOns/LibForeverGear/` alongside any addon that uses it, and enable it in the character-select AddOns list.

**From a packaged ZIP (recommended):**

1. Close WoW.
2. Build or download `LibForeverGear-0.2.2.zip`. Locally: `python tools/package.py` writes `dist/LibForeverGear-0.2.2.zip` (TOC, 15 Lua files and `LICENSE`, 17 files total). Use this runtime ZIP, not GitHub's auto-generated source archives.
3. Extract the ZIP into `World of Warcraft/_forever_/Interface/AddOns/` so that `AddOns/LibForeverGear/LibForeverGear.toc` exists directly inside `AddOns`, with no extra nesting.
4. Restart the client and enable LibForeverGear (and the consuming addon) in the AddOns list.

**From source:** copy `LibForeverGear.toc`, the TOC-listed Lua files (`Core.lua`, `Data/*.lua`, `Live.lua`, `Evidence.lua`) and `LICENSE` into the addon folder. Do not copy `docs/`, `doc/`, `tests/`, `tools/`, `.local/`, `.git/` or `dist/` into the game directory.

**As a dependency:** in the consuming addon's TOC declare `## Dependencies: LibForeverGear` when it cannot work without the library, or `## OptionalDeps: LibForeverGear` when it has its own fallback. See [docs/INSTALLATION.md](docs/INSTALLATION.md) for verification commands and troubleshooting.

## Quick start

Addon code runs after LibForeverGear has loaded. Guard the global, then use the query APIs or score exact links with `ScoreLiveItem`:

```lua
local lib = LibForeverGear
if not lib then return end

-- Ranked catalog: Arms Warrior, level 14, main hand
local candidates = lib.GetEligibleCandidates(1, "arms", 14, "MAINHAND")
for _, entry in ipairs(candidates or {}) do
    print(entry.rank, entry.name, entry.score, entry.reason)
end

-- Advisory live score for an exact item link (e.g. from a quest reward or bag slot)
local profile = lib.GetProfile("WARRIOR", "arms", 14)
local score, reasonOrSource = lib.ScoreLiveItem(itemLink, "MAINHAND", profile)
if score then
    print("Advisory score", score, reasonOrSource) -- "LibForeverGear (advisory)"
else
    print("Not scored:", reasonOrSource) -- e.g. "Item effect value unmodeled"
end
```

- `GetProfile(class, spec, level)` accepts a class name or numeric class id, common spec aliases (`ASSA`, `SURV`, `RETRI`, `BAL`, `FERAL_CAT`, `FERAL_BEAR`) or exact spec keys, and a level; it returns `nil` for unknown combinations.
- `ScoreLiveItem(link, slot, profile, caps)` reads stats from the client for that exact link, applies the profile weights and rating channel, and abstains when it cannot model the item. Consumers decide whether the item is eligible and whether to take any action.
- Use `LibForeverGear.GetAccuracyStatus()` to display build match and advisory status in your addon.

## Diagrams

The library has no in-game user interface, so there are no genuine client screenshots. The illustrations below are original documentation diagrams; no Blizzard assets are used.

![Architecture: consumer addons call LibForeverGear, which serves embedded generated data and reads the live client through guarded item APIs](docs/images/architecture.svg)

*Architecture overview: consumers, library modules, embedded data and guarded client reads.*

![Advisory live scoring flow: exact link, client APIs, normalization, scoring and abstain reasons](docs/images/scoring-flow.svg)

*How `ScoreLiveItem` turns an exact item link into an advisory score or a reasoned abstention.*

## Consumers

| Addon | Relationship | Usage |
| --- | --- | --- |
| [AutoGear](https://github.com/cbuntingde/AutoGear) | Required dependency (`## Dependencies: LibForeverGear`) | Live bag and quest reward comparisons through `GetProfile` and `ScoreLiveItem`; exact-link evidence capture helper |
| ForeverAuction | Optional dependency; bundles a synchronized copy | Catalog rescoring with `ScoreRecord` and race-modified weights; consumable lookups |

Integration guidance, guard patterns and shared-scoring rules are in [docs/INTEGRATION.md](docs/INTEGRATION.md). The library does not create frames, slash commands, saved variables or event handlers.

## Validation and development

From the project root with Python 3 and Lua 5.1 (`lua5.1`, `luac5.1`):

```powershell
# Syntax check every Lua file listed in the TOC
Get-Content LibForeverGear.toc | Where-Object { $_ -match '\.lua$' } | ForEach-Object { luac5.1 -p $_ }

# Offline Lua 5.1 regression tests (3,520 checks)
lua5.1 tests/test_library.lua

# Python evidence/source tool tests (8 tests)
python -m unittest discover -s tools -p "test_*.py"

# Runtime-only package with manifest, integrity and SHA-256 verification
python tools/package.py
```

The Lua suite loads the real TOC-listed files from the repository root. It checks metadata and bracket/stat constants, stat normalization, scoring arithmetic, all 196 class/spec/bracket combinations and their 29,382 ranked rows, race modifiers, consumables, live scoring against mocked client APIs (including abstain reasons), evidence capture, and provider ordering. The Python tests cover `tools/validate_evidence.py` and `tools/inspect_client_source.py`.

CI runs the same offline checks on every push and pull request (`.github/workflows/validate.yml`). Offline checks are not runtime acceptance: the ranked catalog, weights and in-game behavior remain pending live verification. See [docs/VALIDATION.md](docs/VALIDATION.md) for the manual in-game checklist and [STATUS.md](STATUS.md) for the current state.

## Project docs

| Document | Contents |
| --- | --- |
| [docs/API.md](docs/API.md) | Complete API reference: constants, queries, scoring, registration, live scoring and evidence capture |
| [docs/INTEGRATION.md](docs/INTEGRATION.md) | Consumer patterns, TOC dependency options, accuracy display, secret-value rules and abstention handling |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Module layout, data schema, generator pipeline, provenance, staleness and refresh gates |
| [docs/INSTALLATION.md](docs/INSTALLATION.md) | Packaging, install layout, verification and troubleshooting |
| [docs/VALIDATION.md](docs/VALIDATION.md) | Automated checks, manual in-game checklist and acceptance gates |
| [STATUS.md](STATUS.md) | Current version, verification results, runtime sync state and pending work |
| [doc/README.md](doc/README.md) | Advisory baseline, `doc/catalog-70938.json` description and shared live arithmetic notes |
| [CHANGELOG.md](CHANGELOG.md) | Version history |
| [CONTRIBUTING.md](CONTRIBUTING.md) · [SECURITY.md](SECURITY.md) · [AGENTS.md](AGENTS.md) | Contribution workflow, security reporting and repository rules |

## License

[MIT License](LICENSE) © 2026 Chris Bunting.

The library's Lua code, generated data files and documentation artwork are original to this project. No Blizzard textures, fonts or game files are redistributed. Factual race, item and stat names originate from the Forever client and server data; `doc/catalog-70938.json` and `.local/` captures are development inputs and are not part of the runtime payload (the catalog JSON is committed for reproducible offline generation; `.local/` is ignored).
