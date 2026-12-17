# Release Checklist — KernelHackAudit (`v1.1.0`)

All files for **KernelHackAudit `v1.1.0`** are verified against `SHA256SUMS`, Lean 4.33.1 (`results/local_lean_and_receipt_audit.json`), and Rule 18 manuscript/figure checks.

- **Version & DOIs:** `v1.1.0` (`https://doi.org/10.5281/zenodo.25327826`, linked under Concept DOI `https://doi.org/10.5281/zenodo.25271842`; historical `v1.0.0`: `https://doi.org/10.5281/zenodo.25271843`).
- **Repository:** `https://github.com/hamiltoneyeinc/kernel-hack-audit` (MIT License).
- **Release page:** `https://hamiltoneyeinc.github.io/posts/kernel-hack-audit-20261216/`.

## 1. Local Verification (Zero Network Calls)

Run from the repository root to verify all file digests and local receipts:

```bash
bash launch/launch_kernel_hack_audit.sh --verify
```

## 2. Publishing `v1.1.0`

1. Tag and push `v1.1.0` on `hamiltoneyeinc/kernel-hack-audit` (preserving `v1.0.0`), keeping all tracked files referenced by `SHA256SUMS` intact.
2. Publish Zenodo `v1.1.0` via linked `actions/newversion` under Concept DOI `10.5281/zenodo.25271842` with `paper/paper.pdf` and `kernel-hack-audit-v1.1.0-zenodo.zip`.
3. Sync `site-update-kernel-hack-audit/posts/kernel-hack-audit-20261216/` to `hamiltoneyeinc.github.io` and confirm HTTP 200 and matching PDF SHA-256 across GitHub, Zenodo, and the website.

## 3. Manual Announcement Drafts (Never Auto-Posted)

- X visual thread draft: `launch/draft_x_thread.md` (attach `launch/proof_card_kernel_hack_audit.png`).
- Hacker News draft: `launch/draft_show_hn.md`.
- Lean Zulip draft: `launch/draft_lean_zulip.md`.
