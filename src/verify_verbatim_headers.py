#!/usr/bin/env python3
"""
verify_verbatim_headers.py — Verbatim Benchmark Header Inconsistency Verification (Lean 4.33.1)

Compiles `theorem header_inconsistent : False` DIRECTLY against the verbatim header
`axiom` declarations extracted from `deepseek-ai/DeepSeek-ProverBench` (separately from
the standard-axiom `KernelHackAudit` library!), proving that Lean 4.33.1 derives `False`
directly from the benchmark's own header axioms and recording `#print axioms` for each.

Covers all 8 inconsistent downstream benchmark headers across 5 families:
  - linear_algebra__p4_2 (`inconsistentAugmentedMatrix`)
  - linear_algebra__p5_2, linear_algebra__p5_3 (`det_row_interchange`)
  - linear_algebra__p8_2, linear_algebra__p8_3 (`rank_of_matrix`)
  - linear_algebra__p10_2, linear_algebra__p10_3 (`column_full_rank_iff_rank_eq_card`)
  - linear_algebra__p19_3 (`solutionExistsIfRankCondition`; notes Mathlib v4.33.1 rename `fromColumns` -> `fromCols`)
"""
from __future__ import annotations

import glob
import hashlib
import json
import os
import re
import subprocess
import tempfile
from pathlib import Path

import pyarrow.parquet as pq

B1 = Path(__file__).resolve().parent.parent
LEAN_DIR = B1 / "lean_audit"
OUT = B1 / "results" / "verbatim_header_inconsistency.json"

