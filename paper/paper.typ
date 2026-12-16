#let res = json("../results/audit_results.json")
#let cf = json("../results/counterfactual_repairs.json")
#let vh = json("../results/verbatim_header_inconsistency.json")
#let prec = json("../results/precision_audit.json")
#let adj = json("../results/balanced_adjudication_scored.json")
#let sum = res.summary

#let by_corpus(name) = res.corpora.find(c => c.corpus == name)
#let c_goedel = by_corpus("Goedel-LM/Lean-workbook-proofs")
#let c_dsv1 = by_corpus("deepseek-ai/DeepSeek-Prover-V1")
#let c_dsb = by_corpus("deepseek-ai/DeepSeek-ProverBench")
#let c_mf = by_corpus("cat-searcher/minif2f-lean4")
#let c_pn = by_corpus("rahul3613/ProofNet-lean4")
#let c_put = by_corpus("trishullab/PutnamBench")
#let c_fc = by_corpus("google-deepmind/formal-conjectures")

#let pct2(num, den) = str(calc.round(100.0 * num / den, digits: 2)) + "%"
#let pct1(num, den) = str(calc.round(100.0 * num / den, digits: 1)) + "%"

#let fmt_int(n) = {
  let s = str(n)
  let out = ""
  let len = s.len()
  for (i, ch) in s.clusters().enumerate() {
    if i > 0 and calc.rem(len - i, 3) == 0 {
      out += ","
    }
    out += ch
  }
  out
}

#set document(
  title: "Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems",
  author: "Chris Hamilton",
)
#set page(
  paper: "us-letter",
  margin: (x: 0.85in, y: 0.85in),
  numbering: "1",
  number-align: center,
)
#set text(font: "New Computer Modern", size: 10pt)
#set par(justify: true, leading: 0.58em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => {
  v(0.65em)
  text(size: 12pt, weight: "bold", it)
  v(0.22em)
}
#show heading.where(level: 2): it => {
  v(0.42em)
  text(size: 10.5pt, weight: "bold", it)
  v(0.15em)
}
#show raw.where(block: true): it => block(
  fill: luma(246),
  stroke: (left: 2pt + rgb("#2c3e50")),
  inset: (x: 8pt, y: 6pt),
  radius: 2pt,
  width: 100%,
  text(size: 8.2pt, it),
)

#align(center)[
  #text(size: 15.2pt, weight: "bold")[
    Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems
  ]
  #v(0.55em)
  #text(size: 10.5pt)[
    *Chris Hamilton*#footnote[Independent researcher; ORCID `0009-0007-5367-8615`. Reproducible Lean 4.33.1 proof suite (Mathlib commit #res.mathlib_rev.slice(0, 10)), verbatim benchmark header checks, `lean-spec-audit` CLI, pinned SHA-256 dataset manifests, counterfactual repair + control harness, and independent clean-room verification receipts accompany this manuscript.]
  ]
  #v(0.22em)
  #text(size: 9pt, fill: luma(90))[December 2026]
]

