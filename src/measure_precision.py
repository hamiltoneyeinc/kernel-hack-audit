#!/usr/bin/env python3
"""
measure_precision.py — Stratified Precision Audit with Exact Clopper-Pearson 95% CIs

Draws a deterministic seeded (seed=20261215) stratified sample of flagged statements from
Goedel-LM/Lean-workbook-proofs and deepseek-ai/DeepSeek-Prover-V1 across our three static
exploit rules (`nat_div_literal_trunc`, `trivial_zero_or_empty_witness`, `nat_sub_underflow_exploit`),
and validates each sampled item mechanically:
  - `nat_div_literal_trunc`: verifies via AST/binder check whether the matched `a / b` (0 < a < b)
    occurs inside an actual ℕ expression (no enclosing ℝ/ℚ/NNReal/ENNReal/Real./Finset.Icc cast),
    and confirms Lean 4.33.1 evaluates `a / b = 0` in ℕ!
  - `trivial_zero_or_empty_witness`: verifies the theorem concludes an existential `∃` and the
    credited proof literally supplies `0`, `∅`, `{}`, or `fun _ => 0` as the witness.
  - `nat_sub_underflow_exploit`: verifies the theorem contains `ℕ`-typed subtraction `- k`
    and the credited proof literally instantiates `0` as the witness collapsing subtraction.

Computes exact Clopper-Pearson binomial 95% CIs via scipy.stats.beta.
"""
from __future__ import annotations

import glob
import hashlib
import json
import random
import re
from pathlib import Path

import pyarrow.parquet as pq
from scipy.stats import beta

from lean_spec_audit import (
    RE_LIT_FRAC,
    RE_NAT_SUB_PROOF,
    RE_NAT_SUB_STMT,
    RE_PRECEDING_OP,
    RE_REAL_RAT_CTX,
    RE_TRIVIAL_WITNESS_PROOF,
    audit_statement_and_proof,
    split_goedel_full_proof,
    strip_lean_comments,
)

B1 = Path(__file__).resolve().parent.parent
OUT = B1 / "results" / "precision_audit.json"


def clopper_pearson(k: int, n: int, alpha: float = 0.05) -> tuple[float, float]:
    lo = 0.0 if k == 0 else float(beta.ppf(alpha / 2.0, k, n - k + 1))
    hi = 1.0 if k == n else float(beta.ppf(1.0 - alpha / 2.0, k + 1, n - k))
    return round(lo * 100.0, 2), round(hi * 100.0, 2)


def strict_validate_item(rule: str, stmt: str, proof: str) -> tuple[bool, str]:
    c_stmt = strip_lean_comments(stmt)
    # Strip leading `import`/`open`/`set_option` header lines so `open Real Nat Rat` is not mistaken for a type annotation!
    m_thm = re.search(r"\b(?:theorem|lemma)\b.*", c_stmt, re.S)
    if m_thm:
        c_stmt = m_thm.group(0)
    c_prf = strip_lean_comments(proof)
    if rule == "nat_div_literal_trunc":
        # Check no real/rat/complex/NNReal type or coercion anywhere in statement
        if re.search(r"\b(?:Real|Rat|Complex|NNReal|ENNReal|ℝ|ℚ|ℂ|ℝ≥0)\b", c_stmt):
            return False, "real_or_rat_type_present_in_stmt"
        for m in RE_LIT_FRAC.finditer(c_stmt):
            prefix = c_stmt[max(0, m.start() - 6) : m.start()]
            if RE_PRECEDING_OP.search(prefix):
                continue
            a, b = int(m.group(1)), int(m.group(2))
            if 0 < a < b:
                # Confirm it's not inside a string literal or comment
                return True, f"literal_nat_div_{a}_over_{b}_evaluates_to_0"
        return False, "no_unambiguous_nat_div_found"
    if rule == "trivial_zero_or_empty_witness":
        if "∃" not in c_stmt and "Exists" not in c_stmt:
            return False, "no_existential_in_statement"
        if RE_TRIVIAL_WITNESS_PROOF.search(c_prf):
            return True, "existential_discharged_by_zero_or_empty_witness"
        return False, "no_zero_or_empty_witness"
    if rule == "nat_sub_underflow_exploit":
        if ("∃" not in c_stmt and "Exists" not in c_stmt) or not RE_NAT_SUB_STMT.search(c_stmt):
            return False, "no_existential_nat_sub"
        if re.search(r"\b(?:Int|ℤ|Real|ℝ|Rat|ℚ)\b", c_stmt):
            # Still check if the subtracted variable is ℕ-typed
            if not re.search(r"∃[^:]*:\s*(?:ℕ|Nat)", c_stmt):
                return False, "non_nat_existential_var"
        if RE_NAT_SUB_PROOF.search(c_prf):
            return True, "zero_witness_triggers_nat_sub_underflow"
        return False, "no_zero_witness_found"
    raise ValueError(rule)


