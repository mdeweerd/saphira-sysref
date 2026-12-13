---
name: sysref
description: Working conventions for sysref (minimal local man-page,
  doc and header context for AI coding agents; single static C11
  binary, MCP stdio and webMCP HTTP). Load before any work on this
  repository: specification location, action log, TODO.md and
  PLAN.md discipline, git through the GitHub API, issues and work
  items, and sub-agent usage.
---

# Working conventions for sysref

Load and follow this file before touching anything in this repository.

## Locations

- Specification (single source of truth): docs/SPECIFICATION.md.
  Never build a feature that is not in it; when the scope changes,
  update it in the same commit as the code, with the FR number in
  the commit message.
- Plan and phasing: PLAN.md, with a short "Done" paragraph appended
  under each item as it is delivered.
- Steps in progress only: TODO.md. Update after each completed step,
  not at the end of the session; purge once done: completed work
  lives in the git history and in the action log. Anything not yet
  actionable goes to the issue tracker, not TODO.
- File manifest: MANIFEST.md at the root, a Markdown table with one
  row per file (backticked path, short description), updated in the
  same commit as any file addition, deletion or move. The harness
  (tools/sysref_check/harness.py) fails when a tree file is missing
  from it; it skips .ci/baselines/, .ci/reports/, coverage artifacts
  and the sysref binary by design.
- Local tooling: tools/sysref_check/harness.py (manifest coverage,
  project checks, --selftest) and scripts/run-tests.sh (lint + build
  + suite, optional --analysis and --coverage legs with install
  hints). No environment variables.
- CI: GitHub Actions in .github/workflows/ (lint.yml, analyse.yml,
  test.yml, ai-analysis.yml) on pull requests and pushes to Master;
  GitLab CI: thin root .gitlab-ci.yml including .ci/tools.yml,
  .ci/lint.yml, .ci/analyse.yml, .ci/test.yml, image defined in
  .ci/tools.Dockerfile; canonical scripts shared by both hosts in
  .ci/scripts/.

## Pinned references

- Analysers: cppcheck, gcc -fanalyzer, clang --analyze, semgrep
  (p/c + p/secrets), zizmor (--audit-level high), shellcheck
  (--severity=error gate). Versions move with the runner (GitHub
  ubuntu-26.04, pinned) and the tools image (Debian trixie); the
  .ci/baselines/ snapshots absorb the drift, only NEW findings fail.
- Baselines keyed line-insensitively (id | file | message); regenerate
  as tolerated findings get fixed.

## Commit discipline

- GitHub is primary: work lands through the GitHub API or a clone,
  branch ci-bootstrap for the CI bootstrap, then pull requests to
  Master. Verify every pushed file byte for byte after every push:
  the local git blob sha1 ({ printf 'blob %s\0' "$(wc -c < FILE)";
  cat FILE; } | sha1sum) must equal the SHA the API reports; binary
  or non-ASCII content is pushed base64-encoded and never retyped by
  hand into tool code.
- A GitLab mirror, when one is configured for this repository, is
  refreshed by re-pushing the full tree to Master after GitHub
  merges, one commit, base64 per-file encoding, blob ids verified
  after the push. GitLab never receives work first.
- Factual commit messages. Never leave completed work uncommitted
  "because it is only documentation": specification, plan, TODO and
  code all land in commits.
- Build and push in the same turn: a change that involves a build
  (the binary, the coverage report, the tools image) runs the build
  and pushes its output in the same turn as the change; never end a
  turn with a built deliverable unpushed, never push a change that
  leaves built artifacts stale.

## Repo hygiene (.gitignore)

- Build products (*.o, sysref), coverage artifacts (coverage.*,
  *.gcda, *.gcno), CI outputs (.ci/reports/) and editor swap files
  are gitignored. The check: the tree stays clean after a full
  scripts/run-tests.sh --coverage run; an untracked residue means a
  .gitignore entry is missing.

## Action log

- One entry per session (date, actor, goal, actions, files and
  objects touched, decisions, open questions, next step) on the
  action-log wiki page "saphira-sysref-Action-Log" of the
  maintainer's private project, outside this repository. Append
  only: never rewrite or delete a past entry. Update the page at
  the end of each session, and when a session spans phases, after
  each phase.

## Issues / work items

- GitHub issues on mdeweerd/saphira-sysref are the bug tracker: any
  problem or task not tracked in TODO.md or PLAN.md becomes an issue
  with a short factual title and labels (bug, feature, spec, infra,
  security, question), drafted per the reporting contract. When
  picked up, mirror it in TODO.md and reference the issue number in
  commits. A security finding is an issue with the security label,
  never a code comment that silently documents a weakness.

## Sub-agents

- Bounded written objectives (files, sections, checks); each
  sub-agent follows these same conventions and the main agent
  consolidates, commits and writes the action log entry; the action
  log states which sub-agent produced what.

## Development constraints (quick reference)

- No shell invocation: subprocesses run via execvp with an argv array
  only; a query is data, never a command line.
- No network in the binary; no database, no index, no AI summaries;
  native man and installed files stay authoritative.
- The authoritative fragment is never trimmed; budget rules are
  FR-8, whole lines only.
- Scripts land as mode 100644 (API pushes cannot set the exec bit):
  always run them through bash (bash scripts/run-tests.sh), never
  ./scripts/run-tests.sh.
- MANIFEST.md is edited in the same commit as any file addition,
  deletion or move; the harness enforces coverage.
- Analysis baselines are regenerated deliberately, never casually:
  each regeneration must shrink (findings fixed), and a regenerated
  baseline is a commit of its own with the finding list in the
  message.

## Definition of done

- The specification, plan and TODO exist and are committed; the
  pipeline is green end to end (lint, pre-commit, analysis,
  tests) on every run; the work is committed and pushed, TODO
  purged, the action log entry appended; and follow-up work is in
  TODO.md, in PLAN.md, or filed as an issue.
- The file manifest matches the tree: every file added, deleted
  or moved in the change has its MANIFEST.md edit in the same
  commit, and the scripted manifest coverage check (harness or
  CI lint job) passes.
- The tests of the delivered change ran with the task: the new
  or changed behavior is covered by a test that fails without
  it, the full local test run passes, and the CI tests are
  green. A red or missing test is a fix or a tracked issue;
  "it works" is not "it is tested".
- The failure analysis of the delivered change ran with the
  task: the ways the change can go wrong are enumerated and
  examined (edge cases and invalid or hostile input, error and
  partial-failure paths, repeated or concurrent execution, a
  missing or slow dependency, the setup's own documented
  pitfalls), and each identified failure mode is fixed before
  the task is called done or tracked as an issue naming the
  failure it covers. "It works" is not "it fails safely"; a
  failure mode neither fixed nor tracked keeps the task not
  done.
- The security audit of the delivered surface ran with the task:
  what it exposes, who may reach it, who must not (verified as a
  failing forbidden case), inputs validated, outputs escaped,
  data isolated. Its findings are a fix or a tracked issue;
  "it works" is not "it is safe".
