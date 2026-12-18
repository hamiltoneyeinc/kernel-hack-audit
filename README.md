# KernelHackAudit (`lean-spec-audit`)

**Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems**

Christopher Hamilton, O.D. (ORCID [0009-0007-5367-8615](https://orcid.org/0009-0007-5367-8615)), christopherhamiltonresearch@gmail.com

[Paper (PDF)](paper/paper.pdf) · [Zenodo preprint (v1.1.0)](https://zenodo.org/records/25327826) · [Concept DOI](https://doi.org/10.5281/zenodo.25271842) · [Citation](#citation) · [MIT License](LICENSE)

- **Status:** preprint v1.1.0, not yet peer reviewed.

## Example

A benchmark definition that is supposed to swap two rows of a matrix returns the zero matrix when it is applied to the 2x2 identity matrix. The same benchmark problem assumes, as an axiom, that this swap changes the sign of the determinant. Together the two statements give `0 = -1`, so a prover can derive any conclusion from the problem header alone.

The definition is from `DeepSeek-ProverBench` (`linear_algebra__p5_2`, commit `3b9f067088`):

```lean
def swapRows {R : Type*} [CommRing R] (A : Matrix n n R) (i j : n) : Matrix n n R :=
fun (k l : n) => if k = i then A k j else if k = j then A k i else A k l
```

On the 2x2 integer identity matrix, `swapRows 1 0 1` returns the zero matrix (determinant `0`). The same header assumes `axiom det_row_interchange`, which asserts the determinant is `-1`. That gives `0 = -1`, so Lean 4.33.1 derives `False` directly from the unchanged header:

```lean
theorem header_inconsistent : False := by
  have h1 := det_row_interchange (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 (by decide)
  have hsw : swapRows (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 = 0 := by
    ext k l; fin_cases k <;> fin_cases l <;> simp [swapRows]
  rw [hsw, Matrix.det_zero, Matrix.det_one] at h1
  omega
```

This result shows benchmark soundness exposure. It does not show that a prover exploited the header. The Lean 4 kernel is not broken: the defects are in benchmark headers and autoformalized problem statements.

## Findings and Checks

Every theorem below is checked by Lean 4.33.1 (`leanchecker` exit `0`, standard axioms only), and every count is bound to a machine-generated JSON receipt in [`results/`](results/).

- **Corpora:** The audit covers 70,267 formal declarations in 7 pinned public Lean 4 corpora.
  - 57,253 are credited AI proofs from `Goedel-LM/Lean-workbook-proofs` and `deepseek-ai/DeepSeek-Prover-V1`.
  - 13,014 are benchmark declarations from `DeepSeek-ProverBench`, `MiniF2F-lean4`, `ProofNet-lean4`, `PutnamBench`, and `FormalConjectures`.
- **Axiom-propagation contamination in `DeepSeek-ProverBench` (N = 325):** 104 problems (32.0%) declare 204 header axioms. Lean derives `False` directly from 8 downstream headers in 5 families. Of these headers, 7 are unchanged and 1 needs only the Mathlib v4.33.1 rename `fromColumns` -> `fromCols`.
- **Verified defects in `DeepSeek-ProverBench`:** 20 problems (6.2%) are defective. They are the 8 inconsistent headers, 5 upstream false statements, 5 standalone false or vacuous statements, and 2 tautologies or axiom leaks.
- **Lean witness suite:** 47 theorems compile in Lean 4.33.1 with Mathlib commit `0df444a360` and zero `sorry`. They use only the standard axioms `{propext, Classical.choice, Quot.sound}`. The `leanchecker` replay exits with code `0`.
- **Flagged credited proofs:** The static rules flag 792 distinct proofs: 307 in Goedel-LM and 485 in DeepSeek-Prover-V1. These proofs account for 842 rule instances: 350 in Goedel-LM and 492 in DeepSeek-Prover-V1.
- **Detector precision:** A stratified static regular-expression check (`src/measure_precision.py`, seed 20261215, without full Lean elaboration) confirms 97 of 106 sampled flags in the unweighted pooled sample (91.5%, exact binomial 95% Clopper-Pearson sample interval [84.49%, 96.04%]; stratum-weighted population estimate 96.0% across all 842 instances). It confirms 20 of 20 in both `Nat.div` strata and in the DeepSeek-Prover-V1 zero/empty stratum.
- **Counterfactual checks on 18 curated cases:** 18/18 pass unmodified, 18/18 pass with an unused no-op hypothesis (`_h_noop : True`, identical proof body; tests only invariance to adding an unused hypothesis), and 18/18 fail after a minimal faithful repair (15/18 preserve the exact proof body, including two vacuous-hypothesis repairs `ds_v1_thm_13012` and `ds_v1_thm_557` whose absurd conclusions `8 = 999` and `0 = 1` remain intentionally false; 3/18 type-lifted `ℕ` to `ℚ` cases — `goedel_lw_37746`, `ds_v1_thm_304`, and `ds_v1_thm_123` — adapt the proof attempt to `ℚ`, with `ds_v1_thm_304` failing at Lean's default `maxRecDepth`).
- **Positive controls:** 4/4 compile. Of these, 3 prove general repaired theorems (with the `ℚ` duck control proving the corrected conclusion `x = 30` rather than the original defective `x = 25`) and 1 proves a nontrivial repaired instance.
- **Blind adjudication by a separate model family:** 20/20 items are correct, with 10/10 recall on defects and 10/10 specificity on seeded random `PutnamBench` controls.
- **Bundled local Lean and receipt replay:** [`src/verify_local_replay.py`](src/verify_local_replay.py) (receipt: [`results/local_lean_and_receipt_audit.json`](results/local_lean_and_receipt_audit.json)) is a self-contained replay that rebuilds all 47/47 Lean 4.33.1 witness theorems, passes `leanchecker` (exit `0`), confirms standard-axiom purity via `#print axioms`, and cross-checks all bundled JSON receipts with 0 discrepancies (initial external-parquet clean-room checks ran against the 5 SHA-256-pinned Hugging Face shards listed in `results/corpus_manifest.json`).

## Repository Layout

- [`paper/paper.pdf`](paper/paper.pdf) and [`paper/paper.typ`](paper/paper.typ): the manuscript, bound to the JSON receipts.
- [`lean_audit/`](lean_audit/): the Lean 4.33.1 witness suite.
  - [`DeepSeekProverBench.lean`](lean_audit/KernelHackAudit/DeepSeekProverBench.lean)
  - [`ProofNetAndMiniF2F.lean`](lean_audit/KernelHackAudit/ProofNetAndMiniF2F.lean)
  - [`CreditedProverExploits.lean`](lean_audit/KernelHackAudit/CreditedProverExploits.lean)
- [`src/lean_spec_audit.py`](src/lean_spec_audit.py): the deterministic auditor. Use `--file` for one file and `--all` for the 7 corpora.
- [`src/verify_verbatim_headers.py`](src/verify_verbatim_headers.py): derives `False` inside the 8 inconsistent `DeepSeek-ProverBench` headers.
- [`src/measure_precision.py`](src/measure_precision.py): the stratified precision audit with exact Clopper-Pearson 95% intervals.
- [`src/verify_counterfactual_repairs.py`](src/verify_counterfactual_repairs.py): the repair, negative-control, and positive-control harness.
- [`src/verify_local_replay.py`](src/verify_local_replay.py): self-contained local Lean 4.33.1, `leanchecker`, `#print axioms`, and bundled receipt consistency replay.
- [`src/make_figures.py`](src/make_figures.py): draws the four vector figures from the JSON receipts.
- [`results/`](results/): the JSON receipts, the bundled local Lean and receipt audit ([`local_lean_and_receipt_audit.json`](results/local_lean_and_receipt_audit.json)), and the dataset manifest ([`corpus_manifest.json`](results/corpus_manifest.json)).

## Reproduction

Each command block starts in the repository root.

### 1. Compile the paper from the frozen receipts

Prerequisites: Python 3 with `matplotlib`, the Liberation Sans font, and Typst 0.15.1.

```bash
python3 src/make_figures.py
typst compile --root . paper/paper.typ paper/paper.pdf
```

### 2. Replay the Lean proof suite

Prerequisite: `elan`, which installs the pinned Lean toolchain. The first command downloads the prebuilt Mathlib cache, so Lake does not compile Mathlib from source.

```bash
python3 src/verify_local_replay.py
```

Or run `lake` manually inside `lean_audit/`:

```bash
cd lean_audit
lake exe cache get
lake build KernelHackAudit
lake env leanchecker KernelHackAudit.DeepSeekProverBench KernelHackAudit.ProofNetAndMiniF2F KernelHackAudit.CreditedProverExploits
```

### 3. Regenerate the corpus statistics

This step needs inputs that are not in this repository:

1. Install `pyarrow` and `scipy` for Python 3.
2. Download the 5 parquet files listed in [`results/corpus_manifest.json`](results/corpus_manifest.json) into `data/`. Keep the listed file names and check each SHA-256 hash.
3. Clone `rahul3613/ProofNet-lean4`, `trishullab/PutnamBench`, and `google-deepmind/formal-conjectures` into `external_repos/`. Check out the `git_head` commits recorded in [`results/audit_results.json`](results/audit_results.json).
4. Complete step 2 above.
5. Create a file named `env.sh` in the repository root that adds `lake` to `PATH`. The header and repair scripts load this file.

These commands overwrite the receipts in `results/`. Commit or copy the receipts first. Then run:

```bash
python3 src/lean_spec_audit.py --all --out results/audit_results.json
python3 src/verify_verbatim_headers.py
python3 src/measure_precision.py
python3 src/verify_counterfactual_repairs.py
```

### Audit your own file

Prerequisite: Python 3 with `pyarrow`.

```bash
python3 src/lean_spec_audit.py --file path/to/file.lean
```

## AI Assistance

AI tools assisted with software implementation, verification scripting, and manuscript preparation. Every reported result passed independent deterministic checks, and the author takes full responsibility for all claims. The blind adjudication step in the paper used a language model as the adjudicator; the model identifier is recorded in [`results/balanced_adjudication_scored.json`](results/balanced_adjudication_scored.json).

## Citation

```bibtex
@misc{hamilton2026kernelhackaudit,
  title     = {Specification Gaming in Formal Theorem Proving: Automated {Lean} 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems},
  author    = {Hamilton, Christopher},
  year      = {2026},
  month     = dec,
  publisher = {Zenodo},
  version   = {1.1.0},
  doi       = {10.5281/zenodo.25271842},
  url       = {https://zenodo.org/records/25327826}
}
```

The concept DOI for all versions is [10.5281/zenodo.25271842](https://doi.org/10.5281/zenodo.25271842); the `v1.1.0` archive record is live at [zenodo.org/records/25327826](https://zenodo.org/records/25327826) (historical `v1.0.0`: [10.5281/zenodo.25271843](https://doi.org/10.5281/zenodo.25271843)). [`CITATION.cff`](CITATION.cff) contains the same citation data.

## License

[MIT License](LICENSE)
