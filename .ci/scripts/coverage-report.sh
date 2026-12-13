#!/usr/bin/env bash
# coverage-report.sh - canonical coverage report builder (shared by the
# GitHub test workflow and the GitLab test job). Assumes the tree was
# built with coverage instrumentation
#   make CFLAGS='-std=gnu11 -O1 -g --coverage' LDFLAGS='--coverage'
# and the test suite has run against ./sysref.
#
# Outputs (all required unless marked best effort):
#   coverage-summary.txt   one-line metrics (gcovr --print-summary);
#                          also feeds the GitLab coverage regex and the
#                          PR comment
#   coverage.html          HTML report (gcovr --html-details writes
#                          coverage.html plus coverage.html.* pages)
#   coverage.xml           Cobertura report (GitLab coverage_report)
#   coverage.txt           detailed text report (best effort: flag
#                          names moved across gcovr versions)
#
# gcovr flag compatibility: --txt-metrics and --xml cobertura exist only
# in recent gcovr; older versions answer with --txt and --xml. Each
# form is tried with its fallback so one runner image (GitHub
# ubuntu-26.04) and another (Debian trixie tools image) both pass.
# Run through bash explicitly: API pushes create mode 100644 files.
set -euo pipefail
cd "$(dirname "$0")/../.."

command -v gcovr >/dev/null 2>&1 || {
    echo "gcovr not found: install it (apt-get install gcovr," \
         "or pipx install gcovr)" >&2
    exit 3
}
gcovr --version | head -1

ROOT_ARGS=(--root . --filter src/)

# 1. summary: stable flag since gcovr 5, required (coverage regex)
gcovr "${ROOT_ARGS[@]}" --print-summary | tee coverage-summary.txt

# 2. HTML report: required artifact
gcovr "${ROOT_ARGS[@]}" \
    --html-details coverage.html --html-title "sysref coverage" \
    -o coverage.html

# 3. Cobertura XML: required for the GitLab coverage report
if ! gcovr "${ROOT_ARGS[@]}" --xml cobertura -o coverage.xml 2>/dev/null; then
    gcovr "${ROOT_ARGS[@]}" --xml -o coverage.xml
fi

# 4. detailed text: best effort, flag renamed across gcovr versions
rm -f coverage.txt
if ! gcovr "${ROOT_ARGS[@]}" --txt-metrics -o coverage.txt 2>/dev/null; then
    gcovr "${ROOT_ARGS[@]}" --txt -o coverage.txt || {
        echo "coverage-report: no detailed text form available on this" \
             "gcovr; skipped (summary and HTML stand)"
        rm -f coverage.txt
    }
fi

echo "coverage-report: wrote coverage-summary.txt, coverage.html,"
echo "  coverage.xml, coverage.txt (when supported)"
