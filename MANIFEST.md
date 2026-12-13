# MANIFEST

One row per file, updated in the same commit as any file addition,
deletion or move (enforced by the structural harness,
`tools/sysref_check/harness.py`, run by the CI lint job and
`scripts/run-tests.sh`). Generated files (`.ci/baselines/`,
`.ci/reports/`, coverage outputs, build objects) are excluded from this
table by the same harness.

| File | Role |
| ---- | ---- |
| `MANIFEST.md` | this file manifest. |
| `LICENSE` | project license. |
| `Makefile` | build/test/bench/install targets. |
| `README.md` | project documentation: usage, results, MCP endpoints. |
| `PLAN.md` | delivery phases with per-item Done paragraphs. |
| `TODO.md` | steps in progress only. |
| `docs/SPECIFICATION.md` | single source of truth: requirements and constraints. |
| `docs/SYSREF-ARTICLE.md` | article on the sysref approach. |
| `docs/SYSREF-CONTEXT-REDUCTION.md` | context-reduction measurements. |
| `docs/SYSREF-TEST-REPORT.md` | test report of the reference suite. |
| `docs/sysref.1` | man page installed by `make install`. |
| `src/api.c` | `api` tool: C header symbol lookup. |
| `src/core.c` | resolution, rendering, extraction, budget. |
| `src/core.h` | core interface. |
| `src/json.c` | minimal JSON parser/emitter. |
| `src/json.h` | JSON interface. |
| `src/main.c` | CLI entry point and flag parsing. |
| `src/mcp.c` | MCP stdio + webMCP HTTP transports, config, benchmark. |
| `src/mcp.h` | MCP interface. |
| `tests/symbol_api.py` | symbol API test helper used by the suite. |
| `tests/test.sh` | the 217-test suite (bash). |
| `.gitignore` | build, coverage and CI working outputs. |
| `.agents/skills/sysref/SKILL.md` | working conventions for this repository. |
| `tools/sysref_check/harness.py` | structural harness: manifest coverage, structure checks. |
| `scripts/run-tests.sh` | local launcher mirroring the CI jobs. |
| `.pre-commit-config.yaml` | fast per-commit checks (also a CI lint job). |
| `.github/workflows/lint.yml` | GitHub CI lint: harness, shellcheck, pre-commit. |
| `.github/workflows/analyse.yml` | GitHub CI analysis: cppcheck, gcc -fanalyzer, clang analyzer, semgrep, zizmor; self-committing baselines. |
| `.github/workflows/test.yml` | GitHub CI tests + coverage report (gcovr) + PR comment. |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | structured bug report form with the reporting contract. |
| `.github/ISSUE_TEMPLATE/feature_request.yml` | structured feature request form. |
| `.github/ISSUE_TEMPLATE/config.yml` | issue template chooser config. |
| `.github/pull_request_template.md` | pull request template with the reporting contract. |
| `.gitlab-ci.yml` | GitLab CI root file: stages, variables, includes. |
| `.ci/tools.yml` | GitLab CI: tools image build job (registry is the cache). |
| `.ci/tools.Dockerfile` | tools image: pinned toolchain for lint, analysis, tests. |
| `.ci/lint.yml` | GitLab CI lint jobs: harness, shellcheck, pre-commit. |
| `.ci/analyse.yml` | GitLab CI analysis job (shared script with GitHub). |
| `.ci/test.yml` | GitLab CI test + coverage job (shared script with GitHub). |
| `.ci/scripts/run-analysis.sh` | canonical analyser runner with baselines (both hosts). |
| `.ci/scripts/coverage-report.sh` | canonical coverage report builder (both hosts). |
