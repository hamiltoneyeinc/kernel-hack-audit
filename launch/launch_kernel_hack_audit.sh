#!/usr/bin/env bash
# Verification and Release Helper for KernelHackAudit (v1.1.0, MIT)
# Default (--verify / --dry-run): zero network calls; validates SHA256SUMS,
# local Lean/receipt audit JSON, CITATION.cff, and Zenodo metadata consistency.
# Historical v1.0.0 bootstrap was completed at tag v1.0.0 (DOI 10.5281/zenodo.25271843).
# v1.1.0 updates are published on the existing hamiltoneyeinc/kernel-hack-audit
# repository via annotated tag v1.1.0 and Zenodo linked actions/newversion
# (DOI 10.5281/zenodo.25327826; Concept DOI 10.5281/zenodo.25271842).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION="1.1.0"
DOI="10.5281/zenodo.25327826"
CONCEPT_DOI="10.5281/zenodo.25271842"

MODE="verify"
for arg in "$@"; do
  case "$arg" in
    --verify|--dry-run) MODE="verify" ;;
    -h|--help)
      echo "Usage: $0 [--verify | --dry-run]"
      exit 0
      ;;
    *) echo "ERROR: Unknown argument: $arg (use --verify or --dry-run)" >&2; exit 2 ;;
  esac
done

echo "=== [1/2] Verifying in-tree SHA256SUMS (${KIT_DIR}) ==="
(cd "$KIT_DIR" && sha256sum --strict -c SHA256SUMS >/dev/null)
echo "SHA256SUMS: PASS ($(wc -l < "$KIT_DIR/SHA256SUMS") files)"

echo "=== [2/2] Verifying v${VERSION} metadata & local audit receipt ==="
python3 - "$KIT_DIR" "$VERSION" "$DOI" "$CONCEPT_DOI" <<'PY'
import json, sys
from pathlib import Path

root, ver, doi, cdoi = Path(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
audit = json.loads((root / "results/local_lean_and_receipt_audit.json").read_text())
assert audit["all_checks_passed"] is True, "local_lean_and_receipt_audit.json failed"
assert audit["theorems_checked"] == 47 and audit["standard_axioms_only"] is True
zmeta = json.loads((root / "zenodo.json").read_text())
assert zmeta["version"] == ver, f"zenodo.json version mismatch: {zmeta.get('version')}"
cff = (root / "CITATION.cff").read_text()
assert f'version: "{ver}"' in cff and doi in cff, "CITATION.cff version/DOI mismatch"
readme = (root / "README.md").read_text()
assert doi in readme and cdoi in readme, "README.md DOI/Concept DOI mismatch"
print(f"Metadata & local replay audit: PASS (v{ver}, DOI {doi}, Concept {cdoi})")
PY
echo "=== VERIFY COMPLETE (ZERO NETWORK CALLS) ==="
