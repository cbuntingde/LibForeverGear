# Validation

Validation has two layers: deterministic offline checks that run locally and in CI, and manual in-game checks that require the Forever client. Offline checks never justify a live compatibility or accuracy claim.

## Automated offline checks

Run from the repository root with Python 3 and Lua 5.1 (`lua5.1` / `luac5.1`):

```powershell
# 1. Syntax check every Lua file listed in the TOC
Get-Content LibForeverGear.toc | Where-Object { $_ -match '\.lua$' } | ForEach-Object { luac5.1 -p $_ }

# 2. Lua 5.1 library regression suite
lua5.1 tests/test_library.lua

# 3. Python tool tests
python -m unittest discover -s tools -p "test_*.py"

# 4. Runtime package build and verification
python tools/package.py
```

### What `tests/test_library.lua` covers

The suite loads the real TOC-listed files with the addon namespace and asserts 3,520 checks:

- Identity, version, schema and source metadata (including `dataStatus`, `sourceBuild`, `targetBuild`, `topN`, `perLevelMin`, source SHA-256).
- Slot, bracket, stat type, hybrid group and weight alias constants; bracket boundaries and copy semantics.
- `CanonicalStatKey` and `NormalizeStats`: numeric ids, `ITEM_MOD_`/`_SHORT` spellings, aliases, `CLASSIC_` prefix, hybrids, duplicate handling and invalid input.
- `ScoreStats` / `ScoreRecord`: unified vs split rating selection, channel priority, cap budgets, armor/extra armor, weapon DPS slot weights.
- Data integrity across all 9 classes, 28 specs and 7 brackets: 196 combinations, 29,382 ranked rows, descending score order, ranks, `reqLevel` inside brackets, weights present for every combination.
- Catalog queries: level filtering, cumulative eligibility and re-ranking, reverse item lookup, copy isolation, race support and race-adjusted weights, consumables filtering (119 entries).
- Live helpers against mocked client APIs: rating channels, spec aliases and `GetProfile`, build-match status, English-only tooltip DPS parsing and rejection cases, `ReadLiveStats` conflict/NaN/missing cases, `ScoreLiveStats` channel/cap/weapon/unmapped behavior, `ScoreLiveItem` abstentions (trinkets, sets, effects, enchants, missing APIs) and success path.
- `CaptureItemEvidence` and `CaptureRatingEvidence` validation order, result shape and reasons; provider ordering and registration validation.

### What the Python tests cover

`tools/test_validate_evidence.py` (6 tests) validates AutoGear `AGE1:` evidence payloads from SavedVariables without evaluating Lua, including capture, stale/identity checks, rejection of extra fields and bad values, nonlinear/unknown data, SavedVariables non-execution and same-ID variant divergence. `tools/test_inspect_client_source.py` (2 tests) covers installed build/cache provenance fingerprinting and decoded export inspection.

### CI

`.github/workflows/validate.yml` runs on every push and pull request: Lua 5.1 syntax for every TOC-listed file, the Lua regression suite, the Python tests and the package verification. The workflow uses read-only permissions and requires no secrets.

### Current offline results (2026-12-31)

| Check | Result |
| --- | --- |
| `luac5.1 -p` on all 15 TOC-listed Lua files | Pass |
| `lua5.1 tests/test_library.lua` (Lua 5.1.5) | Pass — 3,520 checks, 0 failures |
| `python -m unittest discover -s tools -p "test_*.py"` | Pass — 8 tests |
| `python tools/package.py` | Pass — `dist/LibForeverGear-0.2.2.zip`, 17 files, 934,462 bytes, SHA-256 `1161d73ef1615923e0e2f4887d592a63b1d8c7d7a35439ec4770afe5e3d4fbcc`, manifest verified |
| Installed runtime comparison (16 runtime files) | Pass — all match source byte-for-byte |

GitHub Actions results are recorded in [STATUS.md](../STATUS.md) once the repository is pushed.

## Pending live and accuracy checks

The following require the Forever client or an authorized current-build data source and have **not** been performed for this version:

- Refresh the ranked catalog from a build-71619-or-newer snapshot and validate changed items, weights, rating aliases and consumable data in game.
- Verify `C_Item` call shapes (`GetItemInfo`, `GetItemInfoInstant`, `GetItemStats`, `GetItemSpell`, `GetItemUniquenessByID`) and `C_TooltipInfo.GetHyperlink` output on the installed build 1.60.1.71619; current behavior is mocked offline and taken from the 70938 UI reference.
- Check restriction behavior (secret values) during combat and on restricted payloads.
- Confirm consuming addons (AutoGear, ForeverAuction) load, display accuracy status and produce expected recommendations in game with `/reload` and BugSack/BugGrabber.
- Genuine in-game screenshots are not available because LibForeverGear has no user interface; any screenshot belongs to a consuming addon and must be captured in game before publication.

### Manual in-game checklist

1. Confirm the client build from `.build.info` (`wowf`) or `gx.log`; record it.
2. Install the runtime payload and the consuming addon; restart WoW; enable both.
3. In game, run `/console scriptErrors 1` and `/reload` with BugSack and BugGrabber enabled; confirm no errors originate from LibForeverGear.
4. Run in chat: `/run print(LibForeverGear.VERSION, LibForeverGear.GetAccuracyStatus().sourceBuild, LibForeverGear.GetAccuracyStatus().clientBuild, LibForeverGear.GetAccuracyStatus().automatic)`.
5. Exercise the consumer's recommendation scan in bags and for a quest reward; note any `nil, reason` abstentions shown and whether they are expected.
6. Test in combat and out of combat; verify no protected-action or taint errors appear.
7. Record results and update [STATUS.md](../STATUS.md).

## Acceptance gates for a data refresh

- Generator ran against an authorized snapshot of the installed build without `--allow-stale`; metadata records build, snapshot date and SHA-256.
- New and changed items from the client build history are present or explicitly accounted for.
- Weights and consumables reviewed against current evidence; confidence stated.
- All offline checks pass, including an updated catalog diff review.
- Consumer addons re-tested in game before removing the advisory label or enabling any irreversible automation.
