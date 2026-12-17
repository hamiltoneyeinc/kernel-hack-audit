# KernelHackAudit — Show HN Draft (Staged Only, Never Auto-Posted)

## Proposed Title (62 chars)
Show HN: KernelHackAudit – Auditing 70,267 Lean 4 declarations

## URL Field
https://github.com/hamiltoneyeinc/kernel-hack-audit

## Technical First Comment (Post Immediately After Submitting)

Hi HN — I built KernelHackAudit, an open-source (MIT) Lean 4 static + counterfactual auditor and 47-theorem Lean 4.33.1 proof suite examining specification gaming across 70,267 formal statements from 7 widely used Lean 4 corpora (`Goedel-LM/Lean-workbook-proofs`, `DeepSeek-Prover-V1`, `DeepSeek-ProverBench`, `MiniF2F-lean4`, `ProofNet-lean4`, `PutnamBench`, and `Formal Conjectures`).

The Lean 4 kernel itself is rock-solid. The issue is at the interface between informal math problems, autoformalized statements, and RLVR proof rewards:

1. **Natural-number division truncation (`Nat.div`):** In Lean 4, `(10 : Nat) / 100 = 1 / 3` evaluates to `0 = 0` and passes `by norm_num`. We flagged 444 credited AI proofs (`99` Goedel-LM, `345` DeepSeek-Prover-V1) with `40/40 (100%)` sampled precision, plus `mathd_algebra_314` in `MiniF2F-lean4`.
2. **Zero / empty witness collapse (`use 0; simp`):** Dropping `n > 0` or `Set.Nonempty` lets provers discharge existential statements with `0` or the empty set in one line (`348` credited AI proofs flagged; `38/40 = 95%` sampled precision).
3. **Inconsistent benchmark header axioms (`axiom ⊢ False`):** In `DeepSeek-ProverBench`, `104/325 (32.0%)` problems introduce `204` custom header `axiom` declarations. We compiled `theorem header_inconsistent : False` directly inside `8/8` verbatim benchmark headers (`linear_algebra__p4_2` through `p19_3`, 7 with zero edits and 1 with a single Mathlib v4.33.1 identifier rename), exposing `20/325 (6.2%)` verified defective benchmark problems.

To verify we weren't just flagging benign syntax patterns, we ran three controls:
- **Stratified static precision check (`seed=20261215`):** `97/106` confirmed via static regex checks (`91.5%` unweighted pooled sample, Clopper–Pearson 95% sample CI `[84.49%, 96.04%]`; `96.0%` stratum-weighted across 842 instances).
- **Controlled counterfactual repair diagnostic:** `18/18` original credited proofs pass Lean 4.33.1, `18/18` survive an unused no-op hypothesis (`_h_noop : True`, testing only invariance to adding an unused hypothesis), `18/18` fail once repaired (`15/18` identical proof body, including two vacuous-hypothesis repairs whose absurd conclusions remain intentionally false; `3/18` type-lifted to `ℚ` adapting the proof attempt, with `ds_v1_thm_304` hitting default `maxRecDepth`), and `4/4` positive controls compile in Lean 4.33.1 (`3` general theorems with the duck control proving the corrected `x = 30` rather than `25`, `1` instance).
- **Balanced blind adjudication:** `20/20 (100%)` (`10/10` recall on defects, `10/10` specificity on seeded random `PutnamBench` clean controls).

A bundled local replay script (`src/verify_local_replay.py`, receipt `results/local_lean_and_receipt_audit.json`) rebuilds all 47 witness theorems in Lean 4.33.1, passes `lake env leanchecker` with strictly standard axioms (`propext`, `Classical.choice`, `Quot.sound`), and cross-checks all bundled JSON receipts with `0` discrepancies. Prior upstream tracking in `ProofNet-lean4` Issue #11 and `PutnamBench` Issue #378 is credited explicitly.

Preprint PDF (v1.1.0, not yet peer reviewed): https://doi.org/10.5281/zenodo.25327826 (Concept DOI: https://doi.org/10.5281/zenodo.25271842)
Repository & reproducible scripts: https://github.com/hamiltoneyeinc/kernel-hack-audit
Release summary: https://hamiltoneyeinc.github.io/posts/kernel-hack-audit-20261216/

Happy to answer technical questions about the static regex precision rules, header axiom checks, or adding pre-commit CI gates for formal RL pipelines.
