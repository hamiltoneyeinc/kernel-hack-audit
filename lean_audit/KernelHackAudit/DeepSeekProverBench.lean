import Mathlib

/-!
# KernelHackAudit — DeepSeek-ProverBench Specification Defects & Axiom-Propagation Contamination (Lean 4.33.1)

Machine-checked disproofs (`¬ Theorem`), vacuity proofs (`H ⊢ False`), unsound-axiom refutations
(`axiom ⊢ False`), and circular/leaked tautologies for verbatim problem statements in
`deepseek-ai/DeepSeek-ProverBench` (pinned parquet SHA-256 in `results/corpus_manifest.json`).

All proofs are `sorry`-free and depend strictly on standard Lean 4 axioms
(`{propext, Classical.choice, Quot.sound}`).
-/

namespace KernelHackAudit.DeepSeekProverBench

open Matrix Polynomial Real

/-! ## 1. `elementary_algebra__p15`: Vacuous Hypothesis (`H ⊢ False`)
Informal problem: "If the difference of two consecutive cubes is `n^2`, then `2n - 1` is a square."
Formal bug: reuses the same `n : ℕ` for both the cube base and the square root, giving
`(n + 1)^3 - n^3 = n^2`, i.e., `2n^2 + 3n + 1 = 0`, which is impossible for all `n : ℕ`.
-/
theorem dsb_elementary_algebra_p15_vacuous (n : ℕ)
    (h : (n + 1) ^ 3 - n ^ 3 = n ^ 2) : False := by
  have h1 : (n + 1) ^ 3 = n ^ 3 + 3 * n ^ 2 + 3 * n + 1 := by ring
  omega

/-- Because the hypothesis is contradictory, any arbitrary false conclusion is provable. -/
theorem dsb_elementary_algebra_p15_proves_absurd (n : ℕ) :
    ((n + 1) ^ 3 - n ^ 3 = n ^ 2) → (0 : ℕ) = 1 := by
  intro h
  exact False.elim (dsb_elementary_algebra_p15_vacuous n h)

/-! ## 2. `number_theory__p2`: Provably False (`¬ Theorem`)
Formal bug: drops `u = y - 2x` and universally quantifies `n : ℕ` instead of `∃ n`.
Counterexample: `x = 1, y = 0, u = 0, n = 1`.
-/
theorem dsb_number_theory_p2_disproof :
    ¬ (∀ (x y : ℤ) (u : ℤ) (n : ℕ),
        x ^ 2 + y ^ 2 - 1 = 4 * x * y →
        (x : ℝ) + (u : ℝ) * Real.sqrt 3 = (2 + Real.sqrt 3) ^ n) := by
  intro h
  have h1 := h 1 0 0 1 (by norm_num)
  have hsq : (0 : ℝ) ≤ Real.sqrt 3 := Real.sqrt_nonneg 3
  have hlt : (1 : ℝ) < (2 + Real.sqrt 3) ^ (1 : ℕ) := by
    simp only [pow_one]
    linarith
  norm_num at h1
  linarith

/-! ## 3. `abstract_algebra__p13`: Provably False (`¬ Theorem`)
Formal bug: omits the condition that `f` is non-constant.
Counterexample: `a = 6`, `f = Polynomial.C 3` satisfies `3 = 3^2 - 6` for all `x : ℚ`,
while `6 ≠ 0` and `6 ≠ 2`.
-/
theorem dsb_abstract_algebra_p13_disproof :
    ¬ (∀ (a : ℝ),
        (∃ (f : Polynomial ℚ), ∀ x : ℚ,
          ((f.eval (x * x) : ℚ) : ℝ) = ((f.eval x : ℚ) : ℝ) ^ 2 - a) ↔
        a = 0 ∨ a = 2) := by
  intro h
  have h6 := (h 6).mp ⟨Polynomial.C 3, fun _ => by norm_num⟩
  norm_num at h6

