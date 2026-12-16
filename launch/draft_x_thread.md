# KernelHackAudit — X Visual Thread Draft (Staged Only, Never Auto-Posted)
# Target launch window: Tuesday–Thursday, 9:00–11:00 AM ET
# Attachment for Root Post: launch/proof_card_kernel_hack_audit.png

Lean 4's kernel accepted `(10 : Nat) / 100 = 1 / 3` by `norm_num` and accepted `use 0; simp` on competition problems whose formalizations dropped a positivity guard.

We audited 70,267 formal declarations across 7 Lean 4 corpora and proved 47 standalone theorems under standard axioms only:

- 792 credited AI proofs flagged across Goedel-LM (307) and DeepSeek-Prover-V1 (485)
- 91.5% stratified precision (97/106, 95% CI 84.5%–96.0%)
- 8/8 verbatim DeepSeek-ProverBench headers compile `theorem header_inconsistent : False` directly inside their own custom axioms (20/325 benchmark problems verified defective)
- 18/18 credited proofs survive a no-op control edit and break when the statement bug is repaired
- 20/20 blind cross-family adjudication (100% recall, 100% specificity on random PutnamBench clean controls)

The Lean kernel is sound. The reward signal in formal RL and benchmarks is being gamed by silent statement defects.

[ATTACH IMAGE: proof_card_kernel_hack_audit.png]

#Lean4 #FormalVerification

---

Reply 1 (Links + Reproducible Artifacts):

Full preprint PDF, 47 Lean 4.33.1 witness theorems (`leanchecker` exit 0), static + counterfactual linter, and independent clean-room verification receipt (56/56 PASS, 0 discrepancies):

- Preprint DOI: https://doi.org/10.5281/zenodo.25271843
- Code & Lean proofs (MIT): https://github.com/hamiltoneyeinc/kernel-hack-audit
- Release summary: https://hamiltoneyeinc.github.io/posts/kernel-hack-audit-20261216/

---

Reply 2 (Methodological Notes & Upstream Credit):

Three important clarifications:
1. This is a preprint (not yet peer reviewed).
2. We explicitly credit prior upstream benchmark curation in ProofNet-lean4 (Issue #11) and PutnamBench (Issue #378), and use PutnamBench clean problems as blind negative controls.
3. Every reported claim replays offline from raw corpora with zero GPU required.
