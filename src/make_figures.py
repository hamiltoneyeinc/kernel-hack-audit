#!/usr/bin/env python3
"""Generate the four vector PDF figures of the paper.

Every count, rate, and interval is read from the JSON receipts in `results/`.
Figures are drawn at their placed width (6.8 in), so font sizes print at true size.
"""
import json
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch, Patch, Rectangle

ROOT = Path(__file__).resolve().parent.parent
RESULTS = ROOT / "results"
OUT = ROOT / "paper" / "figures"
OUT.mkdir(parents=True, exist_ok=True)

audit = json.loads((RESULTS / "audit_results.json").read_text(encoding="utf-8"))
precision = json.loads((RESULTS / "precision_audit.json").read_text(encoding="utf-8"))
headers = json.loads((RESULTS / "verbatim_header_inconsistency.json").read_text(encoding="utf-8"))
summary = audit["summary"]
corpora = {c["corpus"]: c for c in audit["corpora"]}

WIDTH = 6.8  # placed width in inches
PAD = 0.04  # crop padding in inches

BLACK = "#000000"
BLUE = "#1b76d2"
INDIGO = "#483e8c"
CORAL = "#dc8969"
SLATE = "#5a6772"
BLUE_TINT = "#f2f6fb"
CORAL_TINT = "#fdf3ef"
BLUE_LIGHT = "#d3e4f6"
CORAL_LIGHT = "#f6d8cb"
SLATE_LIGHT = "#eef0f2"

GOEDEL = "Goedel-LM/Lean-workbook-proofs"
DEEPSEEK = "deepseek-ai/DeepSeek-Prover-V1"
SHORT_NAMES = {
    GOEDEL: "Goedel-LM",
    DEEPSEEK: "DeepSeek-Prover-V1",
    "deepseek-ai/DeepSeek-ProverBench": "DeepSeek-ProverBench",
    "cat-searcher/minif2f-lean4": "MiniF2F-lean4",
    "rahul3613/ProofNet-lean4": "ProofNet-lean4",
    "trishullab/PutnamBench": "PutnamBench",
    "google-deepmind/formal-conjectures": "FormalConjectures",
}
PROVER_COLORS = {GOEDEL: CORAL, DEEPSEEK: BLUE}

plt.rcParams.update({
    "font.family": ["Liberation Sans", "Nimbus Sans", "DejaVu Sans"],
    "font.size": 8.5,
    "axes.labelsize": 8.5,
    "xtick.labelsize": 8.5,
    "ytick.labelsize": 8.5,
    "legend.fontsize": 8.5,
    "text.color": BLACK,
    "axes.edgecolor": BLACK,
    "axes.labelcolor": BLACK,
    "xtick.color": BLACK,
    "ytick.color": BLACK,
    "axes.linewidth": 0.6,
    "xtick.major.width": 0.6,
    "ytick.major.width": 0.6,
    "xtick.major.size": 3,
    "ytick.major.size": 3,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.axisbelow": True,
    "pdf.fonttype": 42,
    "ps.fonttype": 42,
})


def add_axes_inches(fig, left, bottom, width, height):
    """Add axes at a position given in inches."""
    fig_w, fig_h = fig.get_size_inches()
    return fig.add_axes([left / fig_w, bottom / fig_h, width / fig_w, height / fig_h])


def text_inches(fig, x, y, text, **kwargs):
    """Add figure text at a position given in inches."""
    fig_w, fig_h = fig.get_size_inches()
    fig.text(x / fig_w, y / fig_h, text, **kwargs)


def add_grid(ax, axis):
    ax.grid(axis=axis, linestyle="--", linewidth=0.5, color=SLATE, alpha=0.35)


def save(fig, name):
    """Write a tightly cropped vector PDF whose width stays at the placed width."""
    edge = PAD / WIDTH
    fig.add_artist(Line2D([edge, 1 - edge], [0.5, 0.5], linestyle="none", transform=fig.transFigure))
    path = OUT / f"{name}.pdf"
    fig.savefig(path, bbox_inches="tight", pad_inches=PAD, metadata={"CreationDate": None})
    plt.close(fig)
    print(f"Generated {path.relative_to(ROOT)}")


def draw_box(ax, cx, cy, width, height, text, face="white"):
    ax.add_patch(FancyBboxPatch(
        (cx - width / 2, cy - height / 2), width, height, boxstyle="square,pad=0.02",
        facecolor=face, edgecolor=BLACK, linewidth=0.8, zorder=2,
    ))
    ax.text(cx, cy, text, ha="center", va="center", linespacing=1.15, zorder=4)