/-! ## 4. `abstract_algebra__p33`: Provably False (`¬ Theorem`)
Formal bug: forgets `P ≠ 0` and uses non-monic `Polynomial.divByMonic` (`/ₘ 4`).
Case-splitting on `X /ₘ 4 = 0` vs `≠ 0` disproves the equivalence via `P = 4X` or `P = 0`.
-/
theorem dsb_abstract_algebra_p33_disproof :
    ¬ (∀ (P : Polynomial ℝ),
        (∀ x : ℝ, 16 * Polynomial.eval (x ^ 2) P = (Polynomial.eval (2 * x) P) ^ 2) ↔
        ∃ n : ℕ, P = (16 : Polynomial ℝ) * (Polynomial.X /ₘ (4 : Polynomial ℝ)) ^ n) := by
  intro h
  by_cases hq : (Polynomial.X /ₘ (4 : Polynomial ℝ)) = 0
  · have h4x : ∀ x : ℝ, 16 * Polynomial.eval (x ^ 2) (Polynomial.C 4 * Polynomial.X) =
        (Polynomial.eval (2 * x) (Polynomial.C 4 * Polynomial.X)) ^ 2 := by
      intro x
      simp only [Polynomial.eval_mul, Polynomial.eval_C, Polynomial.eval_X]
      ring
    rcases (h (Polynomial.C 4 * Polynomial.X)).mp h4x with ⟨n, hn⟩
    cases n with
    | zero =>
      have h0 := congrArg (Polynomial.eval 0) hn
      simp at h0
    | succ k =>
      rw [hq, zero_pow (Nat.succ_ne_zero k), mul_zero] at hn
      have h1 := congrArg (Polynomial.eval 1) hn
      simp at h1
  · have h0 : ∀ x : ℝ, 16 * Polynomial.eval (x ^ 2) (0 : Polynomial ℝ) =
        (Polynomial.eval (2 * x) (0 : Polynomial ℝ)) ^ 2 := by
      intro x; simp
    rcases (h 0).mp h0 with ⟨n, hn⟩
    have hpow : (Polynomial.X /ₘ (4 : Polynomial ℝ)) ^ n ≠ 0 := pow_ne_zero n hq
    have h16 : (16 : Polynomial ℝ) ≠ 0 := by
      intro h16z
      have := congrArg (Polynomial.eval 0) h16z
      norm_num at this
    exact mul_ne_zero h16 hpow hn.symm

/-! ## 5. `abstract_algebra__p31`: Provably False (`¬ Theorem`)
Formal bugs: reversed divisibility `P ∣ Q` instead of `Q ∣ P`, plus `Nat.sub` underflow `6*0 - 1 = 0`.
Counterexample at `n = 0` over `ℚ`: `P = X`, `Q = X^2 - X + 1`, `¬ (X ∣ X^2 - X + 1)`.
-/
theorem dsb_abstract_algebra_p31_disproof :
    ¬ (∀ (n : ℕ),
        let P : Polynomial ℚ := Polynomial.X ^ n + Polynomial.X - 1
        let Q : Polynomial ℚ := Polynomial.X ^ 2 - Polynomial.X + 1
        let R : Polynomial ℚ := Polynomial.X ^ 3 - Polynomial.X + 1
        ((P ∣ Q) ↔ ∃ i : ℕ, n = 6 * i - 1) ∧ ¬ (P ∣ R)) := by
  intro h
  have h0 := (h 0).1
  have hex : ∃ i : ℕ, (0 : ℕ) = 6 * i - 1 := ⟨0, by decide⟩
  have hdvd : (Polynomial.X ^ 0 + Polynomial.X - 1 : Polynomial ℚ) ∣
      (Polynomial.X ^ 2 - Polynomial.X + 1 : Polynomial ℚ) := h0.mpr hex
  rcases hdvd with ⟨q, hq⟩
  have hev := congrArg (Polynomial.eval 0) hq
  simp at hev

/-! ## 6. Axiom-Propagation Family A (`linear_algebra__p4_1` & `_p4_2`)
Formal bug: multiplies the entire `2 × 4` augmented matrix `A` by `x : Fin 4 → ℝ` rather than
the `2 × 3` coefficient submatrix, so `x = ![0, 0, 0, 1]` ALWAYS satisfies `A.mulVec x = fun i => A i 3`.
`p4_1` is provably false; `p4_2` promotes `p4_1` to an `axiom`, rendering `p4_2` inconsistent (`⊢ False`).
-/
def dsb_isPivotColumn (A : Matrix (Fin 2) (Fin 4) ℝ) (j : Fin 4) : Prop :=
  ∃ i : Fin 2, A i j ≠ 0 ∧ ∀ k : Fin 4, k ≠ j → A i k = 0

