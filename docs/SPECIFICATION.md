# sysref specification

Single source of truth for what sysref is and must do. Derived from
README.md at the phase-0 CI bootstrap; when scope changes, update this
file in the same commit as the code, with the FR number in the commit
message. Never build a feature that is not in it.

## 1. Identity

sysref answers "what is the exact syntax of X?" for AI coding agents
by extracting the smallest useful fragment from documentation already
installed on the host. Single static C11 binary, no dependencies, no
database, no network. The native tool chain (man, /usr/share/doc,
system headers) is authoritative: sysref never re-implements man's
discovery or rendering.

## 2. Functional requirements (FR)

- FR-1 man source (default): resolve a query against native man pages
  via `man -w`, probing candidate page names most-specific first
  (`cmd-sub-op`, `cmd-sub`, `cmd`), render with `man --no-hyphenation
  --no-justification -l PATH` under `LC_ALL=C`, extract the smallest
  fragment that answers the query.
- FR-2 Query priority order (man): bare `command` returns SYNOPSIS plus
  a single-line map of the page's real top-level headings (verbatim,
  de-duplicated, one logical line); a specific query returns only its
  fragment and never the map.
- FR-3 Option entries are alias-aware (`-r` and `--recursive` both hit
  the `-r, --recursive` entry, sibling cluster included); bundled short
  options (`-rin`) decompose only when every letter is a real option.
- FR-4 Named-section lookup (`grep exit status`), subcommand grammar
  resolution (`ip link set` resolves to `ip-link(8)`).
- FR-5 A no-match returns one compact line plus available headings;
  option-looking queries additionally list up to five real nearby
  option names from the page, never invented.
- FR-6 doc source (`--source doc`): read installed package documentation
  (plain text, README/FAQ/INTRO, .txt, .md, .html via a local tag
  stripper; no PDF/XML). Bare package query returns the doc-file map;
  term queries return the smallest complete paragraph matching the
  most terms. Package-manager-assisted resolution is optional. A failed
  man lookup is never rerouted to another source.
- FR-7 headers source (`--source headers`): read C/C++ system headers
  for declaration blocks; include root resolved dynamically (xcrun on
  macOS, /usr/include elsewhere); headers named with or without .h and
  with subdirectories; bare header query shows include-guard plus
  excerpt.
- FR-8 Token budget: targets bare synopsis 20-150, focused option
  40-200, named section 50-300, command explanation 50-250; the
  authoritative fragment is never trimmed, optional ranges append whole
  lines only while ceil(bytes/4) stays <= 800; whole sections capped at
  ~250 tokens.
- FR-9 CLI: `sysref QUERY [SECTION]`, `-s N` numeric man section,
  `--source man|doc|headers`, `--stats` (token metrics on stderr),
  `--bench`. Exit codes: 0 match, 1 no page or render failure, 2 usage
  error.
- FR-10 MCP stdio transport (`--mcp`): JSON-RPC 2.0, Content-Length
  framed; methods initialize, ping, tools/list, tools/call,
  notifications/initialized.
- FR-11 webMCP HTTP transport (`--http[=ADDR]` / `--web[=ADDR]`):
  JSON-RPC over HTTP POST with bearer-key auth from the config file
  (first APIKEY= line wins; comments and blanks ignored; mode 0600,
  never overwritten by the installer). Responses: 401 missing/wrong
  key, 405 non-POST, 400 malformed.
- FR-12 Exactly three MCP tools: `man(query, section?, legacy source?)`,
  `doc(query)`, `api(symbol?, header?, at least one required)`. CLI and
  MCP output are byte-identical for the same query.

## 3. Non-functional requirements (NFR)

- NFR-1 Security: no shell is ever invoked; subprocesses run via
  execvp with an argv array; queries containing shell metacharacters
  (and SQL-injection- or XSS-shaped input) cannot execute anything
  (test-covered). No network calls from the binary.
- NFR-2 Portability: POSIX-portable C, -std=gnu11, clang-clean; static
  link by default on Linux/BSD, dynamic on macOS (override STATIC=1);
  man implementation probed once at runtime (man-db flags when
  accepted, BSD/macOS-compatible calls otherwise).
- NFR-3 Size discipline: features are judged by returned tokens and
  binary size (the doc source cost +0.9%); no database, no index, no
  embeddings, no AI summaries.
- NFR-4 Build: requires only a C compiler; `make` builds ./sysref,
  `make test` runs the suite (217 tests, requires man-db + curl
  and real man pages), `make bench` prints the benchmark table.
- NFR-5 Manifest discipline: MANIFEST.md at the root lists every file;
  the coverage check (tools/sysref_check/harness.py) fails when a file
  is missing from it; every file addition/deletion/move edits
  MANIFEST.md in the same commit.
- NFR-6 CI: GitHub Actions (lint, analyse, test, ai-analysis) on every
  pull request and push to Master; an optional GitLab CI pipeline
  (shipped .gitlab-ci.yml) reusing the same canonical .ci/scripts.
  Analysis findings are baseline-keyed; only NEW findings fail; every
  tolerated finding is a backlog item. CI green is part of the
  definition of done.

## 4. Out of scope

- Reading or generating PDF/XML documentation.
- Databases, indexes, embeddings, AI summaries.
- Any network fetch of documentation.
- Man page rendering of its own (native man stays authoritative).
