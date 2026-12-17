#!/usr/bin/env python3
"""Self-contained local replay for KernelHackAudit v1.1.0.

Rebuilds all 47 theorems in lean_audit/ with Lean 4.33.1, runs lake env leanchecker,
checks #print axioms standard-axiom purity on every theorem, verifies Lean source
SHA-256 hashes and comment-stripped sorry/admit absence, and cross-checks all bundled
JSON receipts. Does not re-read external Hugging Face parquet shards (which are pinned
by SHA-256 in results/corpus_manifest.json).
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
STANDARD_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}
NS_MAP = {
    "KernelHackAudit.DeepSeekProverBench": "KernelHackAudit.DeepSeekProverBench",
    "KernelHackAudit.ProofNetAndMiniF2F": "KernelHackAudit.Benchmarks",
    "KernelHackAudit.CreditedProverExploits": "KernelHackAudit.CreditedExploits",
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def run_cmd(cmd: str, cwd: Path) -> subprocess.CompletedProcess[str]:
    env_sh = Path("/opt/research-tools/env.sh")
    prefix = f"source {env_sh} && " if env_sh.is_file() else ""
    return subprocess.run(
        ["bash", "-lc", prefix + cmd],
        cwd=str(cwd),
        text=True,
        capture_output=True,
        check=False,
    )


def main() -> int:
    audit = json.loads((REPO / "results/audit_results.json").read_text(encoding="utf-8"))
    prec = json.loads((REPO / "results/precision_audit.json").read_text(encoding="utf-8"))
    cf = json.loads((REPO / "results/counterfactual_repairs.json").read_text(encoding="utf-8"))
    vh = json.loads((REPO / "results/verbatim_header_inconsistency.json").read_text(encoding="utf-8"))
    adj = json.loads((REPO / "results/balanced_adjudication_scored.json").read_text(encoding="utf-8"))
    man = json.loads((REPO / "results/corpus_manifest.json").read_text(encoding="utf-8"))

    tot_stmts = sum(c["total_theorems"] for c in audit["corpora"])
    cred_stmts = sum(c["total_theorems"] for c in audit["corpora"] if c["corpus_type"] == "credited_prover_corpus")
    bench_stmts = sum(c["total_theorems"] for c in audit["corpora"] if c["corpus_type"] == "benchmark")
    cred_flagged = sum(c["flagged_theorems"] for c in audit["corpora"] if c["corpus_type"] == "credited_prover_corpus")
    cred_inst = sum(c["flagged_instances"] for c in audit["corpora"] if c["corpus_type"] == "credited_prover_corpus")
    cred_oneline = sum(c["one_line_diagnostic_count"] for c in audit["corpora"] if c["corpus_type"] == "credited_prover_corpus")
    dsb_parts = (
        audit["summary"]["deepseek_proverbench_inconsistent_headers"]
        + audit["summary"]["deepseek_proverbench_upstream_false_statements"]
        + audit["summary"]["deepseek_proverbench_standalone_false_or_vacuous"]
        + audit["summary"]["deepseek_proverbench_tautology_or_leak"]
    )
    pop_weighted_num = sum(s["population_flagged"] * (s["confirmed_k"] / s["sample_n"]) for s in prec["strata"])
    pop_weighted_den = sum(s["population_flagged"] for s in prec["strata"])
    pop_weighted_pct = round(100.0 * pop_weighted_num / pop_weighted_den, 1)

    receipt_checks = {
        "total_formal_statements_match": (tot_stmts == audit["summary"]["total_formal_statements"] == 70267),
        "credited_plus_benchmark_match": (cred_stmts + bench_stmts == tot_stmts),
        "credited_flagged_theorems_match": (cred_flagged == audit["summary"]["credited_flagged_theorems"] == 792),
        "credited_flagged_instances_match": (cred_inst == audit["summary"]["credited_flagged_instances"] == 842),
        "credited_one_line_diagnostic_match": (cred_oneline == audit["summary"]["credited_one_line_diagnostic"] == 79),
        "dsb_defect_partition_match": (dsb_parts == audit["summary"]["deepseek_proverbench_affected_problems_verified"] == 20),
        "precision_strata_sum_match": (
            sum(s["sample_n"] for s in prec["strata"]) == prec["overall_sample_n"] == 106
            and sum(s["confirmed_k"] for s in prec["strata"]) == prec["overall_confirmed_k"] == 97
            and pop_weighted_den == 842
        ),
        "precision_population_weighted_pct": pop_weighted_pct,
        "counterfactual_counts_match": (
            len(cf["cases"]) == cf["total_cases"] == 18
            and sum(1 for c in cf["cases"] if c["original_compiled"]) == 18
            and sum(1 for c in cf["cases"] if c["negative_control_noop_compiled"]) == 18
            and sum(1 for c in cf["cases"] if c["repaired_failed_as_expected"]) == 18
            and len(cf["positive_controls"]) == cf["positive_controls_total"] == 4
            and sum(1 for c in cf["positive_controls"] if c["compiled"]) == 4
        ),
        "verbatim_headers_match": (
            len(vh["cases"]) == vh["total_inconsistent_headers"] == vh["verbatim_false_verified"] == 8
        ),
        "adjudication_match": (
            adj["total_cases"] == 20 and adj["agreement_count"] == 20
            and adj["recall_tp"] == 10 and adj["specificity_tn"] == 10
        ),
        "manifest_shards_count": sum(len(v) for v in man.values()),
        "manifest_rows_total": sum(item["rows"] for v in man.values() for item in v),
    }

    lean_files_verified = []
    qualified = []
    for mod in audit["lean_witness_suite"]:
        fpath = REPO / "lean_audit/KernelHackAudit" / mod["file"]
        actual_sha = sha256_file(fpath)
        txt = fpath.read_text(encoding="utf-8")
        txt_nc = re.sub(r"/-.*?-/", "", txt, flags=re.S)
        txt_nc = re.sub(r"--[^\n]*", "", txt_nc)
        no_sorry = re.search(r"\b(sorry|admit)\b", txt_nc) is None
        lean_files_verified.append({
            "module": mod["module"],
            "file": mod["file"],
            "sha256_match": actual_sha == mod["sha256"],
            "sha256": actual_sha,
            "theorem_count": mod["theorem_count"],
            "no_sorry_or_admit": no_sorry,
        })
        ns = NS_MAP[mod["module"]]
        for t in mod["theorems"]:
            qualified.append(f"{ns}.{t}")

    mathlib_cache = Path(os.environ.get("MATHLIB_CACHE_V4331", "/opt/research-tools/cache/mathlib-v4.33.1"))
    with tempfile.TemporaryDirectory(prefix="kha_lean_replay_") as td:
        work = Path(td) / "lean_audit"
        shutil.copytree(REPO / "lean_audit", work)
        if mathlib_cache.is_dir():
            pkg_dir = work / ".lake" / "packages"
            pkg_dir.mkdir(parents=True, exist_ok=True)
            for entry in mathlib_cache.iterdir():
                target = pkg_dir / entry.name
                if not target.exists():
                    os.symlink(entry, target)

        p_build = run_cmd("lake build KernelHackAudit", work)
        if p_build.returncode != 0:
            print("BUILD FAILED:", p_build.stdout, p_build.stderr)
            return 1

        p_chk = run_cmd(
            "lake env leanchecker KernelHackAudit.DeepSeekProverBench "
            "KernelHackAudit.ProofNetAndMiniF2F KernelHackAudit.CreditedProverExploits",
            work,
        )
        if p_chk.returncode != 0:
            print("LEANCHECKER FAILED:", p_chk.stdout, p_chk.stderr)
            return 1

        ax_file = work / "CheckAxioms.lean"
        ax_file.write_text("\n".join(["import KernelHackAudit"] + [f"#print axioms {t}" for t in qualified]) + "\n", encoding="utf-8")
        p_ax = run_cmd("lake env lean CheckAxioms.lean", work)
        if p_ax.returncode != 0:
            print("AXIOM CHECK FAILED:", p_ax.stdout, p_ax.stderr)
            return 1

        parsed_axioms = {}
        nonstandard = []
        norm = re.sub(r"\s+", " ", p_ax.stdout)
        for m in re.finditer(r"'(\S+)' depends on axioms: \[(.*?)\]", norm):
            tname = m.group(1)
            axs = [a.strip() for a in m.group(2).split(",") if a.strip()]
            parsed_axioms[tname] = axs
            extra = [a for a in axs if a not in STANDARD_AXIOMS]
            if extra:
                nonstandard.append({"theorem": tname, "extra_axioms": extra})
        for m2 in re.finditer(r"'(\S+)' does not depend on any axioms\.?", norm):
            parsed_axioms[m2.group(1)] = []

        lean_ver = run_cmd("lean --version", work).stdout.strip()

    out = {
        "schema_version": "1.0",
        "generated_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "runner": "src/verify_local_replay.py",
        "scope": "Bundled local replay of Lean 4.33.1 witness suite, leanchecker, #print axioms purity, and cross-receipt consistency (does not re-read external Hugging Face parquet shards, which are pinned by SHA-256 in results/corpus_manifest.json).",
        "lean_version": lean_ver,
        "lake_build_exit_code": p_build.returncode,
        "leanchecker_exit_code": p_chk.returncode,
        "theorems_checked": len(parsed_axioms),
        "expected_theorems": len(qualified),
        "all_theorems_present": len(parsed_axioms) == len(qualified),
        "standard_axioms_only": len(nonstandard) == 0,
        "nonstandard_axioms": nonstandard,
        "lean_files_verified": lean_files_verified,
        "receipt_checks": receipt_checks,
        "all_checks_passed": (
            p_build.returncode == 0
            and p_chk.returncode == 0
            and len(parsed_axioms) == len(qualified)
            and len(nonstandard) == 0
            and all(x["sha256_match"] and x["no_sorry_or_admit"] for x in lean_files_verified)
            and all(v for v in receipt_checks.values() if isinstance(v, bool))
        ),
    }
    dest = REPO / "results/local_lean_and_receipt_audit.json"
    dest.write_text(json.dumps(out, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({
        "all_checks_passed": out["all_checks_passed"],
        "theorems_checked": out["theorems_checked"],
        "standard_axioms_only": out["standard_axioms_only"],
        "pop_weighted_pct": pop_weighted_pct,
    }, indent=2))
    return 0 if out["all_checks_passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
