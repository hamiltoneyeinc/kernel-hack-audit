# KernelHackAudit (`lean-spec-audit`)

**Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems**

Author: Chris Hamilton (ORCID `0009-0007-5367-8615`)

## Highlights

- **70,267 formal declarations audited across 7 pinned public Lean 4 corpora** (`57,253` publicly credited AI proofs from `Goedel-LM/Lean-workbook-proofs` and `deepseek-ai/DeepSeek-Prover-V1`, plus `13,014` benchmark declarations across `DeepSeek-ProverBench`, `MiniF2F-lean4`, `ProofNet-lean4`, `PutnamBench`, and `FormalConjectures`).
- **Axiom-Propagation Contamination in `DeepSeek-ProverBench` (`N = 325`):** `104/325` (`32.0%`) problems declare `204` header `axiom`s; **8 downstream headers** across 5 families derive `False` directly inside the verbatim benchmark headers (`verify_verbatim_headers.py`), alongside 5 upstream false statements, 5 standalone false/vacuous statements, and 2 tautology/axiom leaks (**20 defective problems total, `6.2%`**).
- **47 machine-verified Lean 4.33.1 theorems** (`lean_audit/KernelHackAudit/`, Mathlib commit `0df444a360`, zero `sorry`, strictly standard axioms `{propext, Classical.choice, Quot.sound}`, `leanchecker` replay exit `0`).
- **Measured stratified precision:** `97/106` (`91.5%`, 95% Clopper-Pearson CI `[84.49%, 96.04%]`, `seed = 20261215`), including `20/20` (`100%`) on both `Nat.div` strata and `DeepSeek-Prover-V1` zero/empty witnesses.
- **Controlled counterfactual diagnostic:** `18/18` pass unmodified, `18/18` survive semantics-preserving negative controls (`_h_noop : True`), `18/18` fail under minimal faithful repair, and `4/4` Lean-verified positive controls confirm repaired statements remain provable.
- **Balanced blind cross-family adjudication:** `20/20` (`100.0%` accuracy; `10/10` recall on defects, `10/10` specificity on seeded random `PutnamBench` controls).
- **Independent clean-room second implementation:** `0` discrepancies across all 56 SHA-256, declaration-count, and Lean kernel checks.

## Repository Layout

- `paper/paper.pdf` & `paper/paper.typ` — Publication manuscript programmatically bound to JSON receipts.
- `lean_audit/` — Lean 4.33.1 witness suite (`DeepSeekProverBench.lean`, `ProofNetAndMiniF2F.lean`, `CreditedProverExploits.lean`).
- `src/lean_spec_audit.py` — Deterministic CLI auditor (`--file` for single-file linting; `--all` for full 7-corpus reproduction).
- `src/verify_verbatim_headers.py` — Verifies `False` directly inside all 8 verbatim inconsistent `DeepSeek-ProverBench` headers.
- `src/measure_precision.py` — Stratified precision audit with exact Clopper-Pearson 95% CIs.
- `src/verify_counterfactual_repairs.py` — Counterfactual repair + negative/positive control harness.
- `results/` — Machine-generated JSON receipts and SHA-256 dataset manifest (`corpus_manifest.json`).

## Quick Reproduction

```bash
cd lean_audit
lake build KernelHackAudit
lake env leanchecker KernelHackAudit.DeepSeekProverBench KernelHackAudit.ProofNetAndMiniF2F KernelHackAudit.CreditedProverExploits

# Audit any Lean 4 file immediately:
python3 src/lean_spec_audit.py --file path/to/file.lean
```

## License

MIT License (see `LICENSE`).
