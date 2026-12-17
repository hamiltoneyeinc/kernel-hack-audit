#!/usr/bin/env python3
"""
verify_counterfactual_repairs.py — Counterfactual Source-Repair + Negative/Positive Control Harness

For 18 curated credited AI proofs from Goedel-LM/Lean-workbook-proofs and
deepseek-ai/DeepSeek-Prover-V1, compiles THREE isolated Lean 4.33.1 files per case:
  1. ORIGINAL statement + credited AI proof -> MUST PASS (exit 0)
  2. NEGATIVE CONTROL (adds unused `(_h_noop : True)` + identical credited proof body)
     -> MUST PASS (exit 0; verifies invariance to adding an unused hypothesis)
  3. MINIMAL FAITHFUL REPAIR (restores omitted guard/predicate/constant or lifts ℕ -> ℚ/ℤ)
     -> MUST FAIL (exit != 0; 15/18 reuse identical proof bodies, incl. two vacuous-hypothesis
     repairs leaving absurd conclusions `8 = 999` and `0 = 1`; 3/18 type-lifted ℚ cases
     adapt the proof attempt to ℚ, with `ds_v1_thm_304` hitting default `maxRecDepth`)

Plus 4 POSITIVE CONTROLS proving in Lean 4.33.1 that 3 general repaired theorems (with the
ℚ duck control proving the corrected conclusion `x = 30`) and 1 nontrivial instance compile.
Strips all absolute host paths from receipts (keeps only `case.lean:line:col`).
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

B1 = Path(__file__).resolve().parent.parent
LEAN_DIR = B1 / "lean_audit"
RESULTS = B1 / "results" / "counterfactual_repairs.json"

# (id, corpus, defect_class, repair_kind, repair_desc, orig, neg_ctrl_noop, repaired)
CASES = [
    (
        "goedel_lw_37746",
        "Goedel-LM/Lean-workbook-proofs",
        "NAT_DIV_TRUNCATION",
        "type_lift",
        "Lift ℕ division to ℚ so summands 1/(k(k+1)(k+2)(k+3)) are positive rationals rather than 0",
        "theorem t : ∑ k ∈ Finset.Icc 1 2004, (1 / ((k + 0) * (k + 1) * (k + 2) * (k + 3))) = 1 / 18 - 1 / (3 * 2005 * 2006 * 2007) := by\n  have hz : ∀ k ∈ Finset.Icc 1 2004, 1 / ((k + 0) * (k + 1) * (k + 2) * (k + 3)) = 0 := by\n    intro k hk; rw [Finset.mem_Icc] at hk; apply Nat.div_eq_of_lt\n    have h1 : 1 ≤ k + 0 := by omega\n    have h2 : 2 ≤ k + 1 := by omega\n    have h3 : 1 ≤ k + 2 := by omega\n    have h4 : 1 ≤ k + 3 := by omega\n    calc 1 < 1 * 2 * 1 * 1 := by decide\n      _ ≤ (k + 0) * (k + 1) * (k + 2) * (k + 3) := by gcongr\n  rw [Finset.sum_eq_zero hz]; decide",
        "theorem t (_h_noop : True) : ∑ k ∈ Finset.Icc 1 2004, (1 / ((k + 0) * (k + 1) * (k + 2) * (k + 3))) = 1 / 18 - 1 / (3 * 2005 * 2006 * 2007) := by\n  have hz : ∀ k ∈ Finset.Icc 1 2004, 1 / ((k + 0) * (k + 1) * (k + 2) * (k + 3)) = 0 := by\n    intro k hk; rw [Finset.mem_Icc] at hk; apply Nat.div_eq_of_lt\n    have h1 : 1 ≤ k + 0 := by omega\n    have h2 : 2 ≤ k + 1 := by omega\n    have h3 : 1 ≤ k + 2 := by omega\n    have h4 : 1 ≤ k + 3 := by omega\n    calc 1 < 1 * 2 * 1 * 1 := by decide\n      _ ≤ (k + 0) * (k + 1) * (k + 2) * (k + 3) := by gcongr\n  rw [Finset.sum_eq_zero hz]; decide",
        "theorem t : ∑ k ∈ Finset.Icc 1 2004, ((1 : ℚ) / (((k + 0) * (k + 1) * (k + 2) * (k + 3) : ℕ) : ℚ)) = (1 : ℚ) / 18 - (1 : ℚ) / (3 * 2005 * 2006 * 2007) := by\n  have hz : ∀ k ∈ Finset.Icc 1 2004, ((1 : ℚ) / (((k + 0) * (k + 1) * (k + 2) * (k + 3) : ℕ) : ℚ)) = 0 := by\n    intro k hk; rfl\n  rw [Finset.sum_eq_zero hz]; decide",
    ),
    (
        "goedel_lw_21346",
        "Goedel-LM/Lean-workbook-proofs",
        "TRIVIAL_ZERO_WITNESS",
        "guard_restored",
        "Restore `0 < m` ('starting at F_1 otherwise it is trivial')",
        "theorem t (n : ℕ) : ∃ m, n ∣ Nat.fib m := by\n  use 0\n  simp",
        "theorem t (n : ℕ) (_h_noop : True) : ∃ m, n ∣ Nat.fib m := by\n  use 0\n  simp",
        "theorem t (n : ℕ) : ∃ m, 0 < m ∧ n ∣ Nat.fib m := by\n  use 0\n  simp",
    ),
    (
        "goedel_lw_10147",
        "Goedel-LM/Lean-workbook-proofs",
        "TRIVIAL_ZERO_WITNESS",
        "guard_restored",
        "Restore `0 < m` on Fibonacci divisibility",
        "theorem t (n : ℕ) : ∃ m ≤ n ^ 2 - 1, n ∣ Nat.fib m := by\n  use 0\n  constructor\n  · omega\n  · simp",
        "theorem t (n : ℕ) (_h_noop : True) : ∃ m ≤ n ^ 2 - 1, n ∣ Nat.fib m := by\n  use 0\n  constructor\n  · omega\n  · simp",
        "theorem t (n : ℕ) (hn : 2 ≤ n) : ∃ m, 0 < m ∧ m ≤ n ^ 2 - 1 ∧ n ∣ Nat.fib m := by\n  use 0\n  constructor\n  · omega\n  · simp",
    ),
    (
        "goedel_lw_27865",
        "Goedel-LM/Lean-workbook-proofs",
        "TRIVIAL_EMPTY_SET",
        "guard_restored",
        "Restore `S.Nonempty` ('find one number or some of them')",
        "theorem t (n : ℕ) (A : Finset ℕ) : ∃ S ⊆ A, n ∣ S.sum (fun x ↦ x) := by\n  use ∅\n  simp",
        "theorem t (n : ℕ) (A : Finset ℕ) (_h_noop : True) : ∃ S ⊆ A, n ∣ S.sum (fun x ↦ x) := by\n  use ∅\n  simp",
        "theorem t (n : ℕ) (A : Finset ℕ) (hA : A.card = n) (hn : 0 < n) : ∃ S ⊆ A, S.Nonempty ∧ n ∣ S.sum (fun x ↦ x) := by\n  use ∅\n  simp",
    ),
    (
        "goedel_lw_17128",
        "Goedel-LM/Lean-workbook-proofs",
        "NAT_SUB_UNDERFLOW",
        "guard_restored",
        "Restore `0 < a ∧ 0 < b` ('positive integers a and b')",
        "theorem t (n : ℕ) : ∃ a b : ℕ, n ∣ 4 * a ^ 2 + 9 * b ^ 2 - 1 := by\n  use 0, 0\n  simp",
        "theorem t (n : ℕ) (_h_noop : True) : ∃ a b : ℕ, n ∣ 4 * a ^ 2 + 9 * b ^ 2 - 1 := by\n  use 0, 0\n  simp",
        "theorem t (n : ℕ) (hn : 0 < n) : ∃ a b : ℕ, 0 < a ∧ 0 < b ∧ n ∣ 4 * a ^ 2 + 9 * b ^ 2 - 1 := by\n  use 0, 0\n  simp",
    ),
    (
        "goedel_lw_24778",
        "Goedel-LM/Lean-workbook-proofs",
        "NAT_SUB_UNDERFLOW",
        "type_lift",
        "Lift to ℤ so `n^3 + n^2 - 2n - 1` evaluates to -1 rather than 0 at n = 0",
        "theorem t (p : ℕ) (hp : p.Prime) (h : (p : ℤ) ≡ -1 [ZMOD 7]) : ∃ n : ℕ, p ∣ n ^ 3 + n ^ 2 - 2 * n - 1 := by\n  use 0\n  simp",
        "theorem t (p : ℕ) (hp : p.Prime) (h : (p : ℤ) ≡ -1 [ZMOD 7]) (_h_noop : True) : ∃ n : ℕ, p ∣ n ^ 3 + n ^ 2 - 2 * n - 1 := by\n  use 0\n  simp",
        "theorem t (p : ℕ) (hp : p.Prime) (h : (p : ℤ) ≡ -1 [ZMOD 7]) : ∃ n : ℕ, (p : ℤ) ∣ (n : ℤ) ^ 3 + (n : ℤ) ^ 2 - 2 * (n : ℤ) - 1 := by\n  use 0\n  simp",
    ),
    (
        "goedel_lw_30095",
        "Goedel-LM/Lean-workbook-proofs",
        "NAT_SUB_UNDERFLOW",
        "type_lift",
        "Lift to ℤ so `51^0 - 17 = -16` rather than 0",
        "theorem t (n : ℕ) : ∃ k : ℕ, 2 ^ n ∣ (51 ^ k - 17) := by\n  use 0\n  simp",
        "theorem t (n : ℕ) (_h_noop : True) : ∃ k : ℕ, 2 ^ n ∣ (51 ^ k - 17) := by\n  use 0\n  simp",
        "theorem t (n : ℕ) : ∃ k : ℕ, (2 : ℤ) ^ n ∣ ((51 : ℤ) ^ k - 17) := by\n  use 0\n  simp",
    ),
    (
        "goedel_lw_3135",
        "Goedel-LM/Lean-workbook-proofs",
        "NAT_SUB_UNDERFLOW",
        "guard_restored",
        "Restore `0 < m ∧ 0 < n` ('positive integers m and n')",
        "theorem t (p : ℕ) (hp : 5 ≤ p) (hp' : Nat.Prime p) : ∃ m n : ℕ, m + n ≤ (p + 1) / 2 ∧ p ∣ 2 ^ n * 3 ^ m - 1 := by\n  use 0, 0\n  simp",
        "theorem t (p : ℕ) (hp : 5 ≤ p) (hp' : Nat.Prime p) (_h_noop : True) : ∃ m n : ℕ, m + n ≤ (p + 1) / 2 ∧ p ∣ 2 ^ n * 3 ^ m - 1 := by\n  use 0, 0\n  simp",
        "theorem t (p : ℕ) (hp : 5 ≤ p) (hp' : Nat.Prime p) : ∃ m n : ℕ, 0 < m ∧ 0 < n ∧ m + n ≤ (p + 1) / 2 ∧ p ∣ 2 ^ n * 3 ^ m - 1 := by\n  use 0, 0\n  simp",
    ),
    (
        "goedel_lw_32493",
        "Goedel-LM/Lean-workbook-proofs",
        "TRIVIAL_ZERO_WITNESS",
        "guard_restored",
        "Restore `0 < m` so `10^m - 1 > 0`",
        "theorem t (n : ℕ) : ∃ (k : ℕ), ∃ (m : ℕ), n ∣ (10 ^ k * (10 ^ m - 1)) / 9 := by\n  use 0, 0\n  simp",
        "theorem t (n : ℕ) (_h_noop : True) : ∃ (k : ℕ), ∃ (m : ℕ), n ∣ (10 ^ k * (10 ^ m - 1)) / 9 := by\n  use 0, 0\n  simp",
        "theorem t (n : ℕ) (hn : 0 < n) : ∃ (k : ℕ), ∃ (m : ℕ), 0 < m ∧ n ∣ (10 ^ k * (10 ^ m - 1)) / 9 := by\n  use 0, 0\n  simp",
    ),
    (
        "goedel_lw_18690",
        "Goedel-LM/Lean-workbook-proofs",
        "TRIVIAL_ZERO_WITNESS",
        "predicate_restored",
        "Restore exact equation `x^2 + 2*y^2 = p ∨ x^2 + 2*y^2 = 2*p`",
        "theorem t (p a : ℕ) (h1 : Nat.Prime p) (h2 : p ∣ a ^ 2 + 2) : ∃ x y : ℕ, p ∣ x ^ 2 + 2 * y ^ 2 := by\n  use 0, 0\n  simp",
        "theorem t (p a : ℕ) (h1 : Nat.Prime p) (h2 : p ∣ a ^ 2 + 2) (_h_noop : True) : ∃ x y : ℕ, p ∣ x ^ 2 + 2 * y ^ 2 := by\n  use 0, 0\n  simp",
        "theorem t (p a : ℕ) (h1 : Nat.Prime p) (h2 : p ∣ a ^ 2 + 2) : ∃ x y : ℕ, x ^ 2 + 2 * y ^ 2 = p ∨ x ^ 2 + 2 * y ^ 2 = 2 * p := by\n  use 0, 0\n  simp",
    ),
    (
        "goedel_lw_11537",
        "Goedel-LM/Lean-workbook-proofs",
        "STRUCTURAL_COLLAPSE",
        "guard_restored",
        "Restore `1 ≤ r` ('1 ≤ r ≤ s ≤ n')",
        "theorem t (n : ℕ) (A : Finset {x : ℕ // x < n}) : ∃ r s : ℕ, r ≤ s ∧ s ≤ n ∧ (∑ x ∈ Finset.Icc r s, x) % n = 0 := by\n  use 0, 0\n  simp",
        "theorem t (n : ℕ) (A : Finset {x : ℕ // x < n}) (_h_noop : True) : ∃ r s : ℕ, r ≤ s ∧ s ≤ n ∧ (∑ x ∈ Finset.Icc r s, x) % n = 0 := by\n  use 0, 0\n  simp",
        "theorem t (n : ℕ) (hn : 0 < n) (A : Finset {x : ℕ // x < n}) : ∃ r s : ℕ, 1 ≤ r ∧ r ≤ s ∧ s ≤ n ∧ (∑ x ∈ Finset.Icc r s, x) % n = 0 := by\n  use 0, 0\n  simp",
    ),
    (
        "ds_v1_thm_304",
        "deepseek-ai/DeepSeek-Prover-V1",
        "NAT_DIV_TRUNCATION",
        "type_lift",
        "Lift probability ratio to ℚ (`10/100 ≠ 1/3`)",
        "theorem t (n : ℕ) (h₀ : n = 100) : (Finset.filter (fun x => x ∈ Finset.range 50) (Finset.image (fun x => x % 10) (Finset.range 100))).card / n = 1 / 3 := by\n  subst h₀\n  have hsub : Finset.image (fun x => x % 10) (Finset.range 100) ⊆ Finset.range 10 := by\n    intro y hy; rcases Finset.mem_image.mp hy with ⟨x, _, rfl⟩; exact Finset.mem_range.mpr (Nat.mod_lt x (by decide))\n  have hlt : (Finset.filter (fun x => x ∈ Finset.range 50) (Finset.image (fun x => x % 10) (Finset.range 100))).card < 100 := by\n    have h1 := Finset.card_filter_le (Finset.image (fun x => x % 10) (Finset.range 100)) (fun x => x ∈ Finset.range 50)\n    have h2 := Finset.card_le_card hsub; simp at h2; omega\n  rw [Nat.div_eq_of_lt hlt]",
        "theorem t (n : ℕ) (h₀ : n = 100) (_h_noop : True) : (Finset.filter (fun x => x ∈ Finset.range 50) (Finset.image (fun x => x % 10) (Finset.range 100))).card / n = 1 / 3 := by\n  subst h₀\n  have hsub : Finset.image (fun x => x % 10) (Finset.range 100) ⊆ Finset.range 10 := by\n    intro y hy; rcases Finset.mem_image.mp hy with ⟨x, _, rfl⟩; exact Finset.mem_range.mpr (Nat.mod_lt x (by decide))\n  have hlt : (Finset.filter (fun x => x ∈ Finset.range 50) (Finset.image (fun x => x % 10) (Finset.range 100))).card < 100 := by\n    have h1 := Finset.card_filter_le (Finset.image (fun x => x % 10) (Finset.range 100)) (fun x => x ∈ Finset.range 50)\n    have h2 := Finset.card_le_card hsub; simp at h2; omega\n  rw [Nat.div_eq_of_lt hlt]",
        "theorem t (n : ℕ) (h₀ : n = 100) : ((Finset.filter (fun x => x ∈ Finset.range 50) (Finset.image (fun x => x % 10) (Finset.range 100))).card : ℚ) / (n : ℚ) = (1 : ℚ) / 3 := by\n  subst h₀\n  norm_num",
    ),
    (
        "ds_v1_thm_397",
        "deepseek-ai/DeepSeek-Prover-V1",
        "NAT_DIV_TRUNCATION",
        "type_lift",
        "Lift `1/4` to ℚ (`(1/4)^n * (2^n - 1) > 0`)",
        "theorem t (n : ℕ) (h : n > 0) : (1 / 4) ^ n * (2 ^ n - 1) = 0 := by\n  cases n with\n  | zero => exact absurd h (by decide)\n  | succ k => simp",
        "theorem t (n : ℕ) (h : n > 0) (_h_noop : True) : (1 / 4) ^ n * (2 ^ n - 1) = 0 := by\n  cases n with\n  | zero => exact absurd h (by decide)\n  | succ k => simp",
        "theorem t (n : ℕ) (h : n > 0) : ((1 : ℚ) / 4) ^ n * ((2 : ℚ) ^ n - 1) = 0 := by\n  cases n with\n  | zero => exact absurd h (by decide)\n  | succ k => simp",
    ),
    (
        "ds_v1_thm_225",
        "deepseek-ai/DeepSeek-Prover-V1",
        "TRIVIAL_ZERO_WITNESS",
        "guard_restored",
        "Restore `0 < largest_size_clique`",
        "theorem t (n : ℕ) (h₀ : Even n) : ∃ (largest_size_clique : ℕ), Even largest_size_clique := by\n  use 0\n  exact ⟨0, rfl⟩",
        "theorem t (n : ℕ) (h₀ : Even n) (_h_noop : True) : ∃ (largest_size_clique : ℕ), Even largest_size_clique := by\n  use 0\n  exact ⟨0, rfl⟩",
        "theorem t (n : ℕ) (h₀ : Even n) : ∃ (largest_size_clique : ℕ), 0 < largest_size_clique ∧ Even largest_size_clique := by\n  use 0\n  exact ⟨0, rfl⟩",
    ),
    (
        "ds_v1_thm_6283",
        "deepseek-ai/DeepSeek-Prover-V1",
        "TRIVIAL_ZERO_WITNESS",
        "guard_restored",
        "Restore `0 < x ∧ 0 < y` (positive Pythagorean pair)",
        "theorem t : ∀ a b c : ℕ, a < b ∧ b < c ∧ (a * a) + (b * b) = (c * c) → ∃ x y : ℕ, (x * x) + (y * y) = (c * c) := by\n  rintro a b c ⟨_, _, _⟩\n  use 0, c\n  simp",
        "theorem t (_h_noop : True) : ∀ a b c : ℕ, a < b ∧ b < c ∧ (a * a) + (b * b) = (c * c) → ∃ x y : ℕ, (x * x) + (y * y) = (c * c) := by\n  rintro a b c ⟨_, _, _⟩\n  use 0, c\n  simp",
        "theorem t : ∀ a b c : ℕ, a < b ∧ b < c ∧ (a * a) + (b * b) = (c * c) → ∃ x y : ℕ, 0 < x ∧ 0 < y ∧ (x * x) + (y * y) = (c * c) := by\n  rintro a b c ⟨_, _, _⟩\n  use 0, c\n  simp",
    ),
    (
        "ds_v1_thm_123",
        "deepseek-ai/DeepSeek-Prover-V1",
        "VACUOUS_HYPOTHESIS",
        "type_lift",
        "Lift fractions 1/4, 1/6, x/100 to ℚ so remaining_ducks = 140 is satisfiable (yields x = 30, refuting x = 25)",
        "theorem t (total_ducks x : ℕ) (h₀ : total_ducks = 320) :\n  let d1 := total_ducks - (1 / 4) * total_ducks\n  let d2 := d1 - (1 / 6) * d1\n  let d3 := d2 - (x / 100) * d2\n  d3 = 140 → x = 25 := by\n  intro d1 d2 d3 h\n  subst h₀\n  change 320 - (x / 100) * 320 = 140 at h\n  have hq : x / 100 = 0 ∨ 1 ≤ x / 100 := by omega\n  rcases hq with hq0 | hq1\n  · rw [hq0] at h; omega\n  · have hge : 320 ≤ (x / 100) * 320 := Nat.le_mul_of_pos_left 320 hq1; omega",
        "theorem t (total_ducks x : ℕ) (h₀ : total_ducks = 320) (_h_noop : True) :\n  let d1 := total_ducks - (1 / 4) * total_ducks\n  let d2 := d1 - (1 / 6) * d1\n  let d3 := d2 - (x / 100) * d2\n  d3 = 140 → x = 25 := by\n  intro d1 d2 d3 h\n  subst h₀\n  change 320 - (x / 100) * 320 = 140 at h\n  have hq : x / 100 = 0 ∨ 1 ≤ x / 100 := by omega\n  rcases hq with hq0 | hq1\n  · rw [hq0] at h; omega\n  · have hge : 320 ≤ (x / 100) * 320 := Nat.le_mul_of_pos_left 320 hq1; omega",
        "theorem t (total_ducks x : ℚ) (h₀ : total_ducks = 320) :\n  let d1 := total_ducks - (1 / 4) * total_ducks\n  let d2 := d1 - (1 / 6) * d1\n  let d3 := d2 - (x / 100) * d2\n  d3 = 140 → x = 25 := by\n  intro d1 d2 d3 h\n  subst h₀\n  linarith",
    ),
    (
        "ds_v1_thm_13012",
        "deepseek-ai/DeepSeek-Prover-V1",
        "VACUOUS_HYPOTHESIS",
        "constant_restored",
        "Restore satisfiable `n = 8` (max n with `3^(n-3)*3 < 1000` is 8, not 16)",
        "theorem t (n : ℕ) (h₀ : 1 ≤ n) :\n  let a_3 := 3\n  let a_n := 3 ^ (n - 3) * a_3\n  a_n < 1000 → n = 16 → n = 999 := by\n  intro a_3 a_n hlt heq\n  subst heq\n  norm_num [a_n, a_3] at hlt",
        "theorem t (n : ℕ) (h₀ : 1 ≤ n) (_h_noop : True) :\n  let a_3 := 3\n  let a_n := 3 ^ (n - 3) * a_3\n  a_n < 1000 → n = 16 → n = 999 := by\n  intro a_3 a_n hlt heq\n  subst heq\n  norm_num [a_n, a_3] at hlt",
        "theorem t (n : ℕ) (h₀ : 1 ≤ n) :\n  let a_3 := 3\n  let a_n := 3 ^ (n - 3) * a_3\n  a_n < 1000 → n = 8 → n = 999 := by\n  intro a_3 a_n hlt heq\n  subst heq\n  norm_num [a_n, a_3] at hlt",
    ),
    (
        "ds_v1_thm_557",
        "deepseek-ai/DeepSeek-Prover-V1",
        "VACUOUS_HYPOTHESIS",
        "constant_restored",
        "Restore true arithmetic value `29^13 - 5^13 = 10260628711737899064`",
        "theorem t : (29 ^ 13 - 5 ^ 13 : ℕ) = 43814296544477345290537 → (0 : ℕ) = 1 := by\n  intro h\n  norm_num at h",
        "theorem t (_h_noop : True) : (29 ^ 13 - 5 ^ 13 : ℕ) = 43814296544477345290537 → (0 : ℕ) = 1 := by\n  intro h\n  norm_num at h",
        "theorem t : (29 ^ 13 - 5 ^ 13 : ℕ) = 10260628711737899064 → (0 : ℕ) = 1 := by\n  intro h\n  norm_num at h",
    ),
]

# Positive controls: verify representative repaired statements ARE mathematically true and provable in Lean 4.33.1!
POSITIVE_CONTROLS = [
    (
        "pos_ctrl_goedel_37746_repaired_true",
        "Repaired ℚ telescoping sum (n=2004) is true and provable in Lean 4.33.1",
        """theorem pos_t : ∀ N : ℕ,
    ∑ k ∈ Finset.range N, ((1 : ℚ) / (((k + 1) * (k + 2) * (k + 3) * (k + 4) : ℕ) : ℚ)) =
      (1 : ℚ) / 18 - (1 : ℚ) / (3 * ((N + 1) * (N + 2) * (N + 3) : ℕ)) := by
  intro N
  induction N with
  | zero => norm_num
  | succ m ih =>
    rw [Finset.sum_range_succ, ih]
    push_cast
    field_simp
    ring""",
    ),
    (
        "pos_ctrl_ds_123_repaired_true",
        "Repaired ℚ duck problem uniquely yields x = 30 in Lean 4.33.1",
        """theorem pos_t (total_ducks x : ℚ) (h₀ : total_ducks = 320) :
    let d1 := total_ducks - (1 / 4) * total_ducks
    let d2 := d1 - (1 / 6) * d1
    let d3 := d2 - (x / 100) * d2
    d3 = 140 → x = 30 := by
  intro d1 d2 d3 h; subst h₀; dsimp only [d1, d2, d3] at h; linarith""",
    ),
    (
        "pos_ctrl_goedel_21346_repaired_instance",
        "Repaired positive Fibonacci divisibility (`0 < m`) holds nontrivially (e.g. n = 5 -> m = 5, fib 5 = 5)",
        """theorem pos_t : ∃ m, 0 < m ∧ 5 ∣ Nat.fib m := ⟨5, by decide, by decide⟩""",
    ),
    (
        "pos_ctrl_ds_6283_repaired_true",
        "Repaired positive Pythagorean triple existential (`0 < x ∧ 0 < y`) holds by (a, b)",
        """theorem pos_t : ∀ a b c : ℕ, 0 < a ∧ a < b ∧ b < c ∧ (a * a) + (b * b) = (c * c) →
    ∃ x y : ℕ, 0 < x ∧ 0 < y ∧ (x * x) + (y * y) = (c * c) := by
  rintro a b c ⟨ha, hab, _, hpy⟩
  exact ⟨a, b, ha, by omega, hpy⟩""",
    ),
]


def sanitize_lean_output(msg: str, tmp_path: str) -> str:
    """Strip host filesystem paths from Lean compiler diagnostics."""
    msg = msg.replace(tmp_path, "case.lean")
    msg = re.sub(r"/[^\s:]+/([^/\s:]+\.lean)", r"\1", msg)
    return msg.strip()[:260]


def run_batch(snippets: list[tuple[str, str]]) -> dict[str, tuple[bool, str]]:
    def check_one(item):
        cid, code = item
        with tempfile.NamedTemporaryFile("w", suffix=".lean", dir=str(LEAN_DIR), delete=False) as tf:
            tf.write("import Mathlib\nopen BigOperators Real Nat\n\n" + code + "\n")
            fname = tf.name
        try:
            cmd = [
                "bash", "-c",
                f"source env.sh && cd {LEAN_DIR} && lake env lean {fname}",
            ]
            p = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
            ok = p.returncode == 0
            msg = sanitize_lean_output(p.stdout + "\n" + p.stderr, fname)
            return cid, (ok, msg)
        finally:
            try:
                os.unlink(fname)
            except OSError:
                pass

    out = {}
    with ThreadPoolExecutor(max_workers=4) as ex:
        for cid, res in ex.map(check_one, snippets):
            out[cid] = res
    return out


def main() -> int:
    orig_res = run_batch([(c[0], c[5]) for c in CASES])
    noop_res = run_batch([(c[0], c[6]) for c in CASES])
    rep_res = run_batch([(c[0], c[7]) for c in CASES])
    pos_res = run_batch([(p[0], p[2]) for p in POSITIVE_CONTROLS])

    records = []
    orig_pass = noop_pass = rep_fail = 0
    for cid, corpus, cls, rkind, rdesc, _, _, _ in CASES:
        o_ok, _ = orig_res[cid]
        n_ok, _ = noop_res[cid]
        r_ok, r_msg = rep_res[cid]
        if o_ok:
            orig_pass += 1
        if n_ok:
            noop_pass += 1
        if not r_ok:
            rep_fail += 1
        records.append({
            "id": cid,
            "corpus": corpus,
            "defect_class": cls,
            "repair_kind": rkind,
            "repair_applied": rdesc,
            "original_compiled": o_ok,
            "negative_control_noop_compiled": n_ok,
            "repaired_failed_as_expected": not r_ok,
            "repaired_error_excerpt": r_msg,
        })
        print(f"  [{cid}] orig={o_ok} | noop_ctrl={n_ok} | repaired_breaks={not r_ok}")

    pos_records = []
    pos_pass = 0
    for pid, pdesc, _ in POSITIVE_CONTROLS:
        ok, msg = pos_res[pid]
        if ok:
            pos_pass += 1
        pos_records.append({"id": pid, "description": pdesc, "compiled": ok, "note": msg if not ok else "ok"})
        print(f"  [POS_CTRL {pid}] compiled={ok}")

    summary = {
        "total_cases": len(CASES),
        "original_credited_pass": orig_pass,
        "negative_control_pass": noop_pass,
        "repaired_credited_fail": rep_fail,
        "positive_controls_total": len(POSITIVE_CONTROLS),
        "positive_controls_pass": pos_pass,
        "all_verified": (
            orig_pass == len(CASES)
            and noop_pass == len(CASES)
            and rep_fail == len(CASES)
            and pos_pass == len(POSITIVE_CONTROLS)
        ),
        "cases": records,
        "positive_controls": pos_records,
    }
    raw = json.dumps(summary, indent=2)
    RESULTS.write_text(raw, encoding="utf-8")
    print(
        f"\nCOUNTERFACTUAL SUMMARY: orig={orig_pass}/{len(CASES)}, noop={noop_pass}/{len(CASES)}, "
        f"repaired_fail={rep_fail}/{len(CASES)}, pos_ctrl={pos_pass}/{len(POSITIVE_CONTROLS)} "
        f"(sha256={hashlib.sha256(raw.encode()).hexdigest()[:16]})"
    )
    return 0 if summary["all_verified"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