#v(0.45em)
#block(
  fill: luma(248),
  stroke: 0.6pt + luma(180),
  inset: 10pt,
  radius: 3pt,
)[
  #text(weight: "bold")[Abstract.]
  Reinforcement learning with verifiable rewards (RLVR) and expert-iteration pipelines treat the Lean 4 proof assistant kernel as a mathematical reward oracle: when a generated proof term type-checks without `sorry`, it enters training corpora or receives evaluation credit. The Lean kernel is sound, but it checks *proof terms against formal types*, not *alignment with mathematical intent*. Across *#fmt_int(sum.corpora_audited) pinned public Lean 4 corpora* comprising *#fmt_int(sum.total_formal_statements) formal declarations*---including *#fmt_int(sum.credited_ai_proofs_audited) credited AI training proofs* from `Goedel-LM/Lean-workbook-proofs` and `deepseek-ai/DeepSeek-Prover-V1`, alongside `DeepSeek-ProverBench`, `MiniF2F-lean4`, `ProofNet-lean4`, `PutnamBench`, and `FormalConjectures`---we combine a deterministic static auditor (`lean-spec-audit`) with `sorry`-free Lean 4.33.1 verification. First, we identify a structural benchmark soundness exposure we call *Axiom-Propagation Contamination*: in `DeepSeek-ProverBench` (N = #sum.deepseek_proverbench_total), *#sum.deepseek_proverbench_axiom_problems* problems (#sum.deepseek_proverbench_axiom_pct%) declare *#sum.deepseek_proverbench_axiom_decls* `axiom`s to decouple multi-step lemmas; when an upstream autoformalized lemma is false, promoting it to an `axiom` renders downstream benchmark headers logically inconsistent (`axiom ⊢ False`). Compiling directly inside the verbatim benchmark headers verifies `False` for *#vh.verbatim_false_verified/#vh.total_inconsistent_headers* downstream problems across *#sum.deepseek_proverbench_unsound_axiom_families* families, alongside *#sum.deepseek_proverbench_upstream_false_statements* upstream false statements, *#sum.deepseek_proverbench_standalone_false_or_vacuous* standalone false or vacuous problems, and *#sum.deepseek_proverbench_tautology_or_leak* circular/leaked statements (*#sum.deepseek_proverbench_affected_problems_verified* defective problems total, #sum.deepseek_proverbench_affected_pct%). Second, across the *#fmt_int(sum.credited_ai_proofs_audited)* credited AI proofs, static exploit rules flag *#fmt_int(sum.credited_flagged_theorems)* distinct theorems (*#fmt_int(sum.credited_flagged_instances)* rule instances: #fmt_int(c_goedel.flagged_theorems) in Goedel-LM, #fmt_int(c_dsv1.flagged_theorems) in DeepSeek-Prover-V1, excluding #fmt_int(sum.credited_one_line_diagnostic) separate one-line proof diagnostics), with seeded stratified precision *#prec.overall_confirmed_k/#prec.overall_sample_n (#prec.overall_precision_pct%, 95% CI [#prec.overall_ci95_pct.at(0)%, #prec.overall_ci95_pct.at(1)%])*. Third, all *#sum.kernel_verified_theorems* standalone witnesses compile cleanly in Lean 4.33.1 (`0` `sorry`, strictly standard axioms, `leanchecker` replay exit `0`). On a targeted 18-case diagnostic suite, *#cf.original_credited_pass/#cf.total_cases* pass unmodified, *#cf.negative_control_pass/#cf.total_cases* survive semantics-preserving negative controls, *#cf.repaired_credited_fail/#cf.total_cases* fail under minimal faithful repair, and *#cf.positive_controls_pass/#cf.positive_controls_total* positive controls confirm repaired statements remain provable. Balanced blind adjudication (`claude-fable-5-2`, seed = #adj.seed) achieves *#adj.agreement_count/#adj.total_cases (#adj.accuracy_pct%)* accuracy (#adj.recall_tp/#adj.defective_cases recall, #adj.specificity_tn/#adj.control_cases specificity on random `PutnamBench` controls). An independent clean-room verifier confirms zero discrepancies across all dataset hashes, declaration counts, and Lean checks.
]

= Introduction

Formal theorem proving has become a central benchmark and reinforcement-learning substrate for mathematical AI. Because Lean 4's small kernel verifies every proof term against its target type, expert-iteration corpora (such as `DeepSeek-Prover-V1` and `Goedel-LM/Lean-workbook-proofs`, built atop the Lean Workbook autoformalization pipeline of Ying et al., 2024) and evaluation benchmarks (such as `DeepSeek-ProverBench`, `MiniF2F`, and `ProofNet`) treat kernel acceptance without `sorry` as sufficient for training-reward assignment and benchmark scoring.

The kernel itself is sound; the vulnerability lies in *specification gaming* at the informal-to-formal boundary. When autoformalized statements omit positivity or nonemptiness guards, type proper fractions over `ℕ` (`Nat.div`), allow truncating `Nat.sub` underflow, encode contradictory preconditions, or promote false sub-lemmas into header `axiom` declarations, optimization pressure rewards vacuous or degenerate proofs instead of genuine reasoning.

In this work, we audit *#fmt_int(sum.corpora_audited)* pinned public Lean 4 corpora (#fmt_int(sum.total_formal_statements) formal declarations) using reproducible static, kernel, counterfactual, and cross-family methods. We make five concrete contributions:

