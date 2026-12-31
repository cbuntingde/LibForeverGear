# Installation and troubleshooting

LibForeverGear 0.2.2 is a passive library for World of Warcraft: Forever 1.60.1 (Interface 16001). It is not a standalone gameplay addon: it provides data and scoring APIs to other addons such as AutoGear and ForeverAuction.

## Target locations

| Role | Path |
| --- | --- |
| Canonical source | `D:\wow-forever-addons\LibForeverGear` (this repository) |
| Runtime destination | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\LibForeverGear` |
| Verified installed client build | 1.60.1.71619 (`.build.info` / `gx.log`, re-checked 2026-12-31) |

The game directory is a deployment destination only. Never edit or develop directly in it.

## Build the runtime package

From the repository root with Python 3:

```powershell
python tools/package.py
```

This writes `dist/LibForeverGear-0.2.2.zip` and `dist/LibForeverGear-0.2.2.sha256.json`. The script reads `LibForeverGear.toc`, confirms the TOC version matches `Lib.VERSION` in `Core.lua`, asserts `## Interface: 16001`, and packs exactly these 17 files under one top-level `LibForeverGear/` folder:

```text
LibForeverGear/
  LibForeverGear.toc
  Core.lua
  Data/Races.lua
  Data/Class_1_Warrior.lua
  Data/Class_2_Paladin.lua
  Data/Class_3_Hunter.lua
  Data/Class_4_Rogue.lua
  Data/Class_5_Priest.lua
  Data/Class_7_Shaman.lua
  Data/Class_8_Mage.lua
  Data/Class_9_Warlock.lua
  Data/Class_11_Druid.lua
  Data/Weights.lua
  Data/Consumables.lua
  Live.lua
  Evidence.lua
  LICENSE
```

The script also verifies archive integrity and byte-for-byte SHA-256 equality with the source files, and refuses missing, duplicate or extra manifest entries. `dist/` is ignored by Git. These are locally built packages, not published downloads unless a GitHub release attaches them.

## Fresh install

1. Exit WoW completely before changing files in AddOns.
2. Build the ZIP (or obtain the attached runtime ZIP from a release). Use the runtime ZIP, not GitHub's auto-generated "Source code" archives, which contain development files.
3. Extract the archive into `World of Warcraft/_forever_/Interface/AddOns/` preserving its top-level folder. Confirm `AddOns/LibForeverGear/LibForeverGear.toc` exists directly inside `AddOns`, with no second nested `LibForeverGear` folder.
4. Restart the client and enable LibForeverGear, along with the consuming addon, in the AddOns list at character selection. With a hard `## Dependencies: LibForeverGear`, the consuming addon loads after it automatically.

Do not copy `docs/`, `doc/`, `tests/`, `tools/`, `.github/`, `.local/`, `dist/` or Git metadata into the game directory.

## Upgrade an existing copy

Close WoW. Back up the existing `_forever_/Interface/AddOns/LibForeverGear` folder outside AddOns (or rely on version control), replace it with the extracted new runtime folder, then restart the client. LibForeverGear stores no SavedVariables, so no settings or WTF data need to be removed. Consumers such as AutoGear and ForeverAuction keep their own SavedVariables independently.

## Verify an installation

The installed copy must match the source runtime payload. From PowerShell:

```powershell
$source = "D:\wow-forever-addons\LibForeverGear"
$runtime = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\LibForeverGear"
$files = @("LibForeverGear.toc") + (Get-Content "$source\LibForeverGear.toc" | Where-Object { $_ -match '\.lua$' })
foreach ($file in $files) {
    $src = (Get-FileHash (Join-Path $source $file) -Algorithm SHA256).Hash
    $dst = (Get-FileHash (Join-Path $runtime $file) -Algorithm SHA256).Hash
    if ($src -ne $dst) { Write-Output "MISMATCH $file" }
}
```

The installed 0.2.2 copy was checked on 2026-12-31: all 16 runtime files (TOC plus 15 Lua files) matched the source byte-for-byte. The installed copy predates this documentation baseline and does not contain `LICENSE`; adding `LICENSE` alongside the installed files is optional for the client, required for distributed packages.

## Use as a dependency

In the consuming addon's TOC:

```toc
## Interface: 16001
## Dependencies: LibForeverGear
```

or, when the addon can work without it:

```toc
## Interface: 16001
## OptionalDeps: LibForeverGear
```

Guard optional usage in Lua:

```lua
local lib = rawget(_G, "LibForeverGear")
if not lib then return end
```

See [INTEGRATION.md](INTEGRATION.md) for calling patterns and [API.md](API.md) for the function contract.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Library missing from the AddOns list | Correct Forever client (`_forever_` path), TOC directly inside `LibForeverGear/`, client fully restarted after extraction |
| Dependency warning on login | Enable LibForeverGear before the consuming addon; verify `## Interface: 16001` and the current build with `/run print(GetBuildInfo())` |
| Consuming addon says shared scorer unavailable | LibForeverGear is not loaded or outdated; confirm `LibForeverGear.VERSION` and `LibForeverGear.ScoreLiveItem` exist with `/run print(LibForeverGear and LibForeverGear.VERSION)` |
| `ScoreLiveItem` returns `nil, "Item effect value unmodeled"` (or similar) | Expected abstention for trinkets, relics, enchanted items, set bonuses and items with effects; compare manually |
| `ScoreLiveItem` returns `nil, "No modeled stats"` | The item had no stats present in the profile weights; do not substitute item level |
| `GetAccuracyStatus().buildMatched` is false | Embedded catalog snapshot build differs from the client build; data is advisory only until regenerated |
| Installer/package verification fails | Rebuild with `python tools/package.py`; inspect `dist/LibForeverGear-0.2.2.sha256.json`; compare source and runtime files by SHA-256 |
| Permission denied writing AddOns | Use an authorized session; do not bypass permissions |

Never delete WTF/SavedVariables to solve library issues; LibForeverGear has none. For bugs see [CONTRIBUTING.md](../CONTRIBUTING.md), for security [SECURITY.md](../SECURITY.md).
