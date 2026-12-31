# Security policy

## Supported versions

| Version | Supported |
| --- | --- |
| 0.2.x | Yes — current source line |
| Earlier than 0.2.0 | No |

LibForeverGear targets World of Warcraft: Forever 1.60.1 (Interface 16001). Reports about other clients or other game versions are out of scope unless they reveal a defect in this library itself.

## Reporting a vulnerability or safety issue

Use GitHub's private vulnerability reporting for this repository if it is enabled on the Security tab (preferred), or open a minimal issue that describes the risk **without** including exploit details, personal data, raw client captures, SavedVariables or account/server identifiers. Wait for a private channel before sharing details. There is no guaranteed response time or bug bounty program.

Useful reports include:

- a way a consumer could be caused to perform an automated equip, claim or vendor action from library output;
- a taint, protected-action or combat-lockdown error originating in library code;
- unsafe handling of secret/restricted values (`issecretvalue`) or unguarded client API reads;
- unintended global writes, file/network access or loading of untrusted code;
- accidental disclosure of local paths, server credentials or private data in repository artifacts.

## Security design boundaries

LibForeverGear is deliberately passive:

- It creates no frames, registers no events, exposes no slash commands or settings and uses no SavedVariables.
- It performs no protected actions, equipment changes, item scans, network requests or file access.
- Client API reads are read-only, wrapped in `pcall`, bounded by entry/line limits and guarded with `issecretvalue` when available; missing or restricted data returns `nil, reason` instead of being evaluated.
- Evidence capture (`CaptureItemEvidence`, `CaptureRatingEvidence`) only reads already-cached client data on request and is intended for out-of-combat use.
- Evidence validation tools in `tools/` parse SavedVariables data without executing Lua.

Consumers of the library retain responsibility for eligibility, replacement sets, combat and protected-action checks, and for any automation the player enables. Do not paste raw evidence captures, SavedVariables or local receipts into public issues; keep them under the ignored `.local/` directory.

## Secrets and private data

Never commit tokens, credentials, private server connection data, local machine-specific receipts or account information. `dist/`, `.local/`, `__pycache__/` and `*.pyc` are ignored by Git; verify `git status` before committing.