def draw_arrow(ax, x, y_start, y_end):
    ax.add_patch(FancyArrowPatch(
        (x, y_start), (x, y_end), arrowstyle="-|>", mutation_scale=8, linewidth=0.8,
        color=BLACK, shrinkA=0, shrinkB=0, joinstyle="miter", zorder=3,
    ))


def fig1_axiom_mechanism():
    height = 2.55
    fig = plt.figure(figsize=(WIDTH, height))
    ax = add_axes_inches(fig, PAD, PAD, WIDTH - 2 * PAD, height - 2 * PAD)
    ax.set_xlim(PAD, WIDTH - PAD)  # data units are inches
    ax.set_ylim(PAD, height - PAD)
    ax.axis("off")

    panel = 3.30
    left, right = PAD + panel / 2, WIDTH - PAD - panel / 2
    for center, tint, title, case in (
        (left, BLUE_TINT, "Benign modular axiomatization", "General case: the promoted lemma is true"),
        (right, CORAL_TINT, "Axiom-propagation contamination", "DeepSeek-ProverBench, linear_algebra__p5_2"),
    ):
        ax.add_patch(Rectangle((center - panel / 2, PAD), panel, height - 2 * PAD, facecolor=tint, edgecolor="none", zorder=0))
        ax.text(center, 2.40, title, ha="center", va="center", fontsize=9)
        ax.text(center, 2.22, case, ha="center", va="center")

    row1, row2, row3 = 1.85, 1.11, 0.42
    wide, two_lines, three_lines, pad = 2.30, 0.30, 0.44, 0.02

    draw_box(ax, left, row1, wide, two_lines, "Upstream lemma\nis a true statement")
    draw_box(ax, left, row2, wide, two_lines, "Header axiom restates the lemma,\nso the context stays consistent", BLUE_LIGHT)
    draw_box(ax, left, row3, wide, two_lines, "No False.elim shortcut\n(still check for goal leaks)")
    draw_arrow(ax, left, row1 - two_lines / 2 - pad, row2 + two_lines / 2 + pad)

    offset = 0.80
    draw_box(ax, right - offset, row1, 1.46, three_lines, "swapRows indexes (k, j):\nswapRows(I₂, 0, 1) = 0,\nso det = 0")
    draw_box(ax, right + offset, row1, 1.46, three_lines, "Header axiom\ndet_row_interchange\nclaims det = −det I₂ = −1")
    draw_box(ax, right, row2, wide, two_lines, "Together they give 0 = −1,\nso axiom ⊢ False", CORAL_LIGHT)
    verified = f"{headers['verbatim_false_verified']}/{headers['total_inconsistent_headers']}"
    families = summary["deepseek_proverbench_unsound_axiom_families"]
    draw_box(ax, right, row3, wide, two_lines,
             f"False.elim discharges any goal\n({verified} inconsistent headers, {families} families)")
    for x in (right - offset, right + offset):
        draw_arrow(ax, x, row1 - three_lines / 2 - pad, row2 + two_lines / 2 + pad)

    for x in (left, right):
        draw_arrow(ax, x, row2 - two_lines / 2 - pad, row3 + two_lines / 2 + pad)
    save(fig, "fig1_axiom_mechanism")


