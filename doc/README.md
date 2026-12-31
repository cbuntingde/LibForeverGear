# LibForeverGear 0.2.2 advisory baseline

Project overview, installation, API, integration, architecture and validation documentation live in the repository root [README.md](../README.md) and [`docs/`](../docs/). This file records the data baseline stored in `doc/`.

`catalog-70938.json` contains all 24,243 exported base records from the verified local November 13 SQL backup (source build 70938). It is an offline development input, not a runtime TOC asset, and is **stale for target build 71619**. No acquisition/variant certainty is asserted.

The generator lives in `../ForeverAuction/tools/geargen/build_gear.py` relative to the addon collection. Runtime candidate files are a derived shortlist. See `AutoGear/doc/LIBFOREVERGEAR-ACCURACY-AUDIT-2026-12-30.md` in the collection for provenance, generator command and implementation gates. `GetProfile`, `GetAccuracyStatus`, `ScoreRecord`, and `ScoreLiveItem` are advisory APIs; existing query functions remain supported.

`Evidence.lua` captures explicitly requested cached item observations and current rating API measurements for consumers. `tools/validate_evidence.py` validates AutoGear captures without evaluating Lua; `tools/inspect_client_source.py` fingerprints the local build/cache and inspects optional decoded exports. See the AutoGear client evidence checkpoint for commands. Raw current client exports and reports belong in the ignored `.local/` directory.

## Shared live arithmetic (0.2.2)

`ReadLiveStats` rejects malformed or conflicting canonical aliases, while `ScoreLiveStats` calculates static stat, channel-specific rating and slot-specific weapon contributions. Both AutoGear and ForeverAuction use these APIs. `ScoreLiveItem` also requires available item/effect metadata; the consumer decides eligibility and equipment replacement. Caps are optional explicit nonnegative finite budgets, not measured player caps. ForeverAuction still has distinct racial adjustments, rounding, snapshot concordance and effect checks; equivalent profiles and supported stats share arithmetic, not necessarily every recommendation. The historical ranked catalog remains unchanged.
