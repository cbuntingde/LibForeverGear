---
name: Bug report
about: Report a defect in LibForeverGear (data, scoring, API or tooling)
labels: bug
---

## Summary

A one-sentence description of the problem.

## Environment

- LibForeverGear version (`LibForeverGear.VERSION` or TOC version):
- Client build from `.build.info` (`wowf` row) or `gx.log`:
- Consuming addon and version (for example AutoGear 1.5.0, ForeverAuction 0.1.13), if any:
- Lua used for offline reproduction (for example `lua5.1` 5.1.5):

## Steps to reproduce

1.
2.
3.

## Expected behavior

What should have happened, and why (cite `docs/API.md` or another reference if applicable).

## Actual behavior

What happened instead. Include the exact return values (`nil, reason` strings), Lua error text or command output.

## Evidence

<details>
<summary>Minimal Lua reproduction or log excerpt</summary>

```lua
-- paste a minimal reproduction here
```

</details>

## Checks

- [ ] I confirmed the client build above rather than assuming another game version's rules.
- [ ] I did not paste raw SavedVariables, `AGE1:` evidence captures, account/character identifiers or tokens.
- [ ] I ran the offline checks from `docs/VALIDATION.md` (or explained why not).
- [ ] This is not a security issue (see `SECURITY.md` for private reporting).
