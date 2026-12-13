#!/usr/bin/env bash
# run-analysis.sh - canonical analyser runner with baselines (shared by
# the GitHub analyse workflow and the GitLab analyse job; ci-reference
# section 6: same host-agnostic script, the two systems only wire it).
#
# Usage: bash .ci/scripts/run-analysis.sh TOOL
#   TOOL in: cppcheck | fanalyzer | clang | semgrep
#
# Exit codes:
#   0   clean, or only baseline-tolerated findings
#   1   NEW findings versus the committed baseline
#   10  no baseline existed; the baseline file was generated under
#       .ci/baselines/ and must be committed (the GitHub workflow
#       commits it itself; the GitLab job pushes it or uploads it)
#
# Baseline semantics (setup-new-project skill, section 3.5): the baseline
# snapshots existing findings so only NEW ones fail; every tolerated
# finding is a backlog item. Regenerate as fixes progress. The baseline
# file is host-keyed through SYSREF_BASELINE_SUFFIX (empty on GitHub,
# ".gitlab" in the GitLab mirror job): analyser versions differ per
# runner image and a shared file would false-fail on either side.
#
# Run through bash explicitly: API pushes create mode 100644 files.
set -u
cd "$(dirname "$0")/../.." || exit 3

TOOL="${1:?usage: run-analysis.sh TOOL (cppcheck|fanalyzer|clang|semgrep)}"
REPORTS=".ci/reports"
BASELINES=".ci/baselines"
mkdir -p "$REPORTS" "$BASELINES"

case "$TOOL" in
cppcheck)
    command -v cppcheck >/dev/null 2>&1 || { echo "cppcheck not found" >&2; exit 3; }
    cppcheck --enable=warning,performance,portability --inline-suppr \
        --std=c11 --suppress=missingIncludeSystem \
        --template='{file}:{line}: {severity}: {id}: {message}' \
        src/ >"$REPORTS/$TOOL.log" 2>&1 || true
    # key: id | file | message (line-insensitive: findings resurface
    # per symbol, not per shifted line number)
    sed -n 's#^\(src/[^:]*\):[0-9]*: [a-z]*: \([^:]*\): \(.*\)$#\2 | \1 | \3#p' \
        "$REPORTS/$TOOL.log" | sort -u >"$REPORTS/$TOOL.norm"
    ;;
fanalyzer)
    command -v gcc >/dev/null 2>&1 || { echo "gcc not found" >&2; exit 3; }
    : >"$REPORTS/$TOOL.log"
    for f in src/*.c; do
        gcc -std=gnu11 -O1 -Wall -Wextra -fanalyzer \
            -c "$f" -o /dev/null >>"$REPORTS/$TOOL.log" 2>&1 || true
    done
    # key: warning class | file | message (first line)
    sed -n 's#^\(src/[^:]*\):[0-9]*:[0-9]*: warning: \(.*\)\(\[[-Wa-zA-Z0-9=]*\]\)$#\3 | \1 | \2#p' \
        "$REPORTS/$TOOL.log" | sed 's# *$##' | sort -u >"$REPORTS/$TOOL.norm"
    ;;
clang)
    command -v clang >/dev/null 2>&1 || { echo "clang not found" >&2; exit 3; }
    clang --analyze -Xanalyzer -analyzer-output=text -std=gnu11 \
        src/*.c >"$REPORTS/$TOOL.log" 2>&1 || true
    sed -n 's#^\(src/[^:]*\):[0-9]*:[0-9]*: warning: \(.*\)$#\1 | \2#p' \
        "$REPORTS/$TOOL.log" | sort -u >"$REPORTS/$TOOL.norm"
    ;;
semgrep)
    command -v semgrep >/dev/null 2>&1 || { echo "semgrep not found" >&2; exit 3; }
    semgrep --config p/c --config p/secrets --no-git-ignore \
        --json --json-output "$REPORTS/$TOOL.json" \
        src/ tests/ >"$REPORTS/$TOOL.log" 2>&1 || true
    command -v jq >/dev/null 2>&1 || { echo "jq not found" >&2; exit 3; }
    jq -r '.results[] | (.check_id + " | " + .path + " | " + (.extra.message | split("\n")[0]) )' \
        "$REPORTS/$TOOL.json" 2>/dev/null | sort -u >"$REPORTS/$TOOL.norm" || true
    ;;
*)
    echo "unknown tool: $TOOL" >&2
    exit 3
    ;;
esac

BASELINE="$BASELINES/$TOOL${SYSREF_BASELINE_SUFFIX:-}.txt"
[ -s "$REPORTS/$TOOL.norm" ] || : >"$REPORTS/$TOOL.norm"
if [ ! -f "$BASELINE" ]; then
    cp "$REPORTS/$TOOL.norm" "$BASELINE"
    echo "run-analysis: $TOOL: no committed baseline;"
    echo "  generated $BASELINE ($(wc -l <"$BASELINE") finding(s));"
    echo "  commit it so only NEW findings fail"
    exit 10
fi
sort -u "$BASELINE" >"$REPORTS/$TOOL.baseline.sorted"
NEW="$(comm -13 "$REPORTS/$TOOL.baseline.sorted" "$REPORTS/$TOOL.norm")"
if [ -n "$NEW" ]; then
    echo "run-analysis: $TOOL: NEW findings versus the baseline:"
    printf '%s\n' "$NEW"
    echo "  fix them, or regenerate $BASELINE if tolerated"
    exit 1
fi
echo "run-analysis: $TOOL: no new findings"
exit 0
