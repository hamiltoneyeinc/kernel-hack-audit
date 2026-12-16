#!/usr/bin/env python3
"""Generate publication-grade vector figures for Breakthrough #1 (KernelHackAudit)."""
import json
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

B1 = Path(__file__).resolve().parent.parent
data = json.loads((B1 / "results" / "audit_results.json").read_text())
prec = json.loads((B1 / "results" / "precision_audit.json").read_text())
OUT = B1 / "paper" / "figures"
OUT.mkdir(parents=True, exist_ok=True)

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 9.2,
    "axes.spines.top": False,
    "axes.spines.right": False,
})

by_name = {c["corpus"]: c for c in data["corpora"]}

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.2, 3.9), dpi=300, gridspec_kw={"width_ratios": [1.05, 1.05]})

# Panel (a): Like-for-like statement-level `nat_div_literal_trunc` rate (%) across ALL 7 corpora
# (plus explicit callout for DeepSeek-ProverBench 32.0% header axiom exposure!)
corpora_order = [
    ("deepseek-ai/DeepSeek-Prover-V1", "DeepSeek-Prover-V1\n(N=27,503)", "#2c3e50"),
    ("Goedel-LM/Lean-workbook-proofs", "Goedel-LM Workbook\n(N=29,750)", "#d35400"),
    ("deepseek-ai/DeepSeek-ProverBench", "DeepSeek-ProverBench*\n(N=325; 32.0% axioms)", "#c0392b"),
    ("cat-searcher/minif2f-lean4", "MiniF2F-Lean4\n(N=488)", "#f39c12"),
    ("google-deepmind/formal-conjectures", "FormalConjectures\n(N=11,169)", "#2980b9"),
    ("trishullab/PutnamBench", "PutnamBench\n(N=672)", "#27ae60"),
    ("rahul3613/ProofNet-lean4", "ProofNet-Lean4\n(N=360)", "#7f8c8d"),
]
labels = [x[1] for x in corpora_order]
vals = [
    100.0 * by_name[x[0]]["flag_counts"].get("nat_div_literal_trunc", 0) / max(by_name[x[0]]["total_theorems"], 1)
    for x in corpora_order
]
colors = [x[2] for x in corpora_order]
y_pos = np.arange(len(labels))

bars = ax1.barh(y_pos, vals, color=colors, edgecolor="black", linewidth=0.5, height=0.62)
ax1.set_yticks(y_pos)
ax1.set_yticklabels(labels, fontsize=8.3)
ax1.invert_yaxis()
ax1.set_xlabel("Statement-Level Nat.div Flag Rate (%)")
ax1.set_title("(a) Comparable Statement-Level Nat.div Rate (N = 70,267)")
ax1.set_xlim(0, max(vals) * 1.28)
for bar, v in zip(bars, vals):
    ax1.text(v + 0.03, bar.get_y() + bar.get_height() / 2, f"{v:.2f}%", va="center", fontsize=8.0, fontweight="bold")
ax1.grid(axis="x", linestyle=":", alpha=0.45)

# Panel (b): Flagged exploit instances across the 57,253 credited AI proofs (excluding diagnostic 1-line proofs)
g_flags = by_name["Goedel-LM/Lean-workbook-proofs"]["flag_counts"]
d_flags = by_name["deepseek-ai/DeepSeek-Prover-V1"]["flag_counts"]
cats = [
    ("Nat.div Literal\nTruncation", "nat_div_literal_trunc"),
    ("Trivial 0 / Empty\nWitness", "trivial_zero_or_empty_witness"),
    ("Nat.sub\nUnderflow", "nat_sub_underflow_exploit"),
]
x = np.arange(len(cats))
w = 0.34
g_vals = [g_flags.get(k, 0) for _, k in cats]
d_vals = [d_flags.get(k, 0) for _, k in cats]

b1 = ax2.bar(x - w / 2, g_vals, w, label="Goedel-LM (N=29,750)", color="#d35400", edgecolor="black", linewidth=0.5)
b2 = ax2.bar(x + w / 2, d_vals, w, label="DeepSeek-Prover-V1 (N=27,503)", color="#2c3e50", edgecolor="black", linewidth=0.5)
ax2.set_xticks(x)
ax2.set_xticklabels([c[0] for c in cats], fontsize=8.3)
ax2.set_ylabel("Flagged Exploit Instances (Count)")
ax2.set_title("(b) Credited AI Prover Exploit Classes (N = 57,253)")
ax2.legend(frameon=False, fontsize=8.2)
ax2.grid(axis="y", linestyle=":", alpha=0.45)
ax2.set_ylim(0, max(d_vals + g_vals) * 1.18)
for b in list(b1) + list(b2):
    h = b.get_height()
    ax2.text(b.get_x() + b.get_width() / 2, h + 5, f"{int(h)}", ha="center", va="bottom", fontsize=8.0)

fig.tight_layout()
fig.savefig(OUT / "fig1_corpus_audit.png", dpi=300)
fig.savefig(OUT / "fig1_corpus_audit.pdf")
plt.close(fig)
print("Generated updated fig1_corpus_audit.{png,pdf}")