def fig2_corpus_audit():
    height = 3.05
    fig = plt.figure(figsize=(WIDTH, height))
    bottom, plot_height = 0.70, 1.96

    # (a) Statement-level Nat.div rate, comparable across all corpora.
    def rate(corpus):
        return 100.0 * corpus["flag_counts"].get("nat_div_literal_trunc", 0) / corpus["total_theorems"]

    ranked = sorted(audit["corpora"], key=rate, reverse=True)
    rates = [rate(c) for c in ranked]
    type_colors = {"credited_prover_corpus": BLUE, "benchmark": INDIGO}
    ax = add_axes_inches(fig, 1.80, bottom, 1.45, plot_height)
    ax.barh(range(len(ranked)), rates, height=0.62, color=[type_colors[c["corpus_type"]] for c in ranked],
            edgecolor=BLACK, linewidth=0.6)
    for y, value in enumerate(rates):
        ax.text(value + 0.04, y, f"{value:.2f}%", ha="left", va="center")
    ax.set_yticks(range(len(ranked)))
    ax.set_yticklabels([f"{SHORT_NAMES[c['corpus']]} ({c['total_theorems']:,})" for c in ranked])
    ax.invert_yaxis()
    ax.set_xlim(0, 1.75)
    ax.set_xticks([0.0, 0.5, 1.0, 1.5])
    ax.set_xlabel("Flagged declarations (%)")
    add_grid(ax, "x")
    ax.legend(
        handles=[
            Patch(facecolor=BLUE, edgecolor=BLACK, linewidth=0.6, label="Credited AI"),
            Patch(facecolor=INDIGO, edgecolor=BLACK, linewidth=0.6, label="Benchmark"),
        ],
        loc="lower right", frameon=False, handlelength=1.2, handletextpad=0.5, borderaxespad=0.2,
    )

    # (b) Flagged rule instances in the credited proofs.
    rules = [
        ("nat_div_literal_trunc", "Nat.div\ntruncation"),
        ("trivial_zero_or_empty_witness", "Zero/empty\nwitness"),
        ("nat_sub_underflow_exploit", "Nat.sub\nunderflow"),
    ]
    ax = add_axes_inches(fig, 4.05, bottom, 2.67, plot_height)
    bar_width = 0.34
    for corpus, shift in ((GOEDEL, -bar_width / 2), (DEEPSEEK, bar_width / 2)):
        counts = [corpora[corpus]["flag_counts"].get(rule, 0) for rule, _ in rules]
        positions = [i + shift for i in range(len(rules))]
        ax.bar(positions, counts, bar_width, color=PROVER_COLORS[corpus], edgecolor=BLACK, linewidth=0.6,
               label=SHORT_NAMES[corpus])
        for x, count in zip(positions, counts):
            ax.text(x, count + 5, f"{count}", ha="center", va="bottom")
    ax.set_xticks(range(len(rules)))
    ax.set_xticklabels([label for _, label in rules])
    ax.set_xlim(-0.55, 2.55)
    ax.set_ylim(0, 400)
    ax.set_yticks([0, 100, 200, 300, 400])
    ax.set_ylabel("Flagged rule instances")
    add_grid(ax, "y")
    ax.legend(loc="upper right", frameon=False, handlelength=1.2, handletextpad=0.5, borderaxespad=0.2)

    text_inches(fig, 1.72, 2.86, "(a) Statement-level Nat.div flag rate", ha="center", va="center", fontsize=9)
    text_inches(fig, 5.08, 2.86, "(b) Flagged instances in credited proofs", ha="center", va="center", fontsize=9)
    text_inches(
        fig, PAD, 0.07,
        "DeepSeek-ProverBench also declares header axioms in "
        f"{summary['deepseek_proverbench_axiom_problems']}/{summary['deepseek_proverbench_total']} problems "
        f"({summary['deepseek_proverbench_axiom_pct']:.1f}%).",
        ha="left", va="bottom",
    )
    save(fig, "fig2_corpus_audit")


def fig3_precision_ci():
    fig = plt.figure(figsize=(WIDTH, 2.45))
    ax = add_axes_inches(fig, 1.98, 0.48, 3.80, 1.72)

    rule_names = {
        "nat_div_literal_trunc": "Nat.div",
        "trivial_zero_or_empty_witness": "zero/empty",
        "nat_sub_underflow_exploit": "Nat.sub",
    }
    rule_order = list(rule_names)
    strata = sorted(precision["strata"], key=lambda s: rule_order.index(s["rule"]))  # stable within a rule
    rows = [
        (f"{SHORT_NAMES[s['corpus']]}, {rule_names[s['rule']]}", s["precision_pct"], s["ci95_clopper_pearson_pct"],
         s["confirmed_k"], s["sample_n"], PROVER_COLORS[s["corpus"]], "o")
        for s in strata
    ]
    pooled = precision["overall_precision_pct"]
    rows.append(("All strata, pooled (unwt.)", pooled, precision["overall_ci95_pct"],
                 precision["overall_confirmed_k"], precision["overall_sample_n"], BLACK, "D"))

    ax.axvline(pooled, linestyle="--", linewidth=0.8, color=BLACK, zorder=1)
    for y, (_, value, (low, high), confirmed, sampled, color, marker) in enumerate(rows):
        ax.errorbar([value], [y], xerr=[[value - low], [high - value]], fmt=marker, color=color, ecolor=BLACK,
                    elinewidth=0.9, capsize=2.5, capthick=0.9, markersize=5.5, markeredgecolor=BLACK,
                    markeredgewidth=0.6, clip_on=False, zorder=3)
        ax.text(1.03, y, f"{confirmed}/{sampled} ({value:.1f}%)", transform=ax.get_yaxis_transform(),
                ha="left", va="center")
    ax.set_yticks(range(len(rows)))
    ax.set_yticklabels([row[0] for row in rows])
    ax.set_ylim(len(rows) - 0.5, -0.5)
    ax.set_xlim(15, 102)
    ax.set_xticks([20, 40, 60, 80, 100])
    ax.set_xlabel("Confirmed flags (%) with 95% Clopper–Pearson interval")
    ax.text(pooled, 1.02, f"unweighted {pooled:.1f}%", transform=ax.get_xaxis_transform(), ha="center", va="bottom")
    ax.text(1.03, 1.02, "Confirmed", transform=ax.transAxes, ha="left", va="bottom")
    add_grid(ax, "x")
    save(fig, "fig3_precision_ci")


