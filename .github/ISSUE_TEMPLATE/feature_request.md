---
name: Feature request
about: Suggest a new API, data improvement or tooling change
labels: enhancement
---

## Problem or need

What are you trying to do that LibForeverGear does not currently support? Which addon or workflow is affected?

## Proposed change

Describe the API, data field, scoring rule or tooling change. Keep the library's passive design in mind: no frames, events, SavedVariables, protected actions, scans or network access.

## Accuracy and evidence

- Does this require current-build data (build 71619 or later)? If so, what is the authorized source?
- Is the requested value exact/measured, heuristic, or unmodeled? How should the library abstain when data is missing or restricted (secret)?

## Alternatives considered

Other approaches or consumer-side solutions you considered.

## Scope

- [ ] Library API (`Core.lua`, `Live.lua`, `Evidence.lua`)
- [ ] Generated data (requires the sibling generator in `ForeverAuction/tools/geargen/`)
- [ ] Documentation
- [ ] Developer tooling / tests