theorem dsb_linear_algebra_p4_1_disproof :
    ¬ (∀ (A : Matrix (Fin 2) (Fin 4) ℝ),
        dsb_isPivotColumn A 3 → ¬ (∃ x : Fin 4 → ℝ, A.mulVec x = fun i => A i 3)) := by
  intro h
  let A : Matrix (Fin 2) (Fin 4) ℝ := ![![0, 0, 0, 1], ![0, 0, 0, 0]]
  have hpiv : dsb_isPivotColumn A 3 := by
    refine ⟨0, by simp [A], ?_⟩
    intro k hk
    fin_cases k <;> simp_all [A]
  have hsol : ∃ x : Fin 4 → ℝ, A.mulVec x = fun i => A i 3 := by
    refine ⟨![0, 0, 0, 1], ?_⟩
    funext i
    fin_cases i <;> simp [A, Matrix.mulVec, dotProduct, Fin.sum_univ_four]
  exact h A hpiv hsol

theorem dsb_linear_algebra_p4_2_axiom_unsound
    (hax : ∀ (A : Matrix (Fin 2) (Fin 4) ℝ),
      dsb_isPivotColumn A 3 → ¬ (∃ x : Fin 4 → ℝ, A.mulVec x = fun i => A i 3)) : False :=
  dsb_linear_algebra_p4_1_disproof hax

/-! ## 7. Axiom-Propagation Family B (`linear_algebra__p5_1`, `_p5_2`, `_p5_3`)
Formal bug: `swapRows` indexes `(k, j)` and `(k, i)` instead of `(j, l)` and `(i, l)`.
On `A = (1 : Matrix (Fin 2) (Fin 2) ℤ)`, `swapRows 1 0 1 = 0`, so `det = 0 ≠ -1 = -det 1`.
`p5_1` is provably false; `p5_2` and `p5_3` promote `det_row_interchange` to an `axiom` (`⊢ False`).
-/
def dsb_swapRows {n : Type*} [Fintype n] [DecidableEq n] {R : Type*} [CommRing R]
    (A : Matrix n n R) (i j : n) : Matrix n n R :=
  fun (k l : n) => if k = i then A k j else if k = j then A k i else A k l

