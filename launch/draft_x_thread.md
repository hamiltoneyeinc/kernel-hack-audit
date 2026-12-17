# KernelHackAudit — X Visual Thread Draft (Staged Only, Never Auto-Posted)
# Target launch window: Tuesday–Thursday, 9:00–11:00 AM ET
# Attachment for Root Post: launch/proof_card_kernel_hack_audit.png

Lean 4's kernel accepted `(10 : Nat) / 100 = 1 / 3` by `norm_num` and accepted `use 0; simp` on competition problems whose formalizations dropped a positivity guard.

We audited 70,267 formal declarations across 7 Lean 4 corpora and proved 47 standalone theorems under standard axioms only:

- 792 distinct credited AI proofs flagged (842 rule instances) across Goedel-LM (307) and DeepSeek-Prover-V1 (485)
- 91.5% unweighted / 96.0% stratum-weighted static flag precision (97/106 sampled, 95% sample CI 84.49%–96.04%)
- 8 inconsistent DeepSeek-ProverBench headers (7 unchanged, 1 Mathlib API rename) compile `theorem header_inconsistent : False` directly inside their own custom axioms (20/325 benchmark problems verified defective)
- 18/18 curated credited proofs survive an unused no-op hypothesis (testing only invariance to adding an unused hypothesis) and fail when repaired (15/18 identical proof body, incl. 2 vacuous repairs with false conclusions; 3/18 adapted to Q, with ds_v1_thm_304 hitting default maxRecDepth); 4/4 positive controls compile (3 general theorems incl. corrected x = 30 duck goal, 1 instance)
- 20/20 blind cross-family adjudication (100% recall, 100% specificity on random PutnamBench clean controls)

The Lean kernel is sound. Silent statement defects let RL training rollouts earn credit on degenerate proofs and expose benchmarks to unsound header axioms (soundness exposure, not observed prover exploitation of those headers).

[ATTACH IMAGE: proof_card_kernel_hack_audit.png]

#Lean4 #FormalVerification

---

Reply 1 (Links + Reproducible Artifacts):

Full preprint PDF (v1.1.0), 47 Lean 4.33.1 witness theorems (`leanchecker` exit 0), static + counterfactual linter, and bundled local Lean/receipt replay (`src/verify_local_replay.py` + `results/local_lean_and_receipt_audit.json`, 0 discrepancies):

- Preprint DOI (v1.1.0): https://doi.org/10.5281/zenodo.25327826 (Concept DOI: https://doi.org/10.5281/zenodo.25271842)
- Code & Lean proofs (MIT): https://github.com/hamiltoneyeinc/kernel-hack-audit
- Release summary: https://hamiltoneyeinc.github.io/posts/kernel-hack-audit-20261216/

---

Reply 2 (Methodological Notes & Upstream Credit):

Three important clarifications:
1. This is a preprint (not yet peer reviewed).
2. We explicitly credit prior upstream benchmark curation in ProofNet-lean4 (Issue #11) and PutnamBench (Issue #378), and use PutnamBench clean problems as blind negative controls.
3. `python3 src/verify_local_replay.py` replays the bundled 47-theorem Lean 4.33.1 suite (`lake build`, `leanchecker`, `#print axioms`) and cross-checks all bundled JSON receipts locally with zero GPU; full 7-corpus screening replays offline once the 5 SHA-256-pinned Hugging Face parquets and 3 public Git benchmarks are downloaded, and the external blind adjudication log is archived in `results/balanced_adjudication_scored.json`.
