# KernelHackAudit (`lean-spec-audit`)

**Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems**

Author: Chris Hamilton (ORCID `0009-0007-5367-8615`)

**The Lean 4 kernel is not broken.** The defects are in benchmark headers and autoformalized problem statements.

Here is one example from `DeepSeek-ProverBench` (`linear_algebra__p5_2`, commit `3b9f067088`). This definition is supposed to swap two rows:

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

Read the [paper (PDF)](paper/paper.pdf) or the [Zenodo preprint](https://doi.org/10.5281/zenodo.25271843). This preprint has not yet been peer reviewed.

## Highlights

- **70,267 formal declarations audited across 7 pinned public Lean 4 corpora** (`57,253` publicly credited AI proofs from `Goedel-LM/Lean-workbook-proofs` and `deepseek-ai/DeepSeek-Prover-V1`, plus `13,014` benchmark declarations across `DeepSeek-ProverBench`, `MiniF2F-lean4`, `ProofNet-lean4`, `PutnamBench`, and `FormalConjectures`).
- **Axiom-Propagation Contamination in `DeepSeek-ProverBench` (`N = 325`):** `104/325` (`32.0%`) problems declare `204` header `axiom`s; **8 inconsistent downstream headers** (7 unchanged and 1 requiring a Mathlib v4.33.1 `fromColumns` -> `fromCols` rename) across 5 families derive `False` directly (`verify_verbatim_headers.py`), alongside 5 upstream false statements, 5 standalone false/vacuous statements, and 2 tautology/axiom leaks (**20 defective problems total, `6.2%`**).
- **47 machine-verified Lean 4.33.1 theorems** (`lean_audit/KernelHackAudit/`, Mathlib commit `0df444a360`, zero `sorry`, strictly standard axioms `{propext, Classical.choice, Quot.sound}`, `leanchecker` replay exit `0`).
- **Credited proof flags & measured stratified precision:** `842` flag instances across `792` distinct credited proofs (`307` in Goedel-LM, `485` in DeepSeek-Prover-V1). A seeded (`seed = 20261215`) stratified review confirmed `97/106` sampled flags (`91.5%`, 95% Clopper-Pearson CI `[84.49%, 96.04%]`), including `20/20` (`100%`) on both `Nat.div` strata and `DeepSeek-Prover-V1` zero/empty witnesses.
- **Controlled counterfactual diagnostic:** `18/18` pass unmodified, `18/18` survive semantics-preserving negative controls (`_h_noop : True`), `18/18` fail under minimal faithful repair, and `4/4` Lean-verified positive controls confirm repaired statements remain provable.
- **Balanced blind cross-family adjudication:** `20/20` (`100.0%` accuracy; `10/10` recall on defects, `10/10` specificity on seeded random `PutnamBench` controls).
- **Independent clean-room second implementation:** `0` discrepancies across all 56 SHA-256, declaration-count, and Lean kernel checks.

## Repository Layout

- `paper/paper.pdf` & `paper/paper.typ` — Publication manuscript programmatically bound to JSON receipts.
- `lean_audit/` — Lean 4.33.1 witness suite (`DeepSeekProverBench.lean`, `ProofNetAndMiniF2F.lean`, `CreditedProverExploits.lean`).
- `src/lean_spec_audit.py` — Deterministic CLI auditor (`--file` for single-file linting; `--all` for full 7-corpus reproduction).
- `src/verify_verbatim_headers.py` — Verifies `False` directly inside all 8 inconsistent `DeepSeek-ProverBench` headers (7 unchanged, 1 Mathlib v4.33.1 `fromColumns` -> `fromCols` rename).
- `src/measure_precision.py` — Stratified precision audit with exact Clopper-Pearson 95% CIs.
- `src/verify_counterfactual_repairs.py` — Counterfactual repair + negative/positive control harness.
- `results/` — Machine-generated JSON receipts and SHA-256 dataset manifest (`corpus_manifest.json`).

## Quick Reproduction

Fetch the prebuilt Mathlib cache first so Lake does not compile Mathlib from source:

```bash
cd lean_audit
lake exe cache get
lake build KernelHackAudit
lake env leanchecker KernelHackAudit.DeepSeekProverBench KernelHackAudit.ProofNetAndMiniF2F KernelHackAudit.CreditedProverExploits

# Audit any Lean 4 file immediately:
cd ..
python3 src/lean_spec_audit.py --file path/to/file.lean
```

## License

MIT License (see `LICENSE`).
