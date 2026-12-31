# STATUS

LibForeverGear 0.2.2 — current state as of 2026-12-31.

## What is current

| Fact | Value |
| --- | --- |
| Version | 0.2.2 (`LibForeverGear.toc`, `Core.lua` `Lib.VERSION`) |
| Interface / target | `16001` / World of Warcraft: Forever 1.60.1 |
| Installed client build (verified 2026-12-31) | 1.60.1.71619 (`.build.info` `wowf`, `gx.log`) |
| Data snapshot | `world_2026-11-13.sql / armory_item (server data build 70938)` |
| Data status | `stale, advisory only` — snapshot build 70938 vs target/installed build 71619 |
| Ranking status | `heuristic, offline, not verified in game` |
| Automatic scoring | `false` (`GetAccuracyStatus().reason = "Live validation and effect models pending"`) |
| License | MIT (`LICENSE`) |

## Offline verification (2026-12-31)

| Check | Result |
| --- | --- |
| `luac5.1 -p` on all 15 TOC-listed Lua files | Pass |
| `lua5.1 tests/test_library.lua` | Pass — 3,520 checks, 0 failures |
| `python -m unittest discover -s tools -p "test_*.py"` | Pass — 8 tests |
| `python tools/package.py` | Pass — `dist/LibForeverGear-0.2.2.zip`, 17 files, 934,462 bytes, SHA-256 `1161d73ef1615923e0e2f4887d592a63b1d8c7d7a35439ec4770afe5e3d4fbcc`, manifest verified |
| Installed runtime comparison | Pass — all 16 runtime files (TOC + 15 Lua) match source byte-for-byte; installed copy has no `LICENSE` |

The installed copy at the start of this documentation pass matched source 0.2.2 runtime files; the only source change in this pass is a comment in `Core.lua` (header documentation pointer), which was also copied to the installed copy and re-verified. No runtime behavior changed.

## Repository and CI

| Fact | Value |
| --- | --- |
| Repository | https://github.com/cbuntingde/LibForeverGear (public, default branch `main`) |
| About description | "Embedded gear, consumable and race data with shared scoring helpers for World of Warcraft: Forever 1.60.1 addons (Interface 16001)." |
| Topics | `addon`, `gear-data`, `interface-16001`, `library`, `lua`, `lua51`, `world-of-warcraft`, `wow-addon`, `wow-forever` |
| Homepage URL | Not set (empty) |
| Initial commit | `def717b` — documentation baseline, tests and packager |
| GitHub Actions — Validate library | Pass on `main` (verified run 52977289494 for the initial commit, 2026-12-31): syntax check, Lua 5.1 tests, Python tool tests and package build all succeeded; every push re-runs the same workflow |

No GitHub release, tag or attached package has been published. The runtime ZIP in `dist/` is a local build and is ignored by Git; `CHANGELOG.md` entries describe source history, not published releases.

## Pending work and blockers

- **Data freshness (blocking accuracy):** no authorized build-71619-or-newer snapshot has been located; the only available SQL backup is 2026-11-13 (build 70938). Do not regenerate from stale data and relabel it current.
- **In-game validation:** not performed for 0.2.2. Needs a manual session with the Forever client (see [docs/VALIDATION.md](docs/VALIDATION.md)): load with consumers, check `GetAccuracyStatus()`, exercise scoring, check combat/secret-value behavior, `/reload` with BugSack/BugGrabber.
- **Scoring accuracy:** heuristic weights (same across brackets), provisional caster hit weight, unmodeled effects/procs/set bonuses, no talent-derived caps or whole-loadout cap evaluation, weapon speed/skill not modeled.
- **Screenshots:** none exist because the library has no UI; genuine gameplay screenshots belong to consuming addons (AutoGear, ForeverAuction).

## Next action

Obtain an authorized current-build item/effect/rating snapshot for build 71619 or later, refresh `Data/` through the canonical generator without `--allow-stale`, review the catalog diff and weights, rerun offline checks, then complete the manual in-game checklist before removing the advisory label.