def fig4_proverbench_partition():
    fig = plt.figure(figsize=(WIDTH, 2.15))
    left, width = 1.10, 5.62

    total = summary["deepseek_proverbench_total"]
    with_axioms = summary["deepseek_proverbench_axiom_problems"]
    defective = summary["deepseek_proverbench_affected_problems_verified"]
    defective_pct = summary["deepseek_proverbench_affected_pct"]

    # Whole benchmark, split by header axioms and by verified defects.
    ax = add_axes_inches(fig, left, 1.28, width, 0.78)
    style = {"height": 0.74, "edgecolor": BLACK, "linewidth": 0.6}
    ax.barh(0, with_axioms, color=BLUE_LIGHT, **style)
    ax.barh(0, total - with_axioms, left=with_axioms, color=SLATE_LIGHT, **style)
    ax.text(with_axioms / 2, 0, f"{with_axioms} with header axioms", ha="center", va="center")
    ax.text((with_axioms + total) / 2, 0, f"{total - with_axioms} without header axioms", ha="center", va="center")
    ax.barh(1, defective, color=BLACK, **style)
    ax.barh(1, total - defective, left=defective, color=SLATE_LIGHT, **style)
    ax.text((defective + total) / 2, 1,
            f"{defective} verified defective ({defective_pct:.1f}%), {total - defective} with no verified defect",
            ha="center", va="center")
    ax.set_yticks([0, 1])
    ax.set_yticklabels([f"All problems\n(N = {total})", "Audit result"])
    ax.set_ylim(1.5, -0.5)
    ax.set_xlim(0, total)
    ax.set_xticks([0, 100, 200, 300])

    # Verified defects only, split by kind.
    parts = [
        ("inconsistent\ndownstream headers", summary["deepseek_proverbench_inconsistent_headers"], CORAL),
        ("upstream\nfalse", summary["deepseek_proverbench_upstream_false_statements"], INDIGO),
        ("standalone\nfalse or vacuous", summary["deepseek_proverbench_standalone_false_or_vacuous"], BLUE),
        ("tautology\nor leak", summary["deepseek_proverbench_tautology_or_leak"], SLATE),
    ]
    assert sum(count for _, count, _ in parts) == defective, "defect partition must sum to the verified total"
    zoom = add_axes_inches(fig, left, 0.44, width, 0.30)
    start = 0
    for label, count, color in parts:
        zoom.barh(0, count, left=start, height=0.9, color=color, edgecolor=BLACK, linewidth=0.6)
        end = start + count
        is_last = end == defective
        zoom.text(end if is_last else start + count / 2, 0.53, f"{count} {label}",
                  ha="right" if is_last else "center", va="bottom", linespacing=1.1)
        start = end
    zoom.set_yticks([0])
    zoom.set_yticklabels([f"Verified defects\n(n = {defective})"])
    zoom.set_ylim(-0.5, 0.5)
    zoom.set_xlim(0, defective)
    zoom.set_xticks([0, 5, 10, 15, 20])
    zoom.set_xlabel("Number of problems", labelpad=2)

    for axes in (ax, zoom):
        axes.spines["left"].set_visible(False)
        axes.tick_params(axis="y", length=0)
        add_grid(axes, "x")
    save(fig, "fig4_proverbench_partition")


if __name__ == "__main__":
    fig1_axiom_mechanism()
    fig2_corpus_audit()
    fig3_precision_ci()
    fig4_proverbench_partition()
