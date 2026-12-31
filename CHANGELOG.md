# Changelog

All notable changes to LibForeverGear are recorded here. Versions prior to 0.1.1 are not recorded. Dates are in ISO format.

## Unreleased

### Added

- Repository documentation baseline: README with generated header banner and badges, `LICENSE` (MIT), `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `AGENTS.md`, `STATUS.md`, `docs/` guides (API, integration, architecture, installation, validation), original documentation artwork in `docs/images/`, GitHub issue/PR templates and a validation workflow.
- Offline regression suite `tests/test_library.lua` (Lua 5.1, 3,520 checks) covering data integrity, queries, scoring and mocked live/evidence paths.
- Runtime packager `tools/package.py` producing `LibForeverGear-<version>.zip` (TOC + TOC-listed Lua + `LICENSE`) with manifest, archive integrity and SHA-256 verification.

### Changed

- Corrected the `Core.lua` header comment to reference `docs/API.md` instead of the nonexistent `doc/PHASE0.md`. No runtime behavior changed.

## 0.2.2 - 2026-12-31

### Added

- `LibForeverGear.GetProfile(class, spec, level)` builds a scoring profile (weights, rating channel, class/spec identity) from a class name or id, common spec aliases and character level.
- `LibForeverGear.GetAccuracyStatus()` reports source build, client build, whether they match, and whether scoring is automatic (always `false` in this version, reason `"Live validation and effect models pending"`).
- `LibForeverGear.ReadLiveStats(link)` reads and validates live item stats from the client for an exact link; rejects conflicting canonical aliases, restricted values and non-finite numbers.
- `LibForeverGear.ScoreLiveStats(stats, profile, slot, caps)` shared live arithmetic: static stats, channel-specific split ratings, optional nonnegative cap budgets and slot-aware weapon DPS.
- `LibForeverGear.ScoreRecord(record, weights, slot)` rescores a catalog record with alternative weights (used for race-modified views).
- `LibForeverGear.GetRatingChannel(classID, spec)` and the `SUB` → `subtlety` spec alias.

### Changed

- `ScoreLiveItem` and live scoring are shared with consumers (AutoGear, ForeverAuction) so equivalent profiles and supported stats use one arithmetic implementation. Wrong-channel-only ratings no longer read as a confirmed zero score; equivalent aliases count once.
- `ScoreLiveItem` requires available item/effect metadata where needed and abstains for trinkets, relics, enchants, set bonuses, item effects, missing weapon DPS, unmapped stats and non-finite weights instead of guessing.
- Generated data files were not modified in this release; the catalog remains the build-70938 snapshot labeled `stale, advisory only`.

## 0.2.1 - 2026-12-30

### Added

- `Evidence.lua`: `CaptureItemEvidence(link)` and `CaptureRatingEvidence()` for explicit, read-only capture of already-cached client item data and combat-rating API measurements.
- Developer tools `tools/validate_evidence.py` (validates AutoGear `AGE1:` evidence payloads from SavedVariables without evaluating Lua), `tools/inspect_client_source.py` (fingerprints the installed build/cache and inspects optional decoded SQLite exports) and their unit tests.

### Changed

- Evidence acquisition is out-of-combat and bounded; no scanning, no requesting uncached items, no equipment changes and no automatic equip/claim behavior.

## 0.2.0 - 2026-12-30

### Added

- Generated metadata: `schemaVersion`, `generatedAt`, `sourceSnapshot`, `sourceBuild`, `targetBuild`, `snapshotDate`, `sourceSHA256`, `dataStatus` and `rankingStatus`, exposed through `GetMeta()`.
- Feral Cat (`feral`) and Feral Bear (`feral_bear`) as separate profiles (28 specs total); 29,382 ranked candidate rows covering 2,707 distinct item IDs, derived from 24,243 exported base records in `doc/catalog-70938.json`.
- Provisional hit weight (1.5) for the nine caster DPS profiles.
- Shared stat normalization and scoring arithmetic, including split-rating families, hybrid stats, optional cap budgets and slot-aware weapon DPS (`WEAPON_DPS` / `RANGED_DPS`, half weight for off-hand).
- Advisory live scoring of exact item links with profiles and reasoned abstentions for unmodeled items; item level is never substituted for weapon DPS or stat value.
- Race registry (`Data/Races.lua`) with 10 races, class lists, racials and inferred heuristic modifiers.

### Changed

- Catalog regenerated from the November 13, 2026 snapshot (`world_2026-11-13.sql`, server data build 70938) against target build 71619 with `--allow-stale`; the library is marked advisory and never proposes automatic actions.

## 0.1.1 - 2026-12-21

### Added

- Initial library: `Core.lua`, nine generated class files, `Data/Weights.lua`, `Data/Consumables.lua`, `Data/Races.lua` and `LibForeverGear.toc`.
- Ranked gear catalog for 9 classes, 27 specs and 7 level brackets (189 weight profiles, 28,371 ranked entries, 2,624 distinct item IDs) from the build-70938 snapshot.
- Catalog and data queries including `GetWeights`, `GetEligibleCandidates` and `GetItem`, plus registration and provider hooks.
