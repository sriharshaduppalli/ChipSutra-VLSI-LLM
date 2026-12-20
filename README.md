# ChipSutra VLSI LLM (Ollama)

**Version: 1.8.1** — [CHANGELOG.md](./CHANGELOG.md) · [docs/ACCURACY_AND_KNOWLEDGE.md](./docs/ACCURACY_AND_KNOWLEDGE.md)

> **This repo is a published mirror, not the source of truth.** The canonical
> Modelfiles and prompts live in the [ChipSutra](https://github.com/sriharshaduppalli/ChipSutra)
> repo under `models/chipsutra-vlsi/` and are exported here by
> `scripts/export_vlsi_llm.py` (that script lives in ChipSutra, not here). Edit there, then
> export; hand edits to `modelfiles/`, `toolchain.env`, `VERSION` and the four RAG files in
> `prompts/` are overwritten. See [CONTRIBUTING.md](./CONTRIBUTING.md) and [SECURITY.md](./SECURITY.md).

Your own local verification-focused language model — no API keys, no credits, no cloud tokens.

This repository defines **custom Ollama models** built on open-weight [Qwen2.5-Coder](https://ollama.com/library/qwen2.5-coder) bases. Modelfiles bake in an **inline SYSTEM** prompt (SystemVerilog / UVM / SVA / protocol index). ChipSutra also injects **RAG** from `prompts/vlsi_*.txt` (and `covergroup_patterns.txt`) at generate time.

## What changed in 1.8.1

- **Slim SYSTEM** (~1,050 chars). The old prompt spent its budget indexing protocols; the TB shape is now taught by a baked few-shot instead.
- **`repeat_penalty` 1.18 → 1.05.** 1.18 measurably punished repeated port names.
- **`num_ctx` 8192 → 4096.** Generate overrides per request; the larger window only slowed CPU prefill.
- **`Modelfile.14b`** added.

Known gap: this repo has **no eval harness**. Its tests (`tests/`, run in CI) check repo consistency and the build scripts, not model accuracy. Accuracy claims here are unbacked until ChipSutra's eval scripts are published.

## Knowledge architecture

The Ollama SYSTEM is inline in `modelfiles/Modelfile.*`. ChipSutra retrieves additional domain context from:

- `prompts/vlsi_protocols_compact.txt`
- `prompts/vlsi_soc_dft_power.txt`
- `prompts/vlsi_verification_glossary.txt`
- `prompts/covergroup_patterns.txt`

The `SYSTEM` block in each Modelfile is the only system prompt; read it there.

## Models

| Tag | Base (pulled once) | RAM (approx.) | Best for |
|-----|-------------------|---------------|----------|
| `chipsutra-vlsi:1.5b` | `qwen2.5-coder:1.5b` | 4 GB | Laptops, quick drafts |
| `chipsutra-vlsi:3b` | `qwen2.5-coder:3b` | 6 GB | **Default** — balance of speed and quality |
| `chipsutra-vlsi:7b` | `qwen2.5-coder:7b` | 10 GB | Workstations, richer UVM/SVA |
| `chipsutra-vlsi:14b` | `qwen2.5-coder:14b` | 16 GB | Large workstations, best quality, slowest |

The tag list is the set of `modelfiles/Modelfile.<tag>` files; each tag's base is that file's `FROM` line. The scripts discover both, so a new Modelfile needs no script change.

All weights stay on your machine via [Ollama](https://ollama.com/). You only download open models from Ollama’s library once per base tag.

## Dependencies

| Required | Optional |
|----------|----------|
| [Ollama](https://ollama.com/) only | GPU drivers for faster inference |
| Internet **once** to pull `qwen2.5-coder:*` base weights | ChipSutra app (separate repo) |

No Python, Node, Anthropic, OpenAI, or Emergent accounts. No API tokens after bases are downloaded.

## Integrated with ChipSutra

Docker Compose in [ChipSutra](https://github.com/sriharshaduppalli/ChipSutra) vendors these Modelfiles under `models/chipsutra-vlsi/` and runs `ollama create` on first startup and after `VERSION` changes.

Clone this repo only if you want to rebuild tags manually or use ChipSutra-VLSI in other tools (Open WebUI, scripts, etc.).


## Quick start

**Only dependency:** [Ollama](https://ollama.com/). The repo can install it on Windows via `winget` — no Python, Node, or API keys.

### Windows

```powershell
git clone https://github.com/sriharshaduppalli/ChipSutra-VLSI-LLM.git
cd ChipSutra-VLSI-LLM
.\setup.ps1 -InstallDependencies -Tag 3b
.\scripts\verify.ps1             # smoke test the default tag
```

The default tag (`CHIPSUTRA_VLSI_DEFAULT_TAG` in `toolchain.env`, currently `3b`) matches ChipSutra Docker. Use `-Tag 7b` for one size or `-Tag all` for every Modelfile.

### Linux / macOS

```bash
git clone https://github.com/sriharshaduppalli/ChipSutra-VLSI-LLM.git
cd ChipSutra-VLSI-LLM
chmod +x scripts/*.sh
./scripts/create-all.sh          # every Modelfile; or: ./scripts/create-all.sh 3b 7b
./scripts/verify.sh              # smoke test the default tag
```

### Configuration

`toolchain.env` holds every setting the scripts use: model name, default tag, Ollama URL,
Ollama download URL and winget ID, and the CI Python version. It is generated from ChipSutra's
`toolchain.json`, so do not edit it here. To change a value for one run, set an environment
variable with the same name, for example `OLLAMA_URL=http://gpu-box:11434 ./scripts/verify.sh` or
`$env:CHIPSUTRA_VLSI_DEFAULT_TAG='7b'; .\setup.ps1`. Two more overrides: `CHIPSUTRA_VLSI_MODELFILES`
points the scripts at another Modelfile folder, and `OLLAMA_WINDOWS_DIR` names a non-default Ollama
install folder on Windows.

### Manual (any OS)

```bash
ollama pull qwen2.5-coder:3b
ollama create chipsutra-vlsi:3b -f modelfiles/Modelfile.3b
ollama run chipsutra-vlsi:3b "Write SVA for a 2-deep FIFO full/empty"
```

## Use with ChipSutra

In `ChipSutra/backend/.env`:

```env
OLLAMA_URL=http://localhost:11434
OLLAMA_MODEL=chipsutra-vlsi:3b
```

Docker Compose in [ChipSutra](https://github.com/sriharshaduppalli/ChipSutra) builds `chipsutra-vlsi:3b` automatically on first `docker compose up` (see `models/chipsutra-vlsi/`, which is exported to this repo).

## Use elsewhere

Any app that speaks Ollama’s HTTP API can use the same model name:

```bash
curl http://localhost:11434/api/chat -d '{
  "model": "chipsutra-vlsi:3b",
  "messages": [{"role":"user","content":"Generate a UVM sequence for AXI burst"}],
  "stream": false
}'
```

Works with Open WebUI, Continue, LangChain, Cursor local models, etc.

## What this is (and isn’t)

| | |
|---|---|
| **Is** | A **specialized system prompt + parameters** on top of Qwen2.5-Coder (Ollama `create`) |
| **Is** | 100% local inference after base weights are downloaded |
| **Isn’t** | A separate multi-GB “custom weights” file in Git (bases are pulled by Ollama) |
| **Future** | Optional **LoRA fine-tune** — see [docs/FINE_TUNING.md](./docs/FINE_TUNING.md) |

## Repository layout

```
modelfiles/          Modelfile.<tag>: one per model size (1.5b, 3b, 7b, 14b)
prompts/             RAG knowledge corpus (the SYSTEM prompt lives in the Modelfiles)
scripts/             common.sh/.ps1 (shared settings), create-all, verify, setup-windows
tests/               Repo consistency and script tests (CI)
docs/                Accuracy roadmap + optional LoRA path
toolchain.env        Generated settings; env vars of the same name override
CHANGELOG.md         Release notes
VERSION              Semver synced into ChipSutra
LICENSE              MIT
```

## Updating the model

1. Edit the Modelfiles, prompts or `toolchain.json` in ChipSutra (`models/chipsutra-vlsi/`), and bump `VERSION` there.
2. Export from ChipSutra: `python scripts/export_vlsi_llm.py --repo ../ChipSutra-VLSI-LLM`.
3. Update `CHANGELOG.md` here.
4. Re-run `scripts/create-all.sh` / `.ps1`.
5. ChipSutra's weekly drift check fails if this repo falls behind.

Accuracy roadmap: [docs/ACCURACY_AND_KNOWLEDGE.md](./docs/ACCURACY_AND_KNOWLEDGE.md).

## License

MIT — see [LICENSE](./LICENSE). Qwen2.5-Coder weights are subject to [Alibaba’s license](https://github.com/QwenLM/Qwen2.5-Coder); use complies with their terms for research and commercial use.

## Contact

- ChipSutra: https://github.com/sriharshaduppalli/ChipSutra  
- Email: verification@chipsutra.ai