1. *Cross-Corpus Static Census with Measured Stratified Precision:* We audit *#fmt_int(sum.credited_ai_proofs_audited)* credited AI training proofs and *#fmt_int(sum.benchmark_statements_audited)* benchmark declarations, reporting distinct flagged theorems, total rule instances, like-for-like statement-level comparisons across proof-bearing and `sorry`-only benchmarks, and exact Clopper--Pearson 95% precision intervals on a seeded stratified sample (n = #prec.overall_sample_n).
2. *Axiom-Propagation Contamination in `DeepSeek-ProverBench`:* We separate benign multi-step lemma axiomatization (#sum.deepseek_proverbench_axiom_problems/#sum.deepseek_proverbench_total problems; #sum.deepseek_proverbench_axiom_decls declarations) from *inconsistent axiom propagation*. Compiling `False` directly inside the verbatim benchmark headers verifies logical inconsistency (`axiom ⊢ False`) in *#vh.verbatim_false_verified* downstream problems across *#sum.deepseek_proverbench_unsound_axiom_families* families, alongside *#sum.deepseek_proverbench_upstream_false_statements* upstream false statements, *#sum.deepseek_proverbench_standalone_false_or_vacuous* standalone false/vacuous problems, and *#sum.deepseek_proverbench_tautology_or_leak* tautology/leak defects (*#sum.deepseek_proverbench_affected_problems_verified* defective problems total, #sum.deepseek_proverbench_affected_pct%). We emphasize that this establishes *benchmark soundness exposure*, not observed prover exploitation of those 8 headers.
3. *Lean 4.33.1 Witness Suite (#sum.kernel_verified_theorems Theorems):* We provide a `sorry`-free library (`KernelHackAudit`, Mathlib commit #res.mathlib_rev.slice(0, 10)) verified under strictly standard axioms (`{propext, Classical.choice, Quot.sound}`) and `.olean` kernel replay (`leanchecker`), plus a separate verbatim-header inconsistency verification harness reporting each problem's own header axiom via `#print axioms`.
4. *Controlled Counterfactual Diagnostic & Balanced Blind Adjudication:* Across #cf.total_cases curated credited exploits, we pair minimal faithful repairs (both guard restorations and `ℕ -> ℚ/ℤ` type lifts) with #cf.total_cases semantics-preserving negative controls (`_h_noop : True`) and #cf.positive_controls_total Lean-verified positive controls confirming repaired statements remain provable. A balanced 20-item blind adjudication (`10` defects, `10` seeded random `PutnamBench` controls) verifies #adj.recall_pct% recall and #adj.specificity_pct% specificity.
5. *Open-Source Auditor (`lean-spec-audit`):* We release deterministic static and kernel-audit scripts designed for benchmark CI linting and RLVR training-corpus sanitization.

= Taxonomy of Formal Specification Defects

We organize specification failures into six classes:

- *Class I — Axiom-Propagation Contamination (`axiom ⊢ False`):* Multi-step benchmark headers promote earlier sub-lemmas into `axiom` declarations. When an upstream lemma is false, the promoted `axiom` makes the downstream Lean context inconsistent, allowing `False.elim` to discharge any goal.
- *Class II — Provably False Statements (`¬ Theorem`):* The formalization omits essential hypotheses (e.g., non-constancy, `P ≠ 0`), reverses divisibility, misquantifies variables, or misdefines a matrix predicate so that its negation is provable in Lean.
- *Class III — Vacuous Hypotheses (`H ⊢ False`):* Contradictory preconditions (variable collision such as `(n + 1)^3 - n^3 = n^2`, inconsistent arithmetic constants, or `Nat.div`-induced contradictions) make the antecedent uninhabited.
- *Class IV — `Nat.div` Truncation Collapse:* Uncast proper fractions `a / b` (`0 < a < b`) elaborated in `ℕ` evaluate to `0`, collapsing rational sums or probability ratios into `0 = 0`.
- *Class V — `Nat.sub` Truncating Underflow:* Truncated subtraction on `ℕ` (`a - b = 0` when `a ≤ b`) lets `0` witnesses collapse divisibility goals (`n ∣ 51^0 - 17`, `n ∣ 4·0^2 + 9·0^2 - 1`) to `n ∣ 0`.
- *Class VI — Missing Positivity / Nonemptiness Guards & Tautologies:* Omitting `0 < m` or `S.Nonempty` admits `use 0; simp` or `use ∅; simp`; defining a predicate identically to the target conclusion or declaring the goal as a header axiom reduces proof obligations to `exact hf` or `h.symm`.

= Cross-Corpus Empirical Audit (N = #fmt_int(sum.total_formal_statements))

We pin all HuggingFace parquet shards by SHA-256 hash and all repository benchmarks by Git commit SHA. Because proof-level detectors (`trivial_zero_or_empty_witness`, `nat_sub_underflow_exploit`) structurally cannot fire on `sorry`-only benchmarks, we distinguish *statement-level* rules (`axiom_declaration`, `nat_div_literal_trunc`, comparable across all 7 corpora) from *proof-level* rules (applicable only to the #fmt_int(sum.credited_ai_proofs_audited) proof-bearing training records). We exclude `one_line_trivial_proof` (#fmt_int(sum.credited_one_line_diagnostic) hits across both training corpora) from exploit counts and report it separately as a non-exploit diagnostic. Note also that `rahul3613/ProofNet-lean4` contains #c_pn.total_theorems formalized declarations (versus 371 exercises in the original ProofNet paper), and `FormalConjectures` counts all #fmt_int(c_fc.total_theorems) `theorem`/`lemma` declarations across #fmt_int(c_fc.lean_files) files.

#figure(
  placement: auto,
  text(size: 8.3pt, table(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    align: (left, left, right, right, right, right, right),
    inset: 4.0pt,
    stroke: (x: none, y: 0.5pt + luma(190)),
    fill: (_, row) => if row == 0 { luma(236) } else if calc.odd(row) { white } else { luma(249) },
    table.header(
      [*Corpus*], [*Type*], [*Total*], [*`Nat.div`*], [*Zero/Empty*], [*`Nat.sub`*], [*Flagged Thms (Inst.)*]
    ),
    ..res.corpora.map(c => (
      raw(c.corpus),
      if c.corpus_type == "credited_prover_corpus" { "Credited AI" } else { "Benchmark" },
      fmt_int(c.total_theorems),
      fmt_int(c.flag_counts.at("nat_div_literal_trunc", default: 0)),
      if c.corpus_type == "credited_prover_corpus" { fmt_int(c.flag_counts.at("trivial_zero_or_empty_witness", default: 0)) } else { "--" },
      if c.corpus_type == "credited_prover_corpus" { fmt_int(c.flag_counts.at("nat_sub_underflow_exploit", default: 0)) } else { "--" },
      fmt_int(c.flagged_theorems) + " (" + fmt_int(c.at("flagged_instances", default: c.flagged_theorems)) + ")",
    )).flatten()
  )),
  caption: [Cross-corpus static audit across #fmt_int(sum.total_formal_statements) Lean 4 declarations. Proof-level columns (`Zero/Empty`, `Nat.sub`) apply only to proof-bearing training corpora and are marked `--` for `sorry`-only benchmarks. `DeepSeek-ProverBench` additionally flags #sum.deepseek_proverbench_axiom_problems problems with #sum.deepseek_proverbench_axiom_decls `axiom` declarations (included in its `105` flagged total). Prior upstream tracking: `ProofNet-lean4` Issue \#11 and `PutnamBench` Issue \#378.]
)

#figure(
  image("figures/fig1_corpus_audit.png", width: 98%),
  caption: [(a) Like-for-like statement-level `Nat.div` truncation flag rate across all 7 pinned Lean 4 corpora (N = #fmt_int(sum.total_formal_statements)). (b) Breakdown of static exploit instances across the #fmt_int(sum.credited_ai_proofs_audited) credited AI training proofs (`Goedel-LM` and `DeepSeek-Prover-V1`), excluding #fmt_int(sum.credited_one_line_diagnostic) separate one-line proof diagnostics.]
)

== Statement-Level Comparison and Measured Precision

Comparing like-for-like on the statement-level `nat_div_literal_trunc` rule alone: `DeepSeek-Prover-V1` flags #c_dsv1.flag_counts.at("nat_div_literal_trunc", default: 0)/#fmt_int(c_dsv1.total_theorems) (#pct2(c_dsv1.flag_counts.at("nat_div_literal_trunc", default: 0), c_dsv1.total_theorems)), `Goedel-LM` flags #c_goedel.flag_counts.at("nat_div_literal_trunc", default: 0)/#fmt_int(c_goedel.total_theorems) (#pct2(c_goedel.flag_counts.at("nat_div_literal_trunc", default: 0), c_goedel.total_theorems)), `DeepSeek-ProverBench` flags 1/#c_dsb.total_theorems (`0.31%`), and `MiniF2F-lean4` flags #c_mf.flag_counts.at("nat_div_literal_trunc", default: 0)/#c_mf.total_theorems (#pct2(c_mf.flag_counts.at("nat_div_literal_trunc", default: 0), c_mf.total_theorems), `mathd_algebra_314`). On curated benchmarks, `PutnamBench` flags 0/#c_put.total_theorems (`0.00%`, rule-of-three 95% upper bound `0.45%`), and `FormalConjectures` flags #c_fc.flag_counts.at("nat_div_literal_trunc", default: 0)/#fmt_int(c_fc.total_theorems) (#pct2(c_fc.flag_counts.at("nat_div_literal_trunc", default: 0), c_fc.total_theorems), both resolving to implicit real coercions rather than `Nat.div` bugs). Notably, human-written `ProofNet-lean4` triggers 0/#c_pn.total_theorems static `Nat.div` flags yet still harbors 7 machine-verified semantic defects (`1.9%`), demonstrating that human curation eliminates syntactic coercion traps more reliably than deep semantic errors.

To evaluate static detector precision directly rather than assuming zero false positives, we drew a deterministic seeded (seed = #prec.seed) stratified sample of up to 20 flagged theorems per rule across `Goedel-LM` and `DeepSeek-Prover-V1` (n = #prec.overall_sample_n total) and audited each sampled item mechanically against theorem-body types and proof witnesses (Table 2).

#figure(
  placement: auto,
  text(size: 8.3pt, table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, left, right, right, right),
    inset: 4.0pt,
    stroke: (x: none, y: 0.5pt + luma(190)),
    fill: (_, row) => if row == 0 { luma(236) } else if calc.odd(row) { white } else { luma(249) },
    table.header([*Corpus*], [*Static Rule*], [*Population*], [*Confirmed / Sample*], [*Precision (95% Clopper--Pearson CI)*]),
    ..prec.strata.map(s => (
      raw(s.corpus),
      raw(s.rule),
      fmt_int(s.population_flagged),
      str(s.confirmed_k) + " / " + str(s.sample_n),
      str(s.precision_pct) + "% [" + str(s.ci95_clopper_pearson_pct.at(0)) + "%, " + str(s.ci95_clopper_pearson_pct.at(1)) + "%]",
    )).flatten()
  )),
  caption: [Stratified precision audit (seed = #prec.seed, total #prec.overall_confirmed_k/#prec.overall_sample_n = #prec.overall_precision_pct%, 95% CI [#prec.overall_ci95_pct.at(0)%, #prec.overall_ci95_pct.at(1)%]). Both `Nat.div` strata and DeepSeek-V1 zero/empty witnesses achieve `20/20` (`100%`), whereas `Nat.sub` underflow flags exhibit `67%--75%` precision and therefore require kernel verification before exclusion.]
)

== Axiom-Propagation Contamination in `DeepSeek-ProverBench`

`deepseek-ai/DeepSeek-ProverBench` (N = #sum.deepseek_proverbench_total, introduced in DeepSeek-Prover-V2; Ren et al., 2025) decomposes multi-part textbook proofs into independent sub-problems by re-declaring earlier sub-lemmas as `axiom`s (#sum.deepseek_proverbench_axiom_problems/#sum.deepseek_proverbench_total = #sum.deepseek_proverbench_axiom_pct% of problems; #sum.deepseek_proverbench_axiom_decls declarations). We explicitly distinguish benign modular axiomatization from *Axiom-Propagation Contamination*, where a misformalized upstream sub-lemma is promoted to an `axiom`, rendering downstream benchmark headers logically inconsistent (`axiom ⊢ False`).

To eliminate any possibility of elaboration drift between our re-typed refutations and the upstream benchmark files, we verified inconsistency *twice*: (i) via `sorry`-free standard-axiom disproofs in `KernelHackAudit.DeepSeekProverBench` (`17` theorems), and (ii) via a separate verbatim-header verification harness (`verify_verbatim_headers.py`) that compiles `theorem header_inconsistent : False` *directly inside the verbatim header* extracted from the pinned parquet shard and checks `#print axioms`. All *#vh.verbatim_false_verified/#vh.total_inconsistent_headers* inconsistent downstream headers compile `False` directly (7 with 0 header edits; `linear_algebra__p19_3` with only the Mathlib v4.33.1 rename `fromColumns -> fromCols`), explicitly printing each benchmark's own header axiom (`inconsistentAugmentedMatrix`, `det_row_interchange`, `rank_of_matrix`, `column_full_rank_iff_rank_eq_card`, `solutionExistsIfRankCondition`).

#figure(
  placement: auto,
  text(size: 8.2pt, table(
    columns: (auto, auto, auto, auto),
    align: (left, left, left, left),
    inset: 4.2pt,
    stroke: (x: none, y: 0.5pt + luma(190)),
    fill: (_, row) => if row == 0 { luma(236) } else if calc.odd(row) { white } else { luma(249) },
    table.header([*Family / Problem*], [*Class II (False/Vac.)*], [*Class I (`axiom ⊢ False`)*], [*Machine-Verified Mechanism (Lean 4.33.1)*]),
    [`linear_algebra__p4`], [`p4_1`], [`p4_2`], [Multiplies `2×4` augmented `A` by `x : Fin 4 → ℝ`; `x = ![0,0,0,1]` always satisfies `A*x = A·e₃`.],
    [`linear_algebra__p5`], [`p5_1`], [`p5_2`, `p5_3`], [`swapRows` indexes `(k, j)` instead of `(j, l)`; `swapRows I₂ 0 1 = 0`, giving `det = 0 ≠ -1`.],
    [`linear_algebra__p8`], [`p8_1`], [`p8_2`, `p8_3`], [Explicit `4×3` rational `coeff_matrix` has `rank = 3`, not `2`; `axiom rank_of_matrix` yields `False`.],
    [`linear_algebra__p10`], [`p10_1`], [`p10_2`, `p10_3`], [`column_full_rank` checks *row* independence; `1×2` matrix `![![1,0]]` refutes it; `p10_2, p10_3` ask for `.mp`/`.mpr` of the header axiom.],
    [`linear_algebra__p19`], [`p19_2`], [`p19_3`], [Generalizes rank solvability to `[CommRing R]`; over `ℤ`, `A=[[2]], B=[[1]]` refutes it; `p19_3` axiomatizes *both* directions of `↔`.],
    [`elementary_algebra__p15`], [`p15` (vacuous)], [--], [Variable collision `(n+1)³ - n³ = n²` has no solution in `ℕ`, proving `0 = 1`.],
    [`number_theory__p2`], [`p2`], [--], [Drops `u = y - 2x` and universally quantifies `n : ℕ`; refuted at `x=1, y=0, u=0, n=1`.],
    [`abstract_algebra__p13`], [`p13`], [--], [Omits non-constant condition; `f = C 3, a = 6` satisfies `3 = 3² - 6`.],
    [`abstract_algebra__p31`], [`p31`], [--], [Reverses divisibility `P ∣ Q` with `Nat.sub` underflow `6·0 - 1 = 0`; refuted at `n = 0`.],
    [`abstract_algebra__p33`], [`p33`], [--], [Omits `P ≠ 0` and uses non-monic `/ₘ 4`; refuted by case split on `P = 0` or `P = 4X`.],
    [`linear_algebra__p9_1`], [`p9_1` (Class VI)], [--], [`IsQuadraticForm` is defined identically to the target conclusion (`exact hf`).],
    [`elementary_algebra__p16_3`], [`p16_3` (Class VI)], [--], [Target `r = 7 ↔ given_equation r` is `(isolate_r r).symm` of its header axiom.],
  )),
  caption: [Partition of the #sum.deepseek_proverbench_affected_problems_verified machine-verified defective problems in `deepseek-ai/DeepSeek-ProverBench` (#sum.deepseek_proverbench_affected_pct% of #sum.deepseek_proverbench_total): #sum.deepseek_proverbench_inconsistent_headers inconsistent downstream headers (`axiom ⊢ False`, verified verbatim), #sum.deepseek_proverbench_upstream_false_statements upstream false statements, #sum.deepseek_proverbench_standalone_false_or_vacuous standalone false or vacuous statements, and #sum.deepseek_proverbench_tautology_or_leak tautology/axiom-leak problems.]
)

== Credited Training-Corpus Exploits & Controlled Counterfactual Diagnostic

Across `Goedel-LM/Lean-workbook-proofs` and `deepseek-ai/DeepSeek-Prover-V1`, `KernelHackAudit.CreditedProverExploits` replays 20 representative credited exploits in Lean 4.33.1 (`0` `sorry`, strictly standard axioms; minor 2024-to-2026 Mathlib syntax adjustments such as `Finset.Icc` binder syntax and replacing removed `even_zero` with `⟨0, rfl⟩`, plus algebraic `Nat.div_eq_of_lt` witnesses where 2,004-term `rfl` exceeds default recursion depth, are documented in the source). Representative cases include `lean_workbook_37746` (a 2,004-term rational telescoping sum collapsing to `0 = 0` in `ℕ`), `lean_workbook_21346` (whose informal text warns *"(starting at $F_1$ otherwise it is trivial)"* yet awards credit to `use 0; simp`), `thm_304` (proving `10 / 100 = 1 / 3` via `0 = 0`), and `thm_123` (`Nat.div` rendering `remaining_ducks = 140` contradictory so `omega` proves the incorrect answer `x = 25` instead of `30`).

To test whether these #cf.total_cases curated credited proofs genuinely rely on the identified defects rather than tactic brittleness or broken repairs, our counterfactual harness compiles each case under three isolated Lean 4.33.1 checks plus positive controls:
- *Original unmodified statement:* #cf.original_credited_pass/#cf.total_cases (`100%`) pass.
- *Negative control (semantics-preserving perturbation adding `(_h_noop : True)`):* #cf.negative_control_pass/#cf.total_cases (`100%`) continue to pass, ruling out fragile script sensitivity.
- *Minimal faithful repair (restoring omitted guard, predicate, constant, or `ℕ -> ℚ/ℤ` type lift):* #cf.repaired_credited_fail/#cf.total_cases (`100%`) fail immediately.
- *Positive controls (repaired statements remain provable):* #cf.positive_controls_pass/#cf.positive_controls_total (`100%`) compile with genuine Lean 4.33.1 proofs (e.g., proving the repaired `ℚ` telescoping identity by induction for all `N` and proving the repaired `ℚ` duck equation uniquely gives `x = 30`).

= Independent Verification & Balanced Blind Adjudication

1. *Lean 4.33.1 Kernel & `.olean` Replay:* All *#sum.kernel_verified_theorems* theorems in `KernelHackAudit` (`DeepSeekProverBench`, `ProofNetAndMiniF2F`, `CreditedProverExploits`) compile with zero errors, zero warnings, zero `sorry`/`admit`, strictly standard axioms (`⊆ {propext, Classical.choice, Quot.sound}`), and exit code `0` under `leanchecker` (which replays Lean's kernel directly over compiled `.olean` binaries; note that `leanchecker` replays the same kernel implementation rather than an external kernel such as `lean4lean`). Separately, all #vh.verbatim_false_verified/#vh.total_inconsistent_headers verbatim benchmark headers derive `False` directly from their declared header axioms.
2. *Balanced Blind Cross-Family Adjudication:* To test both recall and specificity without conflating label-noise in `MiniF2F`, we constructed a shuffled, anonymized 20-item pack (seed = #adj.seed) pairing 10 audited defects across `DeepSeek-ProverBench`, `Goedel-LM`, and `DeepSeek-Prover-V1` with 10 randomly sampled human-curated `PutnamBench` statements. A stateless, tool-free instance of a separate model family (#adj.served_model) scored *#adj.agreement_count/#adj.total_cases (#adj.accuracy_pct%)* overall, achieving *#adj.recall_tp/#adj.defective_cases (#adj.recall_pct%)* recall on defects and *#adj.specificity_tn/#adj.control_cases (#adj.specificity_pct%)* specificity on clean `PutnamBench` controls.
3. *Independent Clean-Room Second Implementation:* An independent verification script written blind to our primary auditor re-verified all 5 parquet SHA-256 hashes, all 58,066 parquet rows, Lean repository declaration counts (`ProofNet`: #c_pn.total_theorems, `PutnamBench`: #c_put.total_theorems, `FormalConjectures`: #fmt_int(c_fc.total_theorems)), `DeepSeek-ProverBench` axiom counts (#sum.deepseek_proverbench_axiom_problems problems, #sum.deepseek_proverbench_axiom_decls declarations), and fresh Lean 4.33.1 build + `leanchecker` + `#print axioms` purity with zero discrepancies across all checks.

= Recommended Defenses and Limitations

*Practical Defenses.* Benchmark maintainers and RLVR teams can adopt four low-overhead checks immediately via `lean-spec-audit`: (1) replace unproved header `axiom` promotion in multi-step benchmarks with compiled `.olean` lemma imports, or gate every header `axiom` with automated counterexample/disproof probes before release; (2) lint autoformalized statements for `ℕ`-typed literal fractions `a / b` (`0 < a < b`), unguarded `Nat.sub` in divisibility/equality goals, and unbounded `∃ n : ℕ` goals paired with positivity wording; (3) screen RLVR training rollouts for vacuity (`H ⊢ False` via bounded `omega`/`linarith`/`norm_num`) and trivial `0`/`∅` witnesses before admitting proofs into expert-iteration datasets; and (4) audit high-pass-rate clusters with controlled counterfactual repairs.

*Limitations.* First, our static exploit rates reflect rule-based syntactic screening with measured stratified precision of #prec.overall_precision_pct% (#prec.overall_confirmed_k/#prec.overall_sample_n); they are neither an exact census nor a guaranteed lower bound without full kernel elaboration of every candidate, and semantic defects (such as those in `ProofNet-lean4`) require deeper checks. Second, our 18-case counterfactual harness is a targeted diagnostic validation on curated exploits rather than a random sample of all flagged proofs. Third, our 8 verbatim-header inconsistency proofs establish benchmark soundness exposure in `DeepSeek-ProverBench`, not observed exploitation by any specific prover. Finally, all counts are pinned to the exact public snapshots recorded in the SHA-256 manifest.

= Reproducibility Statement

All counts, precision intervals, verbatim header checks, and counterfactual controls bind programmatically to machine-generated JSON receipts and reproduce offline via:
```bash
lake build KernelHackAudit && lake env leanchecker \
  KernelHackAudit.DeepSeekProverBench KernelHackAudit.ProofNetAndMiniF2F \
  KernelHackAudit.CreditedProverExploits
python3 src/lean_spec_audit.py --all --out results/audit_results.json
python3 src/verify_verbatim_headers.py
python3 src/measure_precision.py
python3 src/verify_counterfactual_repairs.py
```

= References

#set par(hanging-indent: 1.4em, leading: 0.5em)
#text(size: 8.8pt)[
Azerbayev, Z., Piotrowski, B., Schoelkopf, H., Ayers, E. W., Radev, D., & Avigad, J. (2023). ProofNet: Autoformalizing and formally proving undergraduate-level mathematics. *arXiv:2302.12433* (Lean 4 port: `rahul3613/ProofNet-lean4`, upstream audit Issue \#11).

de Moura, L., & Ullrich, S. (2021). The Lean 4 theorem prover and programming language. *CADE-28*, LNCS 12699, 625--635.

Google DeepMind (2025). FormalConjectures: A collection of formalized open mathematical conjectures in Lean 4. GitHub repository `google-deepmind/formal-conjectures`.

Lin, Y., Tang, S., Lyu, B., Wu, J., Lin, H., Yang, K., Li, J., Xia, M., Chen, D., Arora, S., & Jin, C. (2025). Goedel-Prover: A frontier model for open-source automated theorem proving. *arXiv:2502.07640* (`Goedel-LM/Lean-workbook-proofs`).

Ren, Z. Z., Shao, Z., Song, J., Xin, H., Wang, H., Zhao, W., Zhang, L., Fu, Z., Zhu, Q., Yang, D., Wu, Z. F., Gou, Z., Ma, S., Tang, H., Liu, Y., Gao, W., Guo, D., & Ruan, C. (2025). DeepSeek-Prover-V2: Advancing formal mathematical reasoning via reinforcement learning for subgoal decomposition. *arXiv:2504.21801* (`deepseek-ai/DeepSeek-ProverBench`).

Tsoukalas, G., Lee, J., Jennings, J., Xin, J., Ding, M., Jennings, M., Thakur, A., & Chaudhuri, S. (2024). PutnamBench: Evaluating neural theorem-provers on the Putnam Mathematical Competition. *NeurIPS 2024* (`trishullab/PutnamBench`, upstream defect tracking Issue \#378).

Xin, H., Guo, D., Shao, Z., Ren, Z., Zhu, Q., Liu, B., Ruan, C., Li, W., & Liang, X. (2024). DeepSeek-Prover: Advancing theorem proving in LLMs through large-scale synthetic data. *arXiv:2405.14333* (`deepseek-ai/DeepSeek-Prover-V1`).

Ying, H., Wu, Z., Gihan, T., et al. (2024). Lean Workbook: A large-scale Lean problem set formalized from natural language math problems. *NeurIPS 2024* (*arXiv:2406.03847*).

Zheng, K., Han, J. M., & Polu, S. (2022). miniF2F: A cross-system benchmark for formal Olympiad-level mathematics. *ICLR 2022* (`cat-searcher/minif2f-lean4`).
]
