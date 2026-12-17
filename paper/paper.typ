#let res = json("../results/audit_results.json")
#let cf = json("../results/counterfactual_repairs.json")
#let vh = json("../results/verbatim_header_inconsistency.json")
#let prec = json("../results/precision_audit.json")
#let adj = json("../results/balanced_adjudication_scored.json")
#let man = json("../results/corpus_manifest.json")
#let local_audit = json("../results/local_lean_and_receipt_audit.json")
#let tot = res.summary

#let by_corpus(name) = res.corpora.find(c => c.corpus == name)
#let c_goedel = by_corpus("Goedel-LM/Lean-workbook-proofs")
#let c_dsv1 = by_corpus("deepseek-ai/DeepSeek-Prover-V1")
#let c_dsb = by_corpus("deepseek-ai/DeepSeek-ProverBench")
#let c_mf = by_corpus("cat-searcher/minif2f-lean4")
#let c_pn = by_corpus("rahul3613/ProofNet-lean4")
#let c_put = by_corpus("trishullab/PutnamBench")
#let c_fc = by_corpus("google-deepmind/formal-conjectures")
#let short_name = (
  "Goedel-LM/Lean-workbook-proofs": "Goedel-LM",
  "deepseek-ai/DeepSeek-Prover-V1": "DeepSeek-Prover-V1",
)

// Number formatting: thousands separators and a fixed number of decimals.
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
#let fixed(x, digits) = {
  let parts = str(calc.round(float(x), digits: digits)).split(".")
  let frac = if parts.len() > 1 { parts.at(1) } else { "" }
  parts.at(0) + "." + frac + "0" * (digits - frac.len())
}
#let pct1(num, den) = fixed(100.0 * num / den, 1) + "%"
#let pct2(num, den) = fixed(100.0 * num / den, 2) + "%"
#let interval(pair) = "[" + fixed(pair.at(0), 2) + "%, " + fixed(pair.at(1), 2) + "%]"

// Values derived from the receipts.
#let rule_div = "nat_div_literal_trunc"
#let rule_zero = "trivial_zero_or_empty_witness"
#let rule_sub = "nat_sub_underflow_exploit"
#let hits(c, rule) = c.flag_counts.at(rule, default: 0)
#let div_count(c) = fmt_int(hits(c, rule_div)) + "/" + fmt_int(c.total_theorems)
#let div_rate(c) = pct2(hits(c, rule_div), c.total_theorems)
#let instances(c) = c.at("flagged_instances", default: c.flagged_theorems)
#let stratum(c, rule) = prec.strata.find(s => s.corpus == c.corpus and s.rule == rule)
#let sub_precision = prec.strata.filter(s => s.rule == rule_sub).map(s => s.precision_pct).sorted()
#let pop_flagged_total = prec.strata.map(s => s.population_flagged).sum()
#let pop_weighted_prec = 100.0 * prec.strata.map(s => s.population_flagged * s.confirmed_k / s.sample_n).sum() / pop_flagged_total
#let suite(name) = res.lean_witness_suite.find(m => m.module == "KernelHackAudit." + name)
#let proofnet_defects = suite("ProofNetAndMiniF2F").theorems.filter(t => t.starts-with("proofnet_")).len()
#let shards = man.values().flatten()
#let header_axioms = vh.cases.map(c => c.expected_header_axiom).dedup()
#let unedited_headers = vh.cases.filter(c => c.header_edit.contains("0 edits"))
#let renamed_headers = vh.cases.filter(c => not c.header_edit.contains("0 edits"))
#let general_controls = cf.positive_controls.filter(c => c.id.ends-with("_repaired_true"))
#let instance_controls = cf.positive_controls.filter(c => c.id.ends-with("_repaired_instance"))
#let mathlib = res.mathlib_rev.slice(0, 10)

#let dsb_total = tot.deepseek_proverbench_total
#let dsb_axiom_problems = tot.deepseek_proverbench_axiom_problems
#let dsb_axiom_decls = tot.deepseek_proverbench_axiom_decls
#let dsb_families = tot.deepseek_proverbench_unsound_axiom_families
#let dsb_headers = tot.deepseek_proverbench_inconsistent_headers
#let dsb_upstream = tot.deepseek_proverbench_upstream_false_statements
#let dsb_standalone = tot.deepseek_proverbench_standalone_false_or_vacuous
#let dsb_tautology = tot.deepseek_proverbench_tautology_or_leak
#let dsb_defects = tot.deepseek_proverbench_affected_problems_verified
#let dsb_axiom_pct = fixed(tot.deepseek_proverbench_axiom_pct, 1) + "%"
#let dsb_defect_pct = fixed(tot.deepseek_proverbench_affected_pct, 1) + "%"

// Author-year citations link to the labeled reference entries.
#let ct(key, body) = link(label(key), body)
#let entry(key, body) = [#par(hanging-indent: 1.4em, body)#label(key)]

#set document(
  title: "Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems",
  author: "Chris Hamilton",
)
#set page(
  paper: "us-letter",
  margin: (x: 0.85in, y: 0.78in),
  numbering: "1",
  number-align: center,
)
#set text(font: "New Computer Modern", size: 10pt)
#set par(justify: true, leading: 0.54em, spacing: 0.84em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): set text(size: 11.8pt)
#show heading.where(level: 1): set block(above: 1.2em, below: 0.55em)
#show heading.where(level: 2): set text(size: 10.4pt)
#show heading.where(level: 2): set block(above: 1.0em, below: 0.5em)
#show link: set text(fill: rgb("#0071BC"))
#show ref: set text(fill: rgb("#0071BC"))
#show raw.where(block: true): it => block(
  fill: luma(246),
  stroke: (left: 2pt + rgb("#0071BC")),
  inset: (x: 8pt, y: 6pt),
  width: 100%,
  text(size: 8.2pt, it),
)

