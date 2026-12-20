# Contributing

This repository is a **published mirror**. The Modelfiles, RAG prompts, `VERSION` and
`toolchain.env` are generated from [ChipSutra](https://github.com/sriharshaduppalli/ChipSutra)
(`models/chipsutra-vlsi/` and `toolchain.json`) by `scripts/export_vlsi_llm.py`, so edits to those
files here are overwritten on the next export and flagged by ChipSutra's weekly drift check.

## Where a change belongs

| Change | Where |
|---|---|
| Modelfile SYSTEM text, parameters, `VERSION`, RAG prompts | ChipSutra: `models/chipsutra-vlsi/`, `backend/knowledge/` |
| Tool versions, Ollama URL, installer ID, default tag | ChipSutra: `toolchain.json`, then export |
| Scripts in `scripts/`, `setup.ps1`, `tests/`, docs, README, workflows | This repo |

## Workflow here

1. Branch from `master`: `fix/...`, `docs/...`, `chore/...`.
2. One concern per PR. Fill in the PR template.
3. `master` is protected: a PR needs green `test / python-quality`, `Analyze (actions)` and
   `Analyze (python)` checks.
4. Run the tests before you push: `python -m pip install pytest && python -m pytest tests -q`.

## Rules the tests enforce

- Scripts read tags, base models, URLs and installer IDs from `toolchain.env` and `modelfiles/`;
  they never hardcode them.
- Every Modelfile header matches `VERSION`, and the README model table matches the Modelfiles.
- Relative links in the Markdown files resolve.
- No credentials, key files or local home-folder paths are committed.

## Do not commit

Proprietary RTL or customer data, `.env` files, tokens, or absolute paths from your machine.

