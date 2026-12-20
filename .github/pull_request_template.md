## What and why

<!-- One or two sentences. Link the issue. -->

## Where does this belong?

- [ ] This PR does not edit `modelfiles/`, `toolchain.env`, `VERSION` or the exported `prompts/` by hand. Those come from ChipSutra's export (see CONTRIBUTING.md).
- [ ] If it is an export, it comes from a ChipSutra commit linked here.

## Test plan

- [ ] `python -m pytest tests -q` passes
- [ ] Scripts still take values from `toolchain.env` / `modelfiles/`, with no hardcoded tags, URLs or paths
- [ ] Docs and `CHANGELOG.md` updated where behaviour changed

## Risk

<!-- What could break, and how to roll back. "None" is fine for docs-only PRs. -->