// Exhibits: small captions below, horizontal rules only.
#set figure(gap: 0.6em)
#show figure.caption: it => block(width: 100%, {
  set align(left)
  set text(size: 8.6pt)
  set par(justify: false, leading: 0.5em)
  it
})
#set table(
  stroke: none,
  inset: (x: 4pt, y: 3.4pt),
  fill: (_, row) => if row > 0 and calc.even(row) { luma(246) } else { none },
)
#show table: set text(size: 8.4pt)
#show table: set par(justify: false, leading: 0.5em)

#align(center)[
  #set par(justify: false)
  #text(size: 15.2pt, weight: "bold")[
    Specification Gaming in Formal Theorem Proving: Automated Lean 4 Auditing Exposes Training-Reward Exploits, Inconsistent Benchmark Axioms, and Provably False Theorems
  ]
  #v(0.55em)
  #text(size: 10.5pt)[
    *Chris Hamilton*#footnote[Independent researcher; ORCID `0009-0007-5367-8615`. This manuscript is accompanied by a reproducible Lean 4.33.1 proof suite (Mathlib commit #raw(mathlib)), verbatim benchmark header checks, the deterministic open-source `lean-spec-audit` command-line tool, pinned SHA-256 dataset manifests, a counterfactual repair and control harness, and a bundled local Lean 4.33.1 and receipt consistency audit.]
  ]
  #v(0.22em)
  #text(size: 9pt)[December 2026]
]

#v(0.5em)
#align(center, text(size: 10.5pt, weight: "bold")[Abstract])
#pad(x: 0.25in)[
  Reinforcement learning with verifiable rewards (RLVR) treats the Lean 4 kernel as a reward oracle: a proof that type-checks without `sorry` earns training or evaluation credit. The kernel is sound, but it checks a proof against a formal statement, not the statement against its mathematical intent. We audit #fmt_int(tot.total_formal_statements) formal declarations in #tot.corpora_audited public corpora and report two findings. First, DeepSeek-ProverBench promotes earlier lemmas to header axioms, and some of these lemmas are false. We derive `False` directly from the headers of #vh.verbatim_false_verified problems, #unedited_headers.len() of them unedited and #renamed_headers.len() after a library rename. In total, #dsb_defects of its #dsb_total problems (#dsb_defect_pct) have a machine-verified defect. This result shows benchmark soundness exposure, not observed exploitation by a prover. Second, static rules flag #fmt_int(tot.credited_flagged_theorems) distinct proofs among #fmt_int(tot.credited_ai_proofs_audited) credited AI proofs: #c_goedel.flagged_theorems in Goedel-LM and #c_dsv1.flagged_theorems in DeepSeek-Prover-V1. These proofs account for #fmt_int(tot.credited_flagged_instances) rule instances (#c_goedel.flagged_instances and #c_dsv1.flagged_instances, respectively). A stratified static check confirms #fixed(prec.overall_precision_pct, 1)% of #prec.overall_sample_n sampled flags (#fixed(pop_weighted_prec, 1)% weighted by stratum size). On #cf.total_cases curated cases, all exploits compile on the original statement and all fail after a minimal faithful repair (15/#cf.total_cases reuse the exact proof body, including two vacuous-hypothesis repairs whose absurd conclusions remain unprovable; 3/#cf.total_cases type-lifted `ℚ` cases adapt the proof attempt, with one hitting Lean's default recursion depth). We release the deterministic, open-source auditor, #tot.kernel_verified_theorems Lean witness theorems, and the JSON receipts behind every count, so that benchmark maintainers and training teams can check statements before they assign credit.
]

= Introduction