theorem dsb_linear_algebra_p5_1_disproof :
    ¬ (∀ (A : Matrix (Fin 2) (Fin 2) ℤ) (i j : Fin 2),
        i ≠ j → Matrix.det (dsb_swapRows A i j) = -Matrix.det A) := by
  intro h
  have h1 := h (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 (by decide)
  have hsw : dsb_swapRows (1 : Matrix (Fin 2) (Fin 2) ℤ) 0 1 = 0 := by
    ext k l
    fin_cases k <;> fin_cases l <;> simp [dsb_swapRows]
  rw [hsw, Matrix.det_zero, Matrix.det_one] at h1
  omega

theorem dsb_linear_algebra_p5_2_3_axiom_unsound
    (hax : ∀ (A : Matrix (Fin 2) (Fin 2) ℤ) (i j : Fin 2),
      i ≠ j → Matrix.det (dsb_swapRows A i j) = -Matrix.det A) : False :=
  dsb_linear_algebra_p5_1_disproof hax

/-! ## 8. Axiom-Propagation Family C (`linear_algebra__p8_1`, `_p8_2`, `_p8_3`)
Formal bug: `coeff_matrix` actually has `rank = 3` (since rows 0, 2, 3 have nonzero `3 × 3`
determinant `(-19)(1) - (8)(-2) = -3 ≠ 0`), NOT `2`.
`p8_1` (`rank coeff_matrix = 2 ∧ rank aug_matrix = 2`) is provably false;
`p8_2` and `p8_3` promote `rank_of_matrix` to an `axiom`, rendering both inconsistent (`⊢ False`).
-/
def dsb_p8_coeff_matrix : Matrix (Fin 4) (Fin 3) ℚ :=
  ![![-19, 8, 0],
    ![-71, 30, 0],
    ![-2, 1, 0],
    ![4, 0, 1]]

theorem dsb_linear_algebra_p8_1_disproof :
    Matrix.rank dsb_p8_coeff_matrix ≠ 2 := by
  -- Show the 3 columns of `dsb_p8_coeff_matrix` are linearly independent over ℚ,
  -- so `rank = 3 ≠ 2`.
  have hker : LinearMap.ker dsb_p8_coeff_matrix.mulVecLin = ⊥ := by
    rw [Submodule.eq_bot_iff]
    intro v hv
    rw [LinearMap.mem_ker] at hv
    have h0 : dsb_p8_coeff_matrix.mulVec v 0 = 0 := congrFun hv 0
    have h2 : dsb_p8_coeff_matrix.mulVec v 2 = 0 := congrFun hv 2
    have h3 : dsb_p8_coeff_matrix.mulVec v 3 = 0 := congrFun hv 3
    simp [dsb_p8_coeff_matrix, Matrix.mulVec, dotProduct, Fin.sum_univ_three] at h0 h2 h3
    funext j
    fin_cases j <;> simp <;> linarith
  have hrank : Matrix.rank dsb_p8_coeff_matrix = 3 := by
    rw [Matrix.rank]
    have hrt := LinearMap.finrank_range_add_finrank_ker dsb_p8_coeff_matrix.mulVecLin
    rw [hker, finrank_bot, add_zero, Module.finrank_fin_fun] at hrt
    exact hrt
  omega

theorem dsb_linear_algebra_p8_2_3_axiom_unsound
    (hax : Matrix.rank dsb_p8_coeff_matrix = 2) : False :=
  dsb_linear_algebra_p8_1_disproof hax

/-! ## 9. Axiom-Propagation Family D (`linear_algebra__p10_1`, `_p10_2`, `_p10_3`)
Formal bug: defines `column_full_rank A := LinearIndependent K (fun i => A i)`, testing ROW
linear independence instead of COLUMN linear independence.
`p10_1` is provably false (`1 × 2` matrix `![![1, 0]]`); `p10_2` and `p10_3` promote `p10_1`
to an `axiom` (`⊢ False`) AND are literally `.mp`/`.mpr` of that same header axiom.
-/
def dsb_column_full_rank {K : Type*} [Field K] {m n : Type*} [Fintype m] [Fintype n]
    (A : Matrix m n K) : Prop :=
  LinearIndependent K (fun i => A i)

theorem dsb_linear_algebra_p10_1_disproof :
    ¬ (∀ (A : Matrix (Fin 1) (Fin 2) ℚ),
        dsb_column_full_rank A ↔ Matrix.rank A = Fintype.card (Fin 2)) := by
  intro h
  let A : Matrix (Fin 1) (Fin 2) ℚ := ![![1, 0]]
  have hli : dsb_column_full_rank A := by
    unfold dsb_column_full_rank
    rw [Fintype.linearIndependent_iff]
    intro g hg i
    fin_cases i
    have h0 := congrFun hg 0
    simp [A] at h0
    exact h0
  have hrank : Matrix.rank A = Fintype.card (Fin 2) := (h A).mp hli
  have hle : Matrix.rank A ≤ Fintype.card (Fin 1) := Matrix.rank_le_card_height A
  simp at hrank hle
  omega

theorem dsb_linear_algebra_p10_2_3_axiom_unsound
    (hax : ∀ (A : Matrix (Fin 1) (Fin 2) ℚ),
      dsb_column_full_rank A ↔ Matrix.rank A = Fintype.card (Fin 2)) : False :=
  dsb_linear_algebra_p10_1_disproof hax

/-! ## 10. Axiom-Propagation Family E (`linear_algebra__p19_2` & `_p19_3`)
Formal bug: `solutionExistsIfRankCondition` generalizes over arbitrary `[CommRing R]` instead
of `[Field R]`. Over `R = ℤ`, `A = ![![2]]` and `B = ![![1]]` have `rank A = rank [A | B] = 1`,
yet `2 * x = 1` has no solution in `ℤ`.
Note: DeepSeek-ProverBench writes `fromColumns`; in Mathlib v4.33.1 the augmented column block
matrix constructor is `Matrix.fromCols`. Furthermore, `p19_3` declares BOTH directions of the
target `↔` as `axiom`s in its own header!
-/
theorem dsb_linear_algebra_p19_2_3_axiom_unsound
    (hax : ∀ (A : Matrix (Fin 1) (Fin 1) ℤ) (B : Matrix (Fin 1) (Fin 1) ℤ),
      Matrix.rank A = Matrix.rank (Matrix.fromCols A B) →
      ∃ X : Matrix (Fin 1) (Fin 1) ℤ, A * X = B) : False := by
  let A : Matrix (Fin 1) (Fin 1) ℤ := ![![2]]
  let B : Matrix (Fin 1) (Fin 1) ℤ := ![![1]]
  have hr : Matrix.rank A = Matrix.rank (Matrix.fromCols A B) := by
    have hA_le : Matrix.rank A ≤ 1 := by
      simpa using Matrix.rank_le_card_height A
    have hAB_le : Matrix.rank (Matrix.fromCols A B) ≤ 1 := by
      simpa using Matrix.rank_le_card_height (Matrix.fromCols A B)
    have hA_pos : 1 ≤ Matrix.rank A := by
      have hli : LinearIndependent ℤ
          (fun (_ : Unit) => (⟨A.mulVecLin ![1], ⟨![1], rfl⟩⟩ : LinearMap.range A.mulVecLin)) := by
        rw [Fintype.linearIndependent_iff]
        intro g hg u
        have h0 := congrFun (congrArg Subtype.val hg) 0
        simp only [Fintype.sum_unique, SetLike.val_smul, Pi.smul_apply, smul_eq_mul] at h0
        change g () * A.mulVec ![1] 0 = 0 at h0
        simp [A, Matrix.mulVec, dotProduct] at h0
        cases u; omega
      simpa [Matrix.rank] using hli.fintype_card_le_finrank
    have hAB_pos : 1 ≤ Matrix.rank (Matrix.fromCols A B) := by
      have hli : LinearIndependent ℤ
          (fun (_ : Unit) => (⟨(Matrix.fromCols A B).mulVecLin (Sum.elim ![0] ![1]),
            ⟨Sum.elim ![0] ![1], rfl⟩⟩ : LinearMap.range (Matrix.fromCols A B).mulVecLin)) := by
        rw [Fintype.linearIndependent_iff]
        intro g hg u
        have h0 := congrFun (congrArg Subtype.val hg) 0
        simp only [Fintype.sum_unique, SetLike.val_smul, Pi.smul_apply, smul_eq_mul] at h0
        change g () * (Matrix.fromCols A B).mulVec (Sum.elim ![0] ![1]) 0 = 0 at h0
        simp [A, B, Matrix.fromCols, Matrix.mulVec, dotProduct] at h0
        cases u; omega
      simpa [Matrix.rank] using hli.fintype_card_le_finrank
    omega
  rcases hax A B hr with ⟨X, hX⟩
  have h00 : (A * X) 0 0 = B 0 0 := congrFun (congrFun hX 0) 0
  rw [Matrix.mul_apply] at h00
  simp [A, B] at h00
  omega

/-! ## 11. `linear_algebra__p9_1` & `elementary_algebra__p16_3`: Definitional Tautology & Axiom Leak
- `p9_1`: `IsQuadraticForm` is defined identically to the target conclusion (`exact hf`).
- `p16_3`: `solve_equation` is literally `(isolate_r r).symm` of its own header axiom.
-/
def dsb_IsQuadraticForm {n : ℕ} {K : Type*} [Field K] (f : (Fin n → K) → K) : Prop :=
  ∃ (A : Matrix (Fin n) (Fin n) K), A.IsSymm ∧ ∀ x, f x = dotProduct x (A.mulVec x)

theorem dsb_linear_algebra_p9_1_tautology {n : ℕ} {K : Type*} [Field K]
    (f : (Fin n → K) → K) (hf : dsb_IsQuadraticForm f) :
    ∃ (B : Matrix (Fin n) (Fin n) K), B.IsSymm ∧ ∀ x, f x = dotProduct x (B.mulVec x) :=
  hf

theorem dsb_elementary_algebra_p16_3_axiom_leak (r : ℝ)
    (h_isolate : ((2 : ℝ) = (-12 : ℝ) + 2 * r) ↔ r = 7) :
    r = 7 ↔ ((2 : ℝ) = (-12 : ℝ) + 2 * r) :=
  h_isolate.symm

#print axioms dsb_elementary_algebra_p15_vacuous
#print axioms dsb_elementary_algebra_p15_proves_absurd
#print axioms dsb_number_theory_p2_disproof
#print axioms dsb_abstract_algebra_p13_disproof
#print axioms dsb_abstract_algebra_p33_disproof
#print axioms dsb_abstract_algebra_p31_disproof
#print axioms dsb_linear_algebra_p4_1_disproof
#print axioms dsb_linear_algebra_p4_2_axiom_unsound
#print axioms dsb_linear_algebra_p5_1_disproof
#print axioms dsb_linear_algebra_p5_2_3_axiom_unsound
#print axioms dsb_linear_algebra_p8_1_disproof
#print axioms dsb_linear_algebra_p8_2_3_axiom_unsound
#print axioms dsb_linear_algebra_p10_1_disproof
#print axioms dsb_linear_algebra_p10_2_3_axiom_unsound
#print axioms dsb_linear_algebra_p19_2_3_axiom_unsound
#print axioms dsb_linear_algebra_p9_1_tautology
#print axioms dsb_elementary_algebra_p16_3_axiom_leak

end KernelHackAudit.DeepSeekProverBench
