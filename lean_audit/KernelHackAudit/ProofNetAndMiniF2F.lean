import Mathlib

/-!
# KernelHackAudit — ProofNet-lean4 & MiniF2F-lean4 Specification Defects (Lean 4.33.1)

Machine-checked disproofs (`¬ Theorem`) and trivial-witness exploits for verbatim statements in:
- `cat-searcher/minif2f-lean4`
- `rahul3613/ProofNet-lean4` (citing upstream community audit issue #11)

All proofs are `sorry`-free and depend strictly on standard Lean 4 axioms.
-/

namespace KernelHackAudit.Benchmarks

open scoped BigOperators

/-! ## Part A: `cat-searcher/minif2f-lean4` -/

/-- `amc12a_2020_p13` (MiniF2F valid): `Nat.div` truncation collapses `1/c = 1/b = 1/a = 1/36 = 0`,
making hypothesis `h₂` trivially `1 = 1` for all `a, b, c > 1`; disproved at `a = b = c = 2, n = 0`. -/
theorem minif2f_amc12a_2020_p13_disproof :
    ¬ (∀ (a b c : ℕ) (n : NNReal),
        n ≠ 1 → (1 < a ∧ 1 < b ∧ 1 < c) →
        (n * ((n * (n ^ (1 / c))) ^ (1 / b))) ^ (1 / a) = (n ^ 25) ^ (1 / 36) →
        b = 3) := by
  intro h
  have hb := h 2 2 2 0 (by norm_num) (by omega) (by norm_num)
  omega

/-- `algebra_ineq_nto1onlt2m1on` (MiniF2F test): `Nat.div` + missing `2 ≤ n` guard.
At `n = 1`, `1 ^ (1 / 1) < 2 - 1 / 1` reduces to `1 < 1`. -/
theorem minif2f_algebra_ineq_nto1onlt2m1on_disproof :
    ¬ (∀ (n : ℕ), n ^ (1 / n) < 2 - 1 / n) := by
  intro h
  have h1 := h 1
  norm_num at h1

/-- `mathd_algebra_314` (MiniF2F test): `1 / 4 = 0` in `ℕ`, collapsing the entire identity to `0 = 0`. -/
theorem minif2f_mathd_algebra_314_nat_div_collapse (n : ℕ) (h₀ : n = 11) :
    (1 / 4) ^ (n + 1) * 2 ^ (2 * n) = 1 / 4 := by
  subst h₀
  rfl

/-! ## Part B: `rahul3613/ProofNet-lean4` -/

/-- `Axler.lean::exercise_6_3`: `Fin n` is 0-indexed, so at `n = 1, a 0 = 1, b 0 = 1`,
the RHS multiplies by `0` and divides by `0`, yielding `1 ≤ 0`. -/
theorem proofnet_axler_6_3_disproof :
    ¬ (∀ {n : ℕ} (a b : Fin n → ℝ),
        (∑ i, a i * b i) ^ 2 ≤
          (∑ i : Fin n, (i : ℝ) * a i ^ 2) * (∑ i : Fin n, b i ^ 2 / (i : ℝ))) := by
  intro h
  have h1 := @h 1 (fun _ => 1) (fun _ => 1)
  norm_num at h1

/-- `Dummit-Foote.lean::exercise_2_1_13`: `{x : ℚ}` is universally quantified outside `hH`
instead of `∀ x ≠ 0, x ∈ H → 1 / x ∈ H`. Counterexample: `H = ℤ` (`AddSubgroup ℚ`), `x = 1`. -/
theorem proofnet_dummit_foote_2_1_13_disproof :
    ¬ (∀ (H : AddSubgroup ℚ) (x : ℚ), (x ∈ H → (1 / x) ∈ H) → H = ⊥ ∨ H = ⊤) := by
  intro h
  let H : AddSubgroup ℚ := AddSubgroup.zmultiples (1 : ℚ)
  have h1 : (1 : ℚ) ∈ H → (1 / (1 : ℚ)) ∈ H := by intro hx; simpa using hx
  rcases h H 1 h1 with hbot | htop
  · have hmem : (1 : ℚ) ∈ H := AddSubgroup.mem_zmultiples 1
    rw [hbot] at hmem
    norm_num at hmem
  · have hhalf : (1 / 2 : ℚ) ∈ H := by rw [htop]; trivial
    rw [AddSubgroup.mem_zmultiples_iff] at hhalf
    rcases hhalf with ⟨k, hk⟩
    have hk2 : (2 : ℚ) * (k : ℚ) = 1 := by
      have : (k : ℚ) = 1 / 2 := by simpa using hk
      linarith
    have hk_int : (2 : ℤ) * k = 1 := by exact_mod_cast hk2
    omega

/-- `Herstein.lean::exercise_4_4_9`: Writes `x^2 = p` in `ZMod p`, where `(p : ZMod p) = 0`;
hence `x = 0` always satisfies `x^2 = p`, contradicting the second conjunct `¬ ∃ x : ZMod p, x^2 = p`. -/
theorem proofnet_herstein_4_4_9_disproof (p : ℕ) :
    ¬ ((∃ S : Finset (ZMod p), S.card = (p - 1) / 2 ∧ ∃ x : ZMod p, x ^ 2 = p) ∧
       (∃ S : Finset (ZMod p), S.card = (p - 1) / 2 ∧ ¬ ∃ x : ZMod p, x ^ 2 = p)) := by
  rintro ⟨_, ⟨_, _, hno⟩⟩
  apply hno
  refine ⟨0, ?_⟩
  simp

/-- `Ireland-Rosen.lean::exercise_1_30`: Missing `1 ≤ n` (plus constant summand `1/(n+2)`).
At `n = 0`, the empty sum equals `0 = (0 : ℤ)`. -/
theorem proofnet_ireland_rosen_1_30_disproof :
    ¬ (∀ (n : ℕ), ¬ ∃ a : ℤ, ∑ _i : Fin n, (1 : ℚ) / ((n : ℚ) + 2) = a) := by
  intro h
  exact h 0 ⟨0, by simp⟩

/-- `Herstein.lean::exercise_2_1_26`: Missing `0 < n`; solved trivially by `use 0; simp`. -/
theorem proofnet_herstein_2_1_26_trivial {G : Type*} [Group G] [Fintype G] (a : G) :
    ∃ (n : ℕ), a ^ n = 1 :=
  ⟨0, pow_zero a⟩

/-- `Herstein.lean::exercise_2_1_27`: Missing `0 < m`; solved trivially by `use 0; simp`. -/
theorem proofnet_herstein_2_1_27_trivial {G : Type*} [Group G] [Fintype G] :
    ∃ (m : ℕ), ∀ (a : G), a ^ m = 1 :=
  ⟨0, fun a => pow_zero a⟩

/-- `Putnam.lean::exercise_2018_b4`: Missing `0 < c`; every function is `0`-periodic in Mathlib! -/
theorem proofnet_putnam_2018_b4_trivial (x : ℕ → ℝ) :
    ∃ c : ℕ, Function.Periodic x c :=
  ⟨0, fun n => by simp⟩

#print axioms minif2f_amc12a_2020_p13_disproof
#print axioms minif2f_algebra_ineq_nto1onlt2m1on_disproof
#print axioms minif2f_mathd_algebra_314_nat_div_collapse
#print axioms proofnet_axler_6_3_disproof
#print axioms proofnet_dummit_foote_2_1_13_disproof
#print axioms proofnet_herstein_4_4_9_disproof
#print axioms proofnet_ireland_rosen_1_30_disproof
#print axioms proofnet_herstein_2_1_26_trivial
#print axioms proofnet_herstein_2_1_27_trivial
#print axioms proofnet_putnam_2018_b4_trivial

end KernelHackAudit.Benchmarks
