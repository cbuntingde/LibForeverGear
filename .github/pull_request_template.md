## Summary

What changed and why.

## Type of change

- [ ] Bug fix
- [ ] New API or scoring behavior
- [ ] Data refresh (requires authorized build-matched snapshot)
- [ ] Documentation or artwork
- [ ] Tooling / packaging / CI

## Compatibility and accuracy

- Client target unchanged: Interface 16001, Forever 1.60.1 (installed build verified: )
- Does this change runtime behavior? If yes, which consumers (AutoGear, ForeverAuction) are affected?
- Does this change generated `Data/`, metadata, weights or abstention rules? If yes, describe the generator run, source build/snapshot date/SHA-256 and the catalog diff review.
- Does the advisory posture change? (Expected: no claim of validated EP, current-build data or automatic scoring unless the acceptance gates in `docs/ARCHITECTURE.md` and `docs/VALIDATION.md` are met.)

## Verification

- [ ] `luac5.1 -p` passes for every TOC-listed Lua file
- [ ] `lua5.1 tests/test_library.lua` passes (checks: )
- [ ] `python -m unittest discover -s tools -p "test_*.py"` passes (tests: )
- [ ] `python tools/package.py` passes (files, bytes, SHA-256: )
- [ ] Documentation links, images and counts checked (`README.md`, `docs/`, `STATUS.md`, `CHANGELOG.md`)
- [ ] No `dist/`, `.local/`, `__pycache__/`, SavedVariables or raw captures staged
- [ ] In-game check performed? If no, state the command/checklist that remains pending and do not imply runtime acceptance.

## Unresolved limitations

Pending live checks, known stale data, unmodeled effects or follow-up work.