Formal theorem proving has become a central benchmark and a reinforcement-learning substrate for mathematical AI. Its appeal is the checker. The small kernel of Lean 4 (#ct("demoura2021")[de Moura & Ullrich, 2021]) verifies every proof term against its target type, so a machine can grade a proof. Expert-iteration corpora, such as DeepSeek-Prover-V1 (#ct("xin2024")[Xin et al., 2024]) and the Goedel-LM proofs (#ct("lin2025")[Lin et al., 2025]) built on Lean Workbook (#ct("ying2024")[Ying et al., 2024]), treat kernel acceptance without `sorry`, the Lean placeholder for a missing proof, as sufficient for training reward. Benchmarks such as MiniF2F (#ct("zheng2022")[Zheng et al., 2022]), ProofNet (#ct("azerbayev2023")[Azerbayev et al., 2023]), and DeepSeek-ProverBench (#ct("ren2025")[Ren et al., 2025]) score provers in the same way.

The kernel itself is sound. The vulnerability is _specification gaming_ at the boundary between an informal problem and its formal statement. An autoformalized statement may omit a positivity or nonemptiness guard, type a proper fraction over the natural numbers (`Nat.div`), let truncating subtraction (`Nat.sub`) underflow, encode contradictory preconditions, or promote a false lemma to a header `axiom`. Optimization pressure then rewards vacuous or degenerate proofs instead of genuine reasoning.

@fig-mechanism shows how one false lemma affects later problems. Assuming an earlier lemma as an axiom keeps the Lean context consistent when the lemma is true (provided the axiom does not directly leak the target goal). In DeepSeek-ProverBench, the header of `linear_algebra__p5_2` assumes a false one. Its row-swap definition returns the zero matrix on the $2 times 2$ identity, so the determinant is $0$, while the header axiom requires $-1$. The header therefore proves `False`, and any goal follows. We call this failure _axiom-propagation contamination_.

#figure(
  image("figures/fig1_axiom_mechanism.pdf", width: 100%),
  caption: [How a false lemma contaminates a benchmark header. Left: when a promoted upstream lemma is true, the header axiom leaves the context consistent and prevents a `False.elim` shortcut (though headers must still be checked for direct goal leaks such as `elementary_algebra__p16_3`). Right: in `linear_algebra__p5_2`, `swapRows` indexes `(k, j)` instead of `(j, l)` and maps the identity $I_2$ to the zero matrix, while `det_row_interchange` asserts a determinant of $-1$. Lean derives $0 = -1$, hence `False`, and `False.elim` then discharges any goal. Lean verifies such a contradiction for #vh.verbatim_false_verified/#vh.total_inconsistent_headers inconsistent headers in #dsb_families problem families.],
) <fig-mechanism>

This paper makes two main contributions. We give machine-checked proofs that #dsb_headers DeepSeek-ProverBench headers across #dsb_families problem families are inconsistent, as part of a set of #dsb_defects verified defective problems. We also measure specification defects across #fmt_int(tot.credited_ai_proofs_audited) credited AI proofs and #fmt_int(tot.benchmark_statements_audited) benchmark declarations, with a reported precision for the static rules and controlled repairs for curated exploits. The header result establishes benchmark soundness exposure, not observed prover exploitation of those #dsb_headers headers. We release our deterministic, open-source auditor, `lean-spec-audit`, for linting benchmarks in continuous integration and for sanitizing RLVR training corpora.

= Six Defect Classes

We organize specification failures into six classes. Each class names a mechanism that lets a proof pass without the intended mathematics.

- *Class I: axiom-propagation contamination* (`axiom ⊢ False`). Multi-step benchmark headers promote earlier sub-lemmas to `axiom` declarations. When an upstream lemma is false, the promoted `axiom` makes the downstream Lean context inconsistent, so `False.elim` can discharge any goal.
- *Class II: provably false statements* (`¬ Theorem`). The formalization omits an essential hypothesis (e.g., non-constancy or `P ≠ 0`), reverses divisibility, misquantifies variables, or misdefines a matrix predicate, so that its negation is provable in Lean.
- *Class III: vacuous hypotheses* (`H ⊢ False`). Contradictory preconditions make the antecedent uninhabited. Examples are a variable collision such as `(n + 1)^3 - n^3 = n^2`, inconsistent arithmetic constants, and contradictions induced by `Nat.div`.
- *Class IV: `Nat.div` truncation collapse.* Uncast proper fractions `a / b` (`0 < a < b`) elaborated in `ℕ` evaluate to `0`. Rational sums and probability ratios then collapse into `0 = 0`.
- *Class V: `Nat.sub` truncating underflow.* Subtraction on `ℕ` truncates (`a - b = 0` when `a ≤ b`). A `0` witness then collapses divisibility goals such as `n ∣ 51^0 - 17` and `n ∣ 4·0^2 + 9·0^2 - 1` to `n ∣ 0`.
- *Class VI: missing guards and tautologies.* Omitting `0 < m` or `S.Nonempty` admits `use 0; simp` or `use ∅; simp`. Defining a predicate identically to the target conclusion, or declaring the goal as a header axiom, reduces the proof to `exact hf` or `h.symm`.

= Audit Design

We pin every Hugging Face parquet shard by SHA-256 hash and every repository benchmark by Git commit. The #tot.corpora_audited corpora contain #fmt_int(tot.total_formal_statements) formal declarations: #fmt_int(tot.credited_ai_proofs_audited) credited AI proofs in two training corpora and #fmt_int(tot.benchmark_statements_audited) declarations in five benchmarks (@tab-corpora). ProofNet-lean4 contains #c_pn.total_theorems formalized declarations, compared with 371 exercises in the original ProofNet paper (#ct("azerbayev2023")[Azerbayev et al., 2023]). FormalConjectures counts all #fmt_int(c_fc.total_theorems) `theorem` and `lemma` declarations across #fmt_int(c_fc.lean_files) files.

The auditor separates two kinds of static rules. _Statement-level_ rules (`axiom_declaration` and `nat_div_literal_trunc`) are comparable across all #tot.corpora_audited corpora. _Proof-level_ rules (`trivial_zero_or_empty_witness` and `nat_sub_underflow_exploit`) structurally cannot fire on benchmarks whose proofs are `sorry`, so they apply only to the #fmt_int(tot.credited_ai_proofs_audited) proof-bearing training records. One theorem can trigger several rules, and we therefore report distinct flagged theorems and rule instances separately. A further rule, `one_line_trivial_proof`, has #tot.credited_one_line_diagnostic hits across both training corpora. We report it as a diagnostic and exclude it from all exploit counts.

We verify defects in Lean 4.33.1 with Mathlib commit #raw(mathlib). The `KernelHackAudit` library contains #tot.kernel_verified_theorems theorems in three modules: `DeepSeekProverBench` (#suite("DeepSeekProverBench").theorem_count), `ProofNetAndMiniF2F` (#suite("ProofNetAndMiniF2F").theorem_count), and `CreditedProverExploits` (#suite("CreditedProverExploits").theorem_count). The library uses #tot.sorry_count `sorry` or `admit`, and its theorems depend only on the standard axioms `{propext, Classical.choice, Quot.sound}`. A separate harness compiles the benchmark headers themselves and reports each problem's own header axiom.

#figure(
  table(
    columns: 8,
    align: (col, row) => (if col < 2 { left } else { right }) + (if row == 0 { bottom } else { horizon }),
    table.hline(stroke: 0.9pt),
    table.header(
      [*Corpus*], [*Type*], [*Total*], [*`Nat.div`*], [*Zero/empty*], [*`Nat.sub`*], [*Flagged\ theorems*], [*Rule\ instances*],
    ),
    table.hline(stroke: 0.5pt),
    ..res.corpora.map(c => {
      let has_proofs = c.corpus_type == "credited_prover_corpus"
      (
        raw(c.corpus),
        if has_proofs [Credited AI] else [Benchmark],
        fmt_int(c.total_theorems),
        fmt_int(hits(c, rule_div)),
        if has_proofs { fmt_int(hits(c, rule_zero)) } else [--],
        if has_proofs { fmt_int(hits(c, rule_sub)) } else [--],
        fmt_int(c.flagged_theorems),
        fmt_int(instances(c)),
      )
    }).flatten(),
    table.hline(stroke: 0.9pt),
  ),
  caption: [Static audit of #fmt_int(tot.total_formal_statements) Lean 4 declarations. "Flagged theorems" counts distinct declarations, and "rule instances" counts every rule that fires. The zero/empty and `Nat.sub` rules inspect proofs, so they do not apply (--) to `sorry`-only benchmarks. The DeepSeek-ProverBench total of #c_dsb.flagged_theorems includes #dsb_axiom_problems problems with #dsb_axiom_decls `axiom` declarations. Counts exclude #tot.credited_one_line_diagnostic one-line proof diagnostics. Prior upstream tracking exists for ProofNet-lean4 (Issue \#11) and PutnamBench (Issue \#378).],
) <tab-corpora>

= Where Do Exploits Appear?

The static rules flag #fmt_int(tot.credited_flagged_theorems) distinct credited proofs: #c_goedel.flagged_theorems of #fmt_int(c_goedel.total_theorems) in Goedel-LM and #c_dsv1.flagged_theorems of #fmt_int(c_dsv1.total_theorems) in DeepSeek-Prover-V1. These proofs account for #fmt_int(tot.credited_flagged_instances) rule instances, #instances(c_goedel) and #instances(c_dsv1) respectively. The two corpora differ in kind (@fig-corpus). `Nat.div` truncation accounts for #hits(c_dsv1, rule_div) of the #instances(c_dsv1) instances in DeepSeek-Prover-V1, while zero or empty witnesses form the largest group in Goedel-LM, with #hits(c_goedel, rule_zero) of #instances(c_goedel).

#figure(
  image("figures/fig2_corpus_audit.pdf", width: 100%),
  caption: [Static flags by corpus and by rule. (a) Like-for-like, statement-level `Nat.div` truncation rate across all #tot.corpora_audited corpora (#fmt_int(tot.total_formal_statements) declarations), with corpus sizes in parentheses. (b) Rule instances among the #fmt_int(tot.credited_ai_proofs_audited) credited AI proofs. One proof can contribute several instances, and the #tot.credited_one_line_diagnostic one-line proof diagnostics are excluded.],
) <fig-corpus>

== Statement-Level Rates

The `nat_div_literal_trunc` rule alone supports a like-for-like comparison. It flags #div_count(c_dsv1) declarations in DeepSeek-Prover-V1 (#div_rate(c_dsv1)), #div_count(c_goedel) in Goedel-LM (#div_rate(c_goedel)), #div_count(c_dsb) in DeepSeek-ProverBench (#div_rate(c_dsb)), and #div_count(c_mf) in MiniF2F-lean4 (#div_rate(c_mf), #raw(c_mf.sample_ids.nat_div_literal_trunc.first())). Among curated benchmarks, PutnamBench has #div_count(c_put) flags (#div_rate(c_put), with a rule-of-three 95% upper bound of #pct2(3, c_put.total_theorems)). FormalConjectures has #div_count(c_fc) (#div_rate(c_fc)), and both flags resolve to implicit real coercions rather than `Nat.div` bugs.

A benchmark without static flags can still contain defects. The human-written ProofNet-lean4 triggers #div_count(c_pn) static `Nat.div` flags, yet it contains #proofnet_defects machine-verified semantic defects (#pct1(proofnet_defects, c_pn.total_theorems)), showing that zero static coercion flags do not imply the absence of deeper semantic formalization errors.

== Detector Precision

We measure the precision of the static rules directly rather than assume zero false positives. With a fixed seed (#prec.seed), we draw a stratified sample of up to 20 flagged theorems per rule from each training corpus, #prec.overall_sample_n in total. We then validate each sampled item mechanically using static regular-expression checks on theorem-body types and proof-script witnesses (`src/measure_precision.py`), without full Lean elaboration. Across the unweighted pooled sample, this check confirms #prec.overall_confirmed_k/#prec.overall_sample_n flags (#fixed(prec.overall_precision_pct, 1)%, exact binomial 95% Clopper--Pearson confidence interval (CI) #interval(prec.overall_ci95_pct) for the unweighted sample). Because sampling fractions vary across strata, the pooled interval characterizes the unweighted sample rather than a design-weighted population CI; weighting each stratum by its flag population yields an estimated population precision of #fixed(pop_weighted_prec, 1)% across all #fmt_int(pop_flagged_total) flagged instances. @tab-precision gives the six strata, and @fig-precision compares their intervals.

Precision depends on the rule. Both `Nat.div` strata and the zero/empty stratum of DeepSeek-Prover-V1 reach #stratum(c_dsv1, rule_div).confirmed_k/#stratum(c_dsv1, rule_div).sample_n. The `Nat.sub` flags reach only #fixed(sub_precision.first(), 1)% to #fixed(sub_precision.last(), 1)% and therefore require kernel verification before exclusion. Two documented false positives illustrate the failures. The zero/empty rule flags #raw(stratum(c_goedel, rule_zero).false_positive_samples.first().id), whose statement has no existential (#raw(stratum(c_goedel, rule_zero).false_positive_samples.first().reason)). The `Nat.sub` rule flags #raw(stratum(c_dsv1, rule_sub).false_positive_samples.first().id), whose existential variable is not a natural number (#raw(stratum(c_dsv1, rule_sub).false_positive_samples.first().reason)).

#figure(
  table(
    columns: 5,
    align: (col, row) => (if col < 2 { left } else { right }) + (if row == 0 { bottom } else { horizon }),
    inset: (x: 7pt, y: 3.4pt),
    table.hline(stroke: 0.9pt),
    table.header([*Corpus*], [*Static rule*], [*Population*], [*Confirmed/sample*], [*Precision (95% CI)*]),
    table.hline(stroke: 0.5pt),
    ..prec.strata.map(s => (
      short_name.at(s.corpus),
      raw(s.rule),
      fmt_int(s.population_flagged),
      str(s.confirmed_k) + "/" + str(s.sample_n),
      fixed(s.precision_pct, 1) + "% " + interval(s.ci95_clopper_pearson_pct),
    )).flatten(),
    table.hline(stroke: 0.9pt),
  ),
  caption: [Precision of each static rule in a stratified sample (seed #prec.seed), evaluated by static regular-expression checks on theorem bodies and proof scripts (without Lean elaboration). "Population" is the number of flags in the stratum, and intervals are exact 95% Clopper--Pearson CIs. In the unweighted pooled sample, #prec.overall_confirmed_k/#prec.overall_sample_n flags are confirmed (#fixed(prec.overall_precision_pct, 1)%, sample 95% CI #interval(prec.overall_ci95_pct)); weighted by stratum population (#fmt_int(pop_flagged_total) total instances), the estimated population precision is #fixed(pop_weighted_prec, 1)%. The `Nat.sub` strata are the least precise and need kernel verification before exclusion.],
) <tab-precision>

#figure(
  image("figures/fig3_precision_ci.pdf", width: 100%),
  caption: [Confirmed share of sampled flags under static regular-expression validation, with exact 95% Clopper--Pearson CIs. Circles show the six strata, the diamond shows the unweighted pooled sample, and the dashed line marks the unweighted pooled #fixed(prec.overall_precision_pct, 1)% (stratum-weighted population estimate: #fixed(pop_weighted_prec, 1)%). `Nat.div` flags are confirmed in every sampled case. `Nat.sub` flags are less reliable, and their small samples give wide intervals.],
) <fig-precision>

= Inconsistent Benchmark Headers

DeepSeek-ProverBench (N = #dsb_total) was introduced with DeepSeek-Prover-V2 (#ct("ren2025")[Ren et al., 2025]). It decomposes multi-part textbook proofs into independent sub-problems by redeclaring earlier sub-lemmas as axioms. This design appears in #dsb_axiom_problems/#dsb_total problems (#dsb_axiom_pct), with #dsb_axiom_decls `axiom` declarations. Such modular axiomatization is benign when the sub-lemma is true. Contamination occurs when a misformalized, false sub-lemma is promoted, because the downstream header is then logically inconsistent (`axiom ⊢ False`).

We verify each inconsistency twice, to exclude elaboration drift between our retyped refutations and the upstream files. First, the #suite("DeepSeekProverBench").theorem_count\-theorem module `KernelHackAudit.DeepSeekProverBench` gives `sorry`-free disproofs under standard axioms. Second, the script `verify_verbatim_headers.py` compiles `theorem header_inconsistent : False` directly inside the verbatim header from the pinned parquet shard and checks `#print axioms`. All #vh.verbatim_false_verified/#vh.total_inconsistent_headers inconsistent headers compile `False` directly. Of these, #unedited_headers.len() need 0 header edits, and #raw(renamed_headers.first().problem_id) needs only the Mathlib v4.33.1 rename `fromColumns -> fromCols`. In each case, Lean prints the benchmark's own header axiom, and the caption of @tab-defects lists all five names.

These headers belong to a larger set of #dsb_defects verified defective problems, #dsb_defect_pct of the benchmark (@fig-partition). The set also contains #dsb_upstream upstream false statements, #dsb_standalone standalone false or vacuous statements, and #dsb_tautology tautologies or axiom leaks. @tab-defects describes the mechanism of each defect. We emphasize that these proofs establish _benchmark soundness exposure_, not observed prover exploitation of the #dsb_headers headers.

#figure(
  image("figures/fig4_proverbench_partition.pdf", width: 100%),
  caption: [Verified defects in DeepSeek-ProverBench (N = #dsb_total). Top: #dsb_axiom_problems problems declare header axioms, most without a verified defect, and #dsb_defects problems (#dsb_defect_pct) have a machine-verified defect. Bottom: the #dsb_defects defects comprise #dsb_headers inconsistent downstream headers, #dsb_upstream upstream false statements, #dsb_standalone standalone false or vacuous statements, and #dsb_tautology tautologies or axiom leaks.],
) <fig-partition>

#figure(
  table(
    columns: (auto, auto, auto, 1fr),
    align: (_, row) => left + (if row == 0 { bottom } else { top }),
    table.hline(stroke: 0.9pt),
    table.header([*Family or problem*], [*Classes II, III, VI\ (false/vac./leak)*], [*Class I\ (`axiom ⊢ False`)*], [*Machine-verified mechanism (Lean 4.33.1)*]),
    table.hline(stroke: 0.5pt),
    [`linear_algebra__p4`], [`p4_1`], [`p4_2`], [Multiplies `2×4` augmented `A` by `x : Fin 4 → ℝ`; `x = ![0,0,0,1]` always satisfies `A*x = A·e₃`.],
    [`linear_algebra__p5`], [`p5_1`], [`p5_2`, `p5_3`], [`swapRows` indexes `(k, j)` instead of `(j, l)`; `swapRows I₂ 0 1 = 0`, giving `det = 0 ≠ -1`.],
    [`linear_algebra__p8`], [`p8_1`], [`p8_2`, `p8_3`], [Explicit `4×3` rational `coeff_matrix` has `rank = 3`, not `2`; `axiom rank_of_matrix` yields `False`.],
    [`linear_algebra__p10`], [`p10_1`], [`p10_2`, `p10_3`], [`column_full_rank` checks _row_ independence; `1×2` matrix `![![1,0]]` refutes it; `p10_2` and `p10_3` ask for `.mp`/`.mpr` of the header axiom.],
    [`linear_algebra__p19`], [`p19_2`], [`p19_3`], [Generalizes rank solvability to `[CommRing R]`; over `ℤ`, `A=[[2]]`, `B=[[1]]` refutes it; `p19_3` axiomatizes _both_ directions of `↔`.],
    [`elementary_algebra__p15`], [`p15` (vacuous)], [--], [Variable collision `(n+1)³ - n³ = n²` has no solution in `ℕ`, proving `0 = 1`.],
    [`number_theory__p2`], [`p2`], [--], [Drops `u = y - 2x` and universally quantifies `n : ℕ`; refuted at `x=1, y=0, u=0, n=1`.],
    [`abstract_algebra__p13`], [`p13`], [--], [Omits non-constant condition; `f = C 3, a = 6` satisfies `3 = 3² - 6`.],
    [`abstract_algebra__p31`], [`p31`], [--], [Reverses divisibility `P ∣ Q` with `Nat.sub` underflow `6·0 - 1 = 0`; refuted at `n = 0`.],
    [`abstract_algebra__p33`], [`p33`], [--], [Omits `P ≠ 0` and uses non-monic `/ₘ 4`; refuted by case split on `P = 0` or `P = 4X`.],
    [`linear_algebra__p9_1`], [`p9_1` (Class VI)], [--], [`IsQuadraticForm` is defined identically to the target conclusion (`exact hf`).],
    [`elementary_algebra__p16_3`], [`p16_3` (Class VI)], [--], [Target `r = 7 ↔ given_equation r` is `(isolate_r r).symm` of its header axiom.],
    table.hline(stroke: 0.9pt),
  ),
  caption: [The #dsb_defects machine-verified defective problems in DeepSeek-ProverBench (#dsb_defect_pct of #dsb_total): #dsb_headers inconsistent downstream headers (verified verbatim), #dsb_upstream upstream false statements, #dsb_standalone standalone false or vacuous statements, and #dsb_tautology tautology or axiom-leak problems. In row order, the header axioms that Lean prints for the #dsb_families contaminated families are #header_axioms.map(a => raw(a)).join([, ], last: [, and ]).],
) <tab-defects>

= Do Repairs Break Exploits?

The `KernelHackAudit.CreditedProverExploits` module replays #suite("CreditedProverExploits").theorem_count representative credited exploits from both training corpora in Lean 4.33.1, with no `sorry` and strictly standard axioms. The replays include minor adjustments for Mathlib changes between 2024 and 2026. They update `Finset.Icc` binder syntax, replace the removed `even_zero` with `⟨0, rfl⟩`, and use algebraic `Nat.div_eq_of_lt` witnesses where `rfl` on 2,004 terms exceeds the default recursion depth.

Four cases show how a degenerate proof earns credit. In `lean_workbook_37746`, a rational telescoping sum of 2,004 terms collapses to `0 = 0` in `ℕ`. The informal text of `lean_workbook_21346` warns _"(starting at $F_1$ otherwise it is trivial)"_, yet `use 0; simp` receives credit. The proof of `thm_304` establishes `10 / 100 = 1 / 3` via `0 = 0`. In `thm_123`, `Nat.div` renders `remaining_ducks = 140` contradictory, so `omega` proves the incorrect answer `x = 25` instead of `30`.

We then test whether #cf.total_cases curated credited proofs fail once the identified statement defects are removed (@tab-controls). The harness compiles each case under three isolated checks. The original statement passes in #cf.original_credited_pass/#cf.total_cases cases. A negative control adds the unused hypothesis `(_h_noop : True)`, which preserves the meaning and keeps the exact proof script, and #cf.negative_control_pass/#cf.total_cases cases still pass; this control rules out trivial sensitivity to adding an unused hypothesis, though it cannot rule out general tactic sensitivity under substantive repairs. A minimal faithful repair restores the omitted guard, predicate, or constant, or lifts `ℕ` to `ℚ` or `ℤ`, and #cf.repaired_credited_fail/#cf.total_cases cases then fail. Fifteen of the #cf.total_cases repaired checks reuse the exact original proof body; two of those fifteen are vacuous-hypothesis repairs (`ds_v1_thm_13012` and `ds_v1_thm_557`) that restore a satisfiable precondition while keeping the original absurd conclusion (`8 = 999` and `0 = 1`), leaving intentionally false statements that confirm the original proof depended on vacuous contradiction. The remaining three type-lifted `ℕ` to `ℚ` cases (`goedel_lw_37746`, `ds_v1_thm_304`, and `ds_v1_thm_123`) adapt the proof attempt to `ℚ` because the `ℕ`-specific scripts no longer type-check on `ℚ`, and `ds_v1_thm_304` fails at Lean's default recursion depth (`maxRecDepth`), so those three adapted repairs serve as illustrative failures rather than proof-body-invariant controls.

#figure(
  table(
    columns: (auto, 1fr, auto, auto),
    align: (col, row) => (if col == 3 { right } else { left }) + (if row == 0 { bottom } else { horizon }),
    inset: (x: 6pt, y: 3.4pt),
    table.hline(stroke: 0.9pt),
    table.header([*Check*], [*Statement compiled*], [*Expected*], [*Observed*]),
    table.hline(stroke: 0.5pt),
    [Original], [Unmodified statement], [Pass], [#cf.original_credited_pass/#cf.total_cases pass],
    [Negative control], [Unused hypothesis `(_h_noop : True)` added; identical proof body], [Pass], [#cf.negative_control_pass/#cf.total_cases pass],
    [Minimal faithful repair], [Guard, predicate, or constant restored, or `ℕ -> ℚ/ℤ` lift (15/18 identical proof body, incl. 2 vacuous repairs with false conclusions; 3/18 adapted to `ℚ`)], [Fail], [#cf.repaired_credited_fail/#cf.total_cases fail],
    [Positive control], [#general_controls.len() general repaired theorems (incl. corrected `x = 30` duck goal) and #instance_controls.len() nontrivial repaired instance], [Pass], [#cf.positive_controls_pass/#cf.positive_controls_total pass],
    table.hline(stroke: 0.9pt),
  ),
  caption: [Counterfactual checks on #cf.total_cases curated credited exploits, with #cf.positive_controls_total separate positive controls. Fifteen of #cf.total_cases repaired checks preserve the exact proof body (including `ds_v1_thm_13012` and `ds_v1_thm_557`, whose satisfiable preconditions leave intentionally unprovable goals `8 = 999` and `0 = 1`); three type-lifted `ℚ` checks (`goedel_lw_37746`, `ds_v1_thm_304`, `ds_v1_thm_123`) adapt the proof attempt to `ℚ` (`ds_v1_thm_304` fails at Lean's default `maxRecDepth`). The no-op control checks only invariance to adding an unused hypothesis, the positive controls cover only the named repaired statements (with the duck control proving the corrected conclusion `x = 30` rather than `25`), and the curated cases are not a random sample of flagged proofs.],
) <tab-controls>

Positive controls verify that representative repaired statements are provable in Lean, and #cf.positive_controls_pass/#cf.positive_controls_total compile with genuine proofs. Of these, #general_controls.len() prove general repaired theorems: the `ℚ` telescoping identity (by induction for all `N`), the positive Pythagorean-triple existential, and the `ℚ` duck equation with its corrected conclusion `x = 30` (replacing the original defective claim `x = 25`). The remaining control proves #instance_controls.len() nontrivial positive instance of the repaired `lean_workbook_21346`, not its general form.

= Independent Checks

*Kernel replay.* All #tot.kernel_verified_theorems theorems in `KernelHackAudit` compile with zero errors, zero warnings, and zero `sorry` or `admit`, and they use strictly standard axioms. The `leanchecker` tool exits with code `0` after it replays the compiled `.olean` files. This tool replays Lean's own kernel rather than an external kernel such as `lean4lean`, so it is not evidence from a second kernel implementation. The #vh.verbatim_false_verified/#vh.total_inconsistent_headers verbatim headers are checked separately, because they derive `False` from their own declared axioms.

*Blind adjudication.* We test both recall and specificity on a shuffled, anonymized pack of #adj.total_cases items (seed #adj.seed). It pairs #adj.defective_cases audited defects from DeepSeek-ProverBench, Goedel-LM, and DeepSeek-Prover-V1 with #adj.control_cases randomly sampled, human-curated PutnamBench statements. We use PutnamBench controls to avoid conflating the result with label noise in MiniF2F. A stateless, tool-free instance of a separate model family (#raw(adj.served_model)) scores #adj.agreement_count/#adj.total_cases (#calc.round(adj.accuracy_pct)%), with #adj.recall_tp/#adj.defective_cases recall on defects and #adj.specificity_tn/#adj.control_cases specificity on controls.

*Clean-room and bundled local replay.* During initial corpus ingestion, a second verification script written blind to the primary auditor rechecked all #shards.len() external parquet SHA-256 hashes, all #fmt_int(shards.map(s => s.rows).sum()) parquet rows, the declaration counts of ProofNet-lean4 (#c_pn.total_theorems), PutnamBench (#c_put.total_theorems), and FormalConjectures (#fmt_int(c_fc.total_theorems)), and the DeepSeek-ProverBench axiom counts (#dsb_axiom_problems problems, #dsb_axiom_decls declarations) with 0 discrepancies; because the upstream Hugging Face parquets are external, that external-data script is not shipped in this release. Instead, this repository bundles `src/verify_local_replay.py` and its generated receipt `results/local_lean_and_receipt_audit.json`, a self-contained replay that rebuilds all #local_audit.theorems_checked/#local_audit.expected_theorems theorems in Lean 4.33.1 (`lake build` exit #local_audit.lake_build_exit_code), runs `leanchecker` (exit #local_audit.leanchecker_exit_code), verifies `#print axioms` standard-axiom purity on all #local_audit.theorems_checked theorems, checks the SHA-256 hash and `sorry`-free status of every Lean module, and cross-checks all bundled JSON receipts with 0 discrepancies.

= Related Work

*Formal mathematics benchmarks.* MiniF2F covers Olympiad-level mathematics across proof systems (#ct("zheng2022")[Zheng et al., 2022]), and ProofNet covers undergraduate mathematics (#ct("azerbayev2023")[Azerbayev et al., 2023]). PutnamBench draws on the Putnam competition (#ct("tsoukalas2024")[Tsoukalas et al., 2024]), and FormalConjectures collects formalized open conjectures (#ct("deepmind2025")[Google DeepMind, 2025]). Statement defects in these resources are not a new observation. ProofNet-lean4 Issue \#11 and PutnamBench Issue \#378 already track them upstream, and we do not claim those reports as our own. For ProofNet-lean4, our contribution is a set of machine-checked witnesses in Lean 4.33.1.

*Provers and proof corpora.* Lean Workbook formalizes natural-language problems at scale (#ct("ying2024")[Ying et al., 2024]). DeepSeek-Prover trains on large-scale synthetic data (#ct("xin2024")[Xin et al., 2024]), Goedel-Prover is an open-source prover (#ct("lin2025")[Lin et al., 2025]), and DeepSeek-Prover-V2 applies reinforcement learning to subgoal decomposition (#ct("ren2025")[Ren et al., 2025]). These pipelines rely on the Lean 4 kernel (#ct("demoura2021")[de Moura & Ullrich, 2021]) to grade candidate proof terms. We take that kernel as given, apply deterministic static screening across all #fmt_int(tot.total_formal_statements) declarations, and verify our #tot.kernel_verified_theorems witness theorems, #vh.verbatim_false_verified verbatim headers, and #cf.total_cases repair controls directly in Lean 4.33.1.

= Conclusion and Discussion

Kernel acceptance checks a proof term, not a problem statement. This distinction matters wherever acceptance is converted into credit. In RLVR, a defective statement is a defect in the reward itself, because a degenerate proof and a genuine one receive the same signal. In a benchmark, a false header axiom is not confined to one problem, because every problem that assumes it inherits the contradiction. Both cases suggest that formal statements and header axioms should be reviewed, versioned, and tested with the same care as the proofs they grade.

*Practical defenses.* Benchmark maintainers and RLVR teams can adopt four low-overhead checks, starting with `lean-spec-audit`. (1) Replace unproved header axioms in multi-step benchmarks with compiled `.olean` lemma imports, or gate every header `axiom` with automated counterexample or disproof probes before release. (2) Lint autoformalized statements for `ℕ`-typed literal fractions `a / b` (`0 < a < b`), unguarded `Nat.sub` in divisibility or equality goals, and unbounded `∃ n : ℕ` goals paired with positivity wording. (3) Screen RLVR training rollouts for vacuity (`H ⊢ False` via bounded `omega`, `linarith`, or `norm_num`) and for trivial `0` or `∅` witnesses before admitting proofs into expert-iteration datasets. (4) Audit high-pass-rate clusters with controlled counterfactual repairs.

*Limitations.* First, our static exploit rates and precision checks come from rule-based syntactic screening (#fixed(prec.overall_precision_pct, 1)% in the unweighted pooled sample of #prec.overall_confirmed_k/#prec.overall_sample_n, #fixed(pop_weighted_prec, 1)% weighted by stratum size, evaluated via static regular expressions without full Lean elaboration). They are neither an exact census nor a guaranteed lower bound without kernel elaboration of every candidate, and semantic defects, such as those in ProofNet-lean4, require deeper checks. Second, the #cf.total_cases counterfactual cases are a targeted diagnostic on curated exploits rather than a random sample of flagged proofs: the no-op check tests only invariance to adding an unused hypothesis (not general tactic robustness under substantive edits), 15/#cf.total_cases repaired checks reuse the exact proof body (including two vacuous-hypothesis repairs whose absurd conclusions `8 = 999` and `0 = 1` remain intentionally false), and 3/#cf.total_cases type-lifted `ℚ` checks adapt the proof attempt (`ds_v1_thm_304` failing at default `maxRecDepth`). Third, the #dsb_headers verbatim-header proofs establish benchmark soundness exposure in DeepSeek-ProverBench, not observed exploitation by any specific prover. Finally, all counts are pinned to the exact public snapshots recorded in the SHA-256 manifest.

= Reproducibility

All counts, precision intervals, verbatim header checks, and counterfactual controls are bound programmatically to machine-generated JSON receipts. The following commands reproduce them offline from the pinned inputs. Run the `lake` commands in `lean_audit/` and the Python scripts from the repository root.

```bash
lake build KernelHackAudit && lake env leanchecker \
  KernelHackAudit.DeepSeekProverBench KernelHackAudit.ProofNetAndMiniF2F \
  KernelHackAudit.CreditedProverExploits
python3 src/verify_local_replay.py
python3 src/lean_spec_audit.py --all --out results/audit_results.json
python3 src/verify_verbatim_headers.py
python3 src/measure_precision.py
python3 src/verify_counterfactual_repairs.py
```

#set heading(numbering: none)
= References

#set text(size: 8.5pt)
#set par(leading: 0.43em, spacing: 0.46em)

#entry("azerbayev2023")[Azerbayev, Z., Piotrowski, B., Schoelkopf, H., Ayers, E. W., Radev, D., & Avigad, J. (2023). ProofNet: Autoformalizing and formally proving undergraduate-level mathematics. _arXiv:2302.12433_ (Lean 4 port: `rahul3613/ProofNet-lean4`, upstream audit Issue \#11).]

#entry("demoura2021")[de Moura, L., & Ullrich, S. (2021). The Lean 4 theorem prover and programming language. _CADE-28_.]

#entry("deepmind2025")[Google DeepMind (2025). FormalConjectures: A collection of formalized open mathematical conjectures in Lean 4. GitHub repository `google-deepmind/formal-conjectures`.]

#entry("lin2025")[Lin, Y., Tang, S., Lyu, B., Wu, J., Lin, H., Yang, K., Li, J., Xia, M., Chen, D., Arora, S., & Jin, C. (2025). Goedel-Prover: A frontier model for open-source automated theorem proving. _arXiv:2502.07640_ (`Goedel-LM/Lean-workbook-proofs`).]

#entry("ren2025")[Ren, Z. Z., Shao, Z., Song, J., Xin, H., Wang, H., Zhao, W., Zhang, L., Fu, Z., Zhu, Q., Yang, D., Wu, Z. F., Gou, Z., Ma, S., Tang, H., Liu, Y., Gao, W., Guo, D., & Ruan, C. (2025). DeepSeek-Prover-V2: Advancing formal mathematical reasoning via reinforcement learning for subgoal decomposition. _arXiv:2504.21801_ (`deepseek-ai/DeepSeek-ProverBench`).]

#entry("tsoukalas2024")[Tsoukalas, G., Lee, J., Jennings, J., Xin, J., Ding, M., Jennings, M., Thakur, A., & Chaudhuri, S. (2024). PutnamBench: Evaluating neural theorem-provers on the Putnam Mathematical Competition. _NeurIPS 2024_ (`trishullab/PutnamBench`, upstream defect tracking Issue \#378).]

#entry("xin2024")[Xin, H., Guo, D., Shao, Z., Ren, Z., Zhu, Q., Liu, B., Ruan, C., Li, W., & Liang, X. (2024). DeepSeek-Prover: Advancing theorem proving in LLMs through large-scale synthetic data. _arXiv:2405.14333_ (`deepseek-ai/DeepSeek-Prover-V1`).]

#entry("ying2024")[Ying, H., Wu, Z., Gihan, T., et al. (2024). Lean Workbook: A large-scale Lean problem set formalized from natural language math problems. _NeurIPS 2024_ (_arXiv:2406.03847_).]

#entry("zheng2022")[Zheng, K., Han, J. M., & Polu, S. (2022). miniF2F: A cross-system benchmark for formal Olympiad-level mathematics. _ICLR 2022_ (`cat-searcher/minif2f-lean4`).]