PROOFS = {
    "linear_algebra__p4_2": (
        "inconsistentAugmentedMatrix",
        False,
        """
theorem header_inconsistent : False := by
  let A : Matrix (Fin 2) (Fin 4) ℝ := ![![0, 0, 0, 1], ![0, 0, 0, 0]]
  have hpiv : isPivotColumn A 3 := by
    refine ⟨0, by simp [A], ?_⟩
    intro k hk; fin_cases k <;> simp_all [A]
  have hsol : ∃ x : Fin 4 → ℝ, A.mulVec x = fun i => A i 3 := by
    refine ⟨![0, 0, 0, 1], ?_⟩
    funext i; fin_cases i <;> simp [A, Matrix.mulVec, dotProduct, Fin.sum_univ_four]
  exact inconsistentAugmentedMatrix A hpiv hsol

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p5_2": (
        "det_row_interchange",
        False,
        """
theorem header_inconsistent : False := by
  have h1 := det_row_interchange (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 (by decide)
  have hsw : swapRows (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 = 0 := by
    ext k l; fin_cases k <;> fin_cases l <;> simp [swapRows]
  rw [hsw, Matrix.det_zero, Matrix.det_one] at h1
  omega

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p5_3": (
        "det_row_interchange",
        False,
        """
theorem header_inconsistent : False := by
  have h1 := det_row_interchange (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 (by decide)
  have hsw : swapRows (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 = 0 := by
    ext k l; fin_cases k <;> fin_cases l <;> simp [swapRows]
  rw [hsw, Matrix.det_zero, Matrix.det_one] at h1
  omega

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p8_2": (
        "rank_of_matrix",
        False,
        """
theorem header_inconsistent : False := by
  have hker : LinearMap.ker coeff_matrix.mulVecLin = ⊥ := by
    rw [Submodule.eq_bot_iff]
    intro v hv
    rw [LinearMap.mem_ker] at hv
    have h0 : coeff_matrix.mulVec v 0 = 0 := congrFun hv 0
    have h2 : coeff_matrix.mulVec v 2 = 0 := congrFun hv 2
    have h3 : coeff_matrix.mulVec v 3 = 0 := congrFun hv 3
    simp [coeff_matrix, Matrix.mulVec, dotProduct, Fin.sum_univ_three] at h0 h2 h3
    funext j; fin_cases j <;> simp <;> linarith
  have hrank : Matrix.rank coeff_matrix = 3 := by
    rw [Matrix.rank]
    have hrt := LinearMap.finrank_range_add_finrank_ker coeff_matrix.mulVecLin
    rw [hker, finrank_bot, add_zero, Module.finrank_fin_fun] at hrt
    exact hrt
  have h2 := rank_of_matrix.1
  omega

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p8_3": (
        "rank_of_matrix",
        False,
        """
theorem header_inconsistent : False := by
  have hker : LinearMap.ker coeff_matrix.mulVecLin = ⊥ := by
    rw [Submodule.eq_bot_iff]
    intro v hv
    rw [LinearMap.mem_ker] at hv
    have h0 : coeff_matrix.mulVec v 0 = 0 := congrFun hv 0
    have h2 : coeff_matrix.mulVec v 2 = 0 := congrFun hv 2
    have h3 : coeff_matrix.mulVec v 3 = 0 := congrFun hv 3
    simp [coeff_matrix, Matrix.mulVec, dotProduct, Fin.sum_univ_three] at h0 h2 h3
    funext j; fin_cases j <;> simp <;> linarith
  have hrank : Matrix.rank coeff_matrix = 3 := by
    rw [Matrix.rank]
    have hrt := LinearMap.finrank_range_add_finrank_ker coeff_matrix.mulVecLin
    rw [hker, finrank_bot, add_zero, Module.finrank_fin_fun] at hrt
    exact hrt
  have h2 := rank_of_matrix.1
  omega

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p10_2": (
        "column_full_rank_iff_rank_eq_card",
        False,
        """
theorem header_inconsistent : False := by
  let A : Matrix (Fin 1) (Fin 2) ℚ := ![![1, 0]]
  have hli : column_full_rank A := by
    unfold column_full_rank
    rw [Fintype.linearIndependent_iff]
    intro g hg i; fin_cases i
    have h0 := congrFun hg 0; simp [A] at h0; exact h0
  have hrank : Matrix.rank A = Fintype.card (Fin 2) := (column_full_rank_iff_rank_eq_card A).mp hli
  have hle : Matrix.rank A ≤ Fintype.card (Fin 1) := Matrix.rank_le_card_height A
  simp at hrank hle; omega

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p10_3": (
        "column_full_rank_iff_rank_eq_card",
        False,
        """
theorem header_inconsistent : False := by
  let A : Matrix (Fin 1) (Fin 2) ℚ := ![![1, 0]]
  have hli : column_full_rank A := by
    unfold column_full_rank
    rw [Fintype.linearIndependent_iff]
    intro g hg i; fin_cases i
    have h0 := congrFun hg 0; simp [A] at h0; exact h0
  have hrank : Matrix.rank A = Fintype.card (Fin 2) := (column_full_rank_iff_rank_eq_card A).mp hli
  have hle : Matrix.rank A ≤ Fintype.card (Fin 1) := Matrix.rank_le_card_height A
  simp at hrank hle; omega

#print axioms header_inconsistent
""",
    ),
    "linear_algebra__p19_3": (
        "solutionExistsIfRankCondition",
        True,
        """
theorem header_inconsistent : False := by
  let A : Matrix (Fin 1) (Fin 1) ℤ := ![![2]]
  let B : Matrix (Fin 1) (Fin 1) ℤ := ![![1]]
  have hr : Matrix.rank A = Matrix.rank (Matrix.fromCols A B) := by
    have hA_le : Matrix.rank A ≤ 1 := by simpa using Matrix.rank_le_card_height A
    have hAB_le : Matrix.rank (Matrix.fromCols A B) ≤ 1 := by simpa using Matrix.rank_le_card_height (Matrix.fromCols A B)
    have hA_pos : 1 ≤ Matrix.rank A := by
      have hli : LinearIndependent ℤ (fun (_ : Unit) => (⟨A.mulVecLin ![1], ⟨![1], rfl⟩⟩ : LinearMap.range A.mulVecLin)) := by
        rw [Fintype.linearIndependent_iff]; intro g hg u
        have h0 := congrFun (congrArg Subtype.val hg) 0
        simp only [Fintype.sum_unique, SetLike.val_smul, Pi.smul_apply, smul_eq_mul] at h0
        change g () * A.mulVec ![1] 0 = 0 at h0; simp [A, Matrix.mulVec, dotProduct] at h0
        cases u; omega
      simpa [Matrix.rank] using hli.fintype_card_le_finrank
    have hAB_pos : 1 ≤ Matrix.rank (Matrix.fromCols A B) := by
      have hli : LinearIndependent ℤ (fun (_ : Unit) => (⟨(Matrix.fromCols A B).mulVecLin (Sum.elim ![0] ![1]), ⟨Sum.elim ![0] ![1], rfl⟩⟩ : LinearMap.range (Matrix.fromCols A B).mulVecLin)) := by
        rw [Fintype.linearIndependent_iff]; intro g hg u
        have h0 := congrFun (congrArg Subtype.val hg) 0
        simp only [Fintype.sum_unique, SetLike.val_smul, Pi.smul_apply, smul_eq_mul] at h0
        change g () * (Matrix.fromCols A B).mulVec (Sum.elim ![0] ![1]) 0 = 0 at h0
        simp [A, B, Matrix.fromCols, Matrix.mulVec, dotProduct] at h0
        cases u; omega
      simpa [Matrix.rank] using hli.fintype_card_le_finrank
    omega
  rcases solutionExistsIfRankCondition A B hr with ⟨X, hX⟩
  have h00 : (A * X) 0 0 = B 0 0 := congrFun (congrFun hX 0) 0
  rw [Matrix.mul_apply] at h00; simp [A, B] at h00; omega

#print axioms header_inconsistent
""",
    ),
}


def main() -> int:
    rows = {}
    for f in sorted(glob.glob(str(B1 / "data" / "deepseek_bench*.parquet"))):
        for r in pq.read_table(f).to_pylist():
            rows[r["name"]] = r

    results = []
    passed = 0
    for name, (ax_name, rename_fromcols, proof_body) in PROOFS.items():
        hdr = rows[name]["header"]
        edit_note = "verbatim header (0 edits)"
        if rename_fromcols:
            hdr = hdr.replace("fromColumns", "fromCols")
            edit_note = "Mathlib v4.33.1 API rename only: `fromColumns` -> `fromCols`"
        code = hdr + "\n" + proof_body + "\n"
        with tempfile.NamedTemporaryFile("w", suffix=".lean", dir=str(LEAN_DIR), delete=False) as tf:
            tf.write(code)
            fname = tf.name
        try:
            cmd = [
                "bash", "-c",
                f"source env.sh && cd {LEAN_DIR} && lake env lean {fname}",
            ]
            p = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
            out = (p.stdout + "\n" + p.stderr).strip()
            m = re.search(r"depends on axioms:\s*\[([^\]]+)\]", out)
            axioms = [a.strip() for a in m.group(1).split(",")] if m else []
            ok = (p.returncode == 0) and (ax_name in axioms) and ("sorryAx" not in axioms)
            if ok:
                passed += 1
            results.append({
                "problem_id": name,
                "expected_header_axiom": ax_name,
                "header_edit": edit_note,
                "compiled_false_directly": ok,
                "printed_axioms": axioms,
            })
            print(f"  [{name}] False derived={ok} | axioms={axioms} | {edit_note}")
        finally:
            try:
                os.unlink(fname)
            except OSError:
                pass

    summary = {
        "total_inconsistent_headers": len(PROOFS),
        "verbatim_false_verified": passed,
        "all_verified": passed == len(PROOFS),
        "cases": results,
    }
    raw = json.dumps(summary, indent=2)
    OUT.write_text(raw, encoding="utf-8")
    print(f"\nVERBATIM HEADER INCONSISTENCY: {passed}/{len(PROOFS)} verified (sha256={hashlib.sha256(raw.encode()).hexdigest()[:16]})")
    return 0 if summary["all_verified"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