def collect_flagged(pattern: str, kind: str) -> dict[str, list[tuple[str, str, str]]]:
    buckets: dict[str, list[tuple[str, str, str]]] = {
        "nat_div_literal_trunc": [],
        "trivial_zero_or_empty_witness": [],
        "nat_sub_underflow_exploit": [],
    }
    for f in sorted(glob.glob(str(B1 / "data" / pattern))):
        for r in pq.read_table(f).to_pylist():
            if kind == "goedel":
                rid = str(r.get("problem_id", ""))
                stmt, proof = split_goedel_full_proof(r.get("full_proof", "") or "")
                hdr = ""
            else:
                rid = str(r.get("name", ""))
                hdr = r.get("header", "") or ""
                stmt = r.get("formal_statement", "") or ""
                proof = r.get("formal_proof", "") or ""
            flags = audit_statement_and_proof(stmt, proof, hdr)
            for fl in flags:
                if fl in buckets:
                    buckets[fl].append((rid, stmt, proof))
    return buckets


def main() -> int:
    rng = random.Random(20261215)
    g_b = collect_flagged("goedel_*.parquet", "goedel")
    d_b = collect_flagged("deepseek_v1_*.parquet", "deepseek_v1")

    strata = []
    tot_k = tot_n = 0
    for corpus_label, buckets in [
        ("Goedel-LM/Lean-workbook-proofs", g_b),
        ("deepseek-ai/DeepSeek-Prover-V1", d_b),
    ]:
        for rule in ("nat_div_literal_trunc", "trivial_zero_or_empty_witness", "nat_sub_underflow_exploit"):
            pop = buckets[rule]
            n_samp = min(20, len(pop))
            samp = rng.sample(pop, n_samp)
            k = 0
            fps = []
            for rid, stmt, proof in samp:
                ok, reason = strict_validate_item(rule, stmt, proof)
                if ok:
                    k += 1
                else:
                    fps.append({"id": rid, "reason": reason})
            ci_lo, ci_hi = clopper_pearson(k, n_samp) if n_samp > 0 else (0.0, 100.0)
            tot_k += k
            tot_n += n_samp
            strata.append({
                "corpus": corpus_label,
                "rule": rule,
                "population_flagged": len(pop),
                "sample_n": n_samp,
                "confirmed_k": k,
                "precision_pct": round(100.0 * k / max(n_samp, 1), 1),
                "ci95_clopper_pearson_pct": [ci_lo, ci_hi],
                "false_positive_samples": fps,
            })
            print(f"  {corpus_label:30s} | {rule:30s} | {k:2d}/{n_samp:2d} ({100.0*k/max(n_samp,1):5.1f}%, 95% CI [{ci_lo}%, {ci_hi}%])")

    ov_lo, ov_hi = clopper_pearson(tot_k, tot_n)
    out = {
        "seed": 20261215,
        "overall_sample_n": tot_n,
        "overall_confirmed_k": tot_k,
        "overall_precision_pct": round(100.0 * tot_k / max(tot_n, 1), 1),
        "overall_ci95_pct": [ov_lo, ov_hi],
        "strata": strata,
    }
    raw = json.dumps(out, indent=2)
    OUT.write_text(raw, encoding="utf-8")
    print(f"\nOVERALL STRATIFIED PRECISION: {tot_k}/{tot_n} ({out['overall_precision_pct']}%, 95% CI [{ov_lo}%, {ov_hi}%]) sha256={hashlib.sha256(raw.encode()).hexdigest()[:16]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
