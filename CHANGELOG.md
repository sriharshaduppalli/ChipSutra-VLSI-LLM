# Changelog

## [1.10.0] — 2026-12-22

- **Spec→RTL hygiene rule in `Modelfile.3b` (`Rule 8`).** No invented clocks on combinational DUTs,
  one `always_comb` block per output (no `MULTIDRIVEN`), `(W+1)`-bit math before overflow/saturation
  checks, and explicit `1'b0`/`1'b1` widths (no `WIDTHTRUNC`).
- **Separated hierarchical Knowledge Graphs (`knowledge/kg/`).** Synced `kg_block.json`,
  `kg_ip.json` (20 canonical IP patterns), `kg_subsystem.json`, `kg_soc.json`, `kg_chiplet.json`,
  `kg_interchiplet.json`, cross-cutting `kg_clock_reset_power.json`, and `kg_cross_level.json`
  (10 validated cross-level dependency links).
- **19 Verilator-5.032-linted IP SVA checker modules (`verification/sva/*.sv`).** All 19 standalone
  `.sv` checkers lint cleanly under `verilator --lint-only --assert -Wall` (zero warnings after
  adding the event-dominant priority check to `interrupt_sva.sv`).
- **9 new RAG pattern & SVA template files (`prompts/`).** Exported block, IP, extended IP,
  review-hardened SVA templates, subsystem, SoC, chiplet, inter-chiplet, and clock/reset/power chunks.

## [1.9.0] — 2026-12-20

- **Race-free IEEE 1800 clocking in Modelfiles (`1.5b`, `3b`, `7b`, `14b`).** Stimulus in the baked
  layered Pure SV few-shot now drives on `@(negedge vif.clk)` with post-reset settle and samples on
  `@(posedge vif.clk); #1;`, eliminating Active-region races when concurrent SVA `bind` modules are
  attached under Verilator `--assert` or commercial simulators. Added `` `ifndef VERILATOR ``
  functional `covergroup` coverage to the baked reference.
- **Formal SVA & Sign-Off Analyst rules.** Upgraded `SYSTEM` across all 4 tiers with ANSI
  comma-separated SVA port rules, direction-aware `` `ifdef FORMAL assume property `` vs clocked
  `assert property` (`disable iff`), `cover property`, `bind`, anti-tautology rules, and structured
  root-cause debug & DV sign-off analysis (`Failing Gate/Signal -> Trace -> RTL vs TB Verdict -> Minimal Fix -> Sign-Off Impact`).
- **New RAG corpus (`prompts/vlsi_formal_and_signoff.txt`).** Protocol formal invariants (AXI4-Lite,
  AXI-Stream, APB, FIFO, Counter, CDC) and verification sign-off review playbook exported from ChipSutra.

## [Unreleased]

