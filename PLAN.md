# Plan

Phase-based plan; each item gets a short Done paragraph appended when
delivered. Steps in progress live in TODO.md, not here.

## Phase 0 - CI bootstrap (this delivery)

Deliver the full CI and project-discipline scaffolding on branch
ci-bootstrap, merged to Master via pull request: GitHub Actions
workflows (lint, analyse, test, ai-analysis), GitLab CI pipeline
(thin root .gitlab-ci.yml + .ci/*.yml jobs + tools image), shared
canonical scripts (.ci/scripts/run-analysis.sh with self-committing
line-insensitive baselines, .ci/scripts/coverage-report.sh), structural
harness with MANIFEST coverage (tools/sysref_check/harness.py), local
launcher (scripts/run-tests.sh), pre-commit with non-modifying hooks
only, tracker templates (issue forms with the reporting contract, pull
request template), specification (docs/SPECIFICATION.md), this plan,
TODO.md, and the project skill (.agents/skills/sysref/SKILL.md).

Done: phase 0 delivered on branch ci-bootstrap as one commit; the
harness selftest passes locally and the manifest coverage matches the
tree; every pushed file verified byte for byte against the local blob
sha1. Acceptance: the lint workflow is green on the pull request; the
analyse workflow self-commits its four baselines to the branch and the
deciding re-run is green; the test workflow builds the
coverage-instrumented binary, passes the 217-test suite against real
man pages, uploads the gcovr report (coverage.html + coverage.txt +
coverage-summary.txt + coverage.xml) as an artifact and posts the
coverage comment on the pull request; the GitLab CI pipeline runs
the same scripts green with the tools image built once. The failure
analysis of the delivered scaffolding ran with the task: what can go
wrong (missing tool in the image, missing MISTRAL_API_KEY secret, fork
PR without secrets, baseline race on first run, API pushes creating
mode 100644 scripts, event injection into run blocks) is enumerated
and each failure mode is either fixed in the design (bash invocation
that ignores the mode bit, embedded analysis script, GITHUB_EVENT_PATH
reads, PIPESTATUS capture, smoke-checks in the Dockerfile, explicit
error naming the missing secret) or tracked in TODO.md / the issue
tracker. The security pass ran with the task: no event data reaches a
run block, tokens travel only in the environment, the bot comment
identity is pinned, secrets scanning requested on the repository.

## Later / on demand

- Regenerate the analysis baselines as tolerated findings get fixed
  (each regeneration shrinks the backlog; the baseline files carry the
  remaining items).
- Add CI matrix legs for other man implementations (BSD/macOS) when
  cross-platform CI becomes relevant.
- Man-page installation of docs/sysref.1 in the CI test job (make
  install smoke) once an install target needs coverage.
