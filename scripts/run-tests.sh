#!/usr/bin/env bash
# run-tests.sh - local launcher: the same checks as CI, from a clean
# clone, no CI host required (ci-reference section 3.5: build.sh
# mirrors the CI job).
#
# Usage: bash scripts/run-tests.sh [--analysis] [--coverage]
#   (default: lint + build + test suite)
#   --analysis  additionally run the four analysers against baselines
#   --coverage   build instrumented and produce the gcovr report
#
# Every step prints its own header and stops at the first failure.
# Run through bash explicitly: API pushes create mode 100644 files.
set -euo pipefail
cd "$(dirname "$0")/.."

do_analysis=0
do_coverage=0
for arg in "$@"; do
    case "$arg" in
    --analysis) do_analysis=1 ;;
    --coverage) do_coverage=1 ;;
    *)
        echo "unknown option: $arg" >&2
        echo "usage: bash scripts/run-tests.sh [--analysis] [--coverage]" >&2
        exit 2
        ;;
    esac
done

step() {
    echo ""
    echo "=== $1 ==="
}

step "harness (manifest and project checks)"
python3 tools/sysref_check/harness.py --selftest
python3 tools/sysref_check/harness.py

step "shell syntax (bash -n on every .sh)"
rc=0
while IFS= read -r sh; do
    bash -n "$sh" || rc=1
done < <(find . -type f -name '*.sh' -not -path './.git/*' | sort)
if [ "$rc" -ne 0 ]; then
    echo "FAIL: syntax errors above" >&2
    exit 1
fi

if command -v shellcheck >/dev/null 2>&1; then
    step "shellcheck (error gate, same bar as CI)"
    rc=0
    while IFS= read -r sh; do
        shellcheck --severity=error "$sh" || rc=1
    done < <(find . -type f -name '*.sh' -not -path './.git/*' | sort)
    if [ "$rc" -ne 0 ]; then
        echo "FAIL: shellcheck errors above" >&2
        exit 1
    fi
else
    echo "SKIP: shellcheck not found (informational locally;"
    echo "  CI enforces it; apt-get install shellcheck to match)"
fi

if [ "$do_coverage" = "1" ]; then
    step "coverage-instrumented build"
    make clean
    make CFLAGS='-std=gnu11 -O1 -g --coverage -Wall -Wextra' LDFLAGS='--coverage'
else
    step "build"
    make clean
    make
fi

step "test suite (tests/test.sh)"
bash tests/test.sh

if [ "$do_coverage" = "1" ]; then
    step "coverage report"
    if ! command -v gcovr >/dev/null 2>&1; then
        echo "gcovr not found: install it (apt-get install gcovr," >&2
        echo "  or pipx install gcovr)" >&2
        exit 1
    fi
    bash .ci/scripts/coverage-report.sh
    echo ""
    cat coverage-summary.txt
fi

if [ "$do_analysis" = "1" ]; then
    step "analysis (cppcheck, gcc -fanalyzer, clang, semgrep)"
    missing=0
    for tool in cppcheck gcc clang semgrep; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "MISSING: $tool (analysis skipped)" >&2
            missing=1
        fi
    done
    if [ "$missing" -ne 0 ]; then
        echo "install the missing analysers, or rely on CI (the GitHub" >&2
        echo "analyse workflow and the GitLab analyse job run all four)" >&2
        exit 1
    fi
    rc=0
    for tool in cppcheck fanalyzer clang semgrep; do
        if ! bash .ci/scripts/run-analysis.sh "$tool"; then
            rc=1
        fi
    done
    if [ "$rc" -ne 0 ]; then
        echo "FAIL: new findings versus the baselines (details above)" >&2
        echo "  exit 10 means: no baseline yet, one was generated under" >&2
        echo "  .ci/baselines/ and must be committed" >&2
        exit 1
    fi
fi

echo ""
echo "run-tests: all requested steps passed"