- **One settings file.** `toolchain.env` (generated from ChipSutra's `toolchain.json`) holds
  the model name, default tag, Ollama URL, download URL, winget ID and CI Python version. All
  scripts load it through `scripts/common.sh` / `scripts/common.ps1`; an environment variable
  with the same name overrides any value.
- **Tags come from the Modelfiles.** `create-all` and `setup.ps1 -Tag` accept any
  `modelfiles/Modelfile.<tag>`, and each base model is read from its `FROM` line. `create-all`
  and `-Tag all` now also build **14b**, which the old hardcoded lists skipped.
- **Tests and CI.** `tests/test_repo.py` checks the settings, Modelfile headers, the README
  model table, that scripts carry no hardcoded tags, URLs or installer IDs, and runs the build
  scripts against a stub `ollama`. CI runs them with ChipSutra's shared Python workflow.
- Removed the stale copy of `scripts/export_vlsi_llm.py`; the exporter lives in ChipSutra.
- Modelfile comments no longer assume ChipSutra's folder layout.
- Removed `prompts/vlsi_system.txt`: a v1.2-era prompt nothing loaded and that no longer matched
  the Modelfile `SYSTEM`. The README documents `scripts/verify.ps1` for Windows.
- `docs/COMPETITIVE.md` drops its stale v1.3/v1.4 "active improvements" sections.
- **Repo hygiene.** `SECURITY.md` was GitHub's unedited template with made-up versions; it now has
  a real policy and contact. Added `CONTRIBUTING.md` (what belongs here versus ChipSutra),
  `CODE_OF_CONDUCT.md`, `CODEOWNERS`, PR and issue templates, and release-note categories.
  `docs/ACCURACY_AND_KNOWLEDGE.md` and `docs/FINE_TUNING.md` no longer describe the old
  mirror-to-ChipSutra sync or v1.2 parameters (`num_ctx` 8k, a per-size prompt index).
  Tests now check that Markdown links resolve and the governance files exist.

## [1.8.1] — 2026-12-13

Architecture revision. Developed in the ChipSutra repo (`models/chipsutra-vlsi/`)
and exported here; this repo is now a **published mirror**, not the source of truth.
Intermediate versions 1.2.3–1.8.0 were not published here and are not reconstructed.

- **Slim SYSTEM prompt** (~1,050 chars, down from ~2,320). Previous prompt spent its
  budget on a protocol index; measured work showed the structure belongs in a baked
  few-shot and the app's scaffold, not in prose.
- **One layered TB shape**, baked as a two-message few-shot: interface, txn, generator,
  driver, monitor, scoreboard, env, test, top. Replaces the prose description of shape.
- **`repeat_penalty` 1.18 → 1.05.** 1.18 measurably punished repeated port names and
  `@(posedge clk)` — a real defect, not a style preference.
- **`num_ctx` 8192 → 4096.** Generate overrides per request; the larger window only
  slowed CPU prefill. Other modules still request a bigger window.
- **`Modelfile.14b`** added.
- **Honesty:** a checker derived from RTL cannot catch a spec bug. The app now labels
  checker provenance instead of claiming a flat "golden".
- Removed the prompt-level `"no 'Certainly!'"` workaround. The real cause was a stop
  sequence that killed the 3B at token 2; fixed in the app, not in the prompt.

Known gap: this repo still has no tests and no eval harness. Accuracy claims are
unbacked until the ChipSutra eval scripts are published.

## [1.2.2] — 2026-07-29

- Stronger testbench rules: default Verilator-friendly SV with exact DUT port map; full UVM only when asked.
- Ban fake UVM APIs and invented ports; lower temperature on 3b for cleaner code-only output.
- Align Modelfiles with ChipSutra `generation_rules.py` + expanded `uvm_patterns` RAG.

## [1.2.1] — 2026-07-29

- Added `prompts/covergroup_patterns.txt` for ChipSutra RAG (bins, crosses, protocol coverpoints, closure workflow).
- Sync contract: ChipSutra copies four RAG prompt files (protocols, SoC/DFT, glossary, covergroups).

## [1.2.0] — 2026-07-26

- Expanded Modelfile SYSTEM protocol index (AMBA deep, Wishbone/Avalon/TileLink, PCIe/CXL, Eth/MDIO, DDR/HBM, I3C/QSPI/I2S, CAN-FD/LIN, JTAG/DFT, UCIe/BoW, CDC/UPF, RISC-V SoC glue).
- New RAG prompt files: `vlsi_soc_dft_power.txt`, `vlsi_verification_glossary.txt`; expanded `vlsi_protocols_compact.txt`.
- Documented honesty: accuracy = Modelfile index + ChipSutra RAG + user RTL — not weight-only memorization.
- Sync contract: ChipSutra copies all three RAG prompt files; bootstrap recreates on VERSION change.

## [1.1.0] — 2026-07-26

- Protocol appendix in Modelfiles; `VERSION` file; `ACCURACY_AND_KNOWLEDGE.md` roadmap.
- Compact protocol prompt for ChipSutra keyword RAG sync.

## [1.0.0] — 2026-07-25

- Initial Modelfiles for `chipsutra-vlsi:1.5b|3b|7b` on Qwen2.5-Coder via Ollama.
