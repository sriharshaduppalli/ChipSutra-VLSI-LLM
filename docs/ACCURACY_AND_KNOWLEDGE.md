# Accuracy, knowledge, and “learning” for ChipSutra-VLSI

ChipSutra-VLSI is **not** a continuously self-updating brain like a hosted ChatGPT with live training. It is:

1. **Qwen2.5-Coder** (open weights, via Ollama)
2. Plus a **fixed SYSTEM prompt** (Modelfile) and parameters
3. Plus **your RTL/spec/logs** injected at request time by the ChipSutra app

Improving “accuracy” means improving **those layers** — not expecting the base model to magically learn new protocols overnight.

---

## What works today (Modelfile + ChipSutra RAG)

| Layer | What we did |
|-------|-------------|
| **Prompt** | A slim SYSTEM prompt plus one baked layered-testbench example. Protocol coverage comes from the RAG files, not the prompt |
| **Knowledge files** | `vlsi_protocols_compact.txt`, `vlsi_soc_dft_power.txt`, `vlsi_verification_glossary.txt` + ChipSutra UVM/SVA/debug |
| **Context** | ChipSutra module prompts + RTL port parse + optional tool_log |
| **Params** | Low temperature (0.08 to 0.15 by size), `repeat_penalty` 1.05, `num_ctx` 4096 (8192 on 14b). ChipSutra overrides the window per request |

**Honesty:** Weights cannot memorize every VLSI standard, so coverage comes from the RAG files in `prompts/`. Always prefer user RTL/spec; never invent timing.

---

## What “learning graphs” would mean (roadmap)

A **knowledge graph** (protocols ↔ signals ↔ properties ↔ coverage points) is **not stored inside Ollama** today. Practical paths:

### Path 1 — RAG in ChipSutra (recommended next for OSS)

- Store **curated** markdown/JSON: AXI rules, CAN frame diagram, UVM patterns, debug playbooks.
- On **Generate**, ChipSutra retrieves chunks from `backend/knowledge/` (keyword RAG in `rag.py`) and prepends to the system prompt.
- **Shipped** in ChipSutra main. Extend `backend/knowledge/*.txt` there; the four RAG files in `prompts/` here are exported from it.
- **Shipped extras:** `uvm_patterns.txt`, `sva_patterns.txt`, `sim_debug_playbook.txt`, `covergroup_patterns.txt`.
- **Next:** embeddings / vector index for larger libraries; optional graph edges between protocol entities.

### Path 3 — Tool-augmented generation (ChipSutra + EDA tools)

- Parse ports with regex (`rtl_ports.py`); Verilator/slang for richer AST later.
- Pass **structured port list** into the Generate system prompt (**shipped**).
- Run lint/sim; feed logs via `tool_log` + `prior_output` into regenerate/debug (**shipped** API fields).

### Path 2 — LoRA / fine-tune (this repo + GPU)

- Build JSONL from **reviewed** pairs (RTL in → UVM/SVA out) on open DUTs (Ibex, FIFO, CAN ctrl).
- Train adapter; import GGUF into Ollama as `chipsutra-vlsi:3b-ft`.
- See [FINE_TUNING.md](./FINE_TUNING.md).

### Path 4 — Bigger base model / cloud fallback

- `chipsutra-vlsi:7b` locally; optional Claude/GPT keys in ChipSutra for hard SoC blocks.

**Avoid:** Claiming the Modelfile “learns” from every user session without an explicit training pipeline and consent.

---

## Curated knowledge to add over time

| Domain | Source style | Use |
|--------|----------------|-----|
| Protocols | Accellera / ARM AMBA summaries, ISO CAN, PCIe base spec outlines | RAG chunks + prompt appendix |
| UVM | UVM 1.2 cookbook patterns | Few-shot examples in JSONL for LoRA |
| SVA | OpenRVVI / formal examples | Golden properties in regression suite |
| Sim debug | Common UVM message catalog | Debug module templates |
| Coverage | Covergroup patterns per protocol | `coverage_holes` module |

License: only **redistributable** text in public repos; keep proprietary customer IP out of public graphs.

---

## Versioning & sync with ChipSutra

ChipSutra is canonical; this repo is exported from it. See [CONTRIBUTING.md](../CONTRIBUTING.md).

1. Change the Modelfiles or prompts in ChipSutra (`models/chipsutra-vlsi/`) and bump its **`VERSION`**.
2. Export: `python scripts/export_vlsi_llm.py --repo ../ChipSutra-VLSI-LLM`, then review, commit and merge here.
3. Tag `v<VERSION>` on GitHub (it must match `VERSION`).
4. Rebuild Ollama tags: `scripts/create-all.sh` (or `.ps1`), or Docker `ollama-bootstrap.sh`, which recreates tags when `VERSION` changes.

ChipSutra's weekly **Check ChipSutra-VLSI mirror** workflow fails if this repo drifts from the export.

---

## How to measure accuracy

- **Golden regression:** fixed DUTs + expected SVA/TB snippets (human-reviewed).
- **Lint pass rate:** Verilator `--lint-only` on generated RTL subset.
- **User feedback loop:** thumbs on generations (ChipSutra roadmap) → export for LoRA.

Update this doc as RAG or fine-tuned tags ship.
