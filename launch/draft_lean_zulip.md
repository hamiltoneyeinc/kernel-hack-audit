# KernelHackAudit — Lean Zulip Announcement Draft (Staged Only, Never Auto-Posted)
# Suggested stream: #Machine Learning for Theorem Proving (or #announce)
# Topic: KernelHackAudit: Auditing 70,267 Lean 4 formalizations for Nat.div, zero-witness, and header-axiom defects

Hi everyone,

I am sharing an open-source (MIT) preprint (not yet peer reviewed) and Lean 4.33.1 verification suite (`KernelHackAudit`) that audits specification gaming across 70,267 formal statements from 7 public Lean 4 corpora (`Goedel-LM/Lean-workbook-proofs`, `DeepSeek-Prover-V1`, `DeepSeek-ProverBench`, `MiniF2F-lean4`, `ProofNet-lean4`, `PutnamBench`, and `Formal Conjectures`).

**Key verified findings (all 47 witness theorems check with zero `sorry`, strictly standard axioms `{propext, Classical.choice, Quot.sound}`, and `leanchecker` exit 0):**

1. **Verbatim `DeepSeek-ProverBench` header inconsistency (`8/8`):** `104/325 (32.0%)` problems declare `204` custom header `axiom`s. Running `src/verify_verbatim_headers.py` compiles `theorem header_inconsistent : False` directly inside 8 verbatim benchmark headers (`linear_algebra__p4_2`, `p5_2`, `p5_3`, `p8_2`, `p8_3`, `p10_2`, `p10_3`, `p19_3`; 7 with zero edits and `p19_3` with a single `fromColumns -> fromCols` rename for Mathlib v4.33.1), with `#print axioms` directly implicating each header's own axiom. Combined with 12 false/vacuous/tautological problems, `20/325 (6.2%)` benchmark problems are machine-verified defective.
2. **Credited AI proof corpora (`57,253` proofs):** Static auditing flags `307/29,750 (1.03%)` theorems in `Goedel-LM/Lean-workbook-proofs` and `485/27,503 (1.76%)` in `DeepSeek-Prover-V1` across `Nat.div` truncation, zero/empty witnesses, and `Nat.sub` truncation (`842` rule instances across `792` distinct proofs). A seeded (`20261215`) stratified static regex check on `106` sampled flags confirmed `97/106` (`91.5%` unweighted pooled sample, Clopper–Pearson 95% sample CI `[84.49%, 96.04%]`; `96.0%` stratum-weighted; `20/20` on both `Nat.div` strata).
3. **Controlled counterfactual repairs & specificity:** Across `18` curated exploits, `18/18` original credited proofs pass Lean 4.33.1, `18/18` survive an unused no-op hypothesis (`_h_noop : True`, testing only invariance to adding an unused hypothesis), `18/18` fail after minimal faithful repair (`15/18` preserving the exact proof body, including two vacuous-hypothesis repairs whose absurd conclusions `8 = 999` and `0 = 1` remain intentionally false; `3/18` type-lifted to `ℚ` adapting the proof attempt, with `ds_v1_thm_304` hitting default `maxRecDepth`), and `4/4` repaired positive controls compile in Lean 4.33.1 (`3` general theorems with the duck control proving the corrected `x = 30` rather than `25`, `1` instance). A balanced 20-case blind evaluation achieved `10/10` recall on defects and `10/10` specificity on seeded random `PutnamBench` clean controls.
4. **Upstream attribution:** We explicitly cite prior community defect tracking in `ProofNet-lean4` Issue `#11` and `PutnamBench` Issue `#378` (with `PutnamBench` showing `0/672` static flags and `Formal Conjectures` showing `0` confirmed `Nat.div` bugs).

Everything (Lean 4.33.1 suite pinned to Mathlib `0df444a3`, Python linter, verbatim header runner, counterfactual harness, and bundled local Lean/receipt replay `src/verify_local_replay.py` + `results/local_lean_and_receipt_audit.json`) is released under MIT:

- Preprint DOI (v1.1.0): https://doi.org/10.5281/zenodo.25327826 (Concept DOI: https://doi.org/10.5281/zenodo.25271842)
- GitHub repository: https://github.com/hamiltoneyeinc/kernel-hack-audit
- Summary & verification notes: https://hamiltoneyeinc.github.io/posts/kernel-hack-audit-20261216/

Feedback on additional linter rules (e.g., coercion checks or Mathlib-level CI hooks to reject custom `axiom` declarations and truncated `Nat.div` literals in benchmarks) is very welcome!
