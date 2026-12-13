#!/usr/bin/env python3
"""Structural harness for sysref.

Checks the committed structure without a compiler:

  manifest  MANIFEST.md lists every file of the repository as a
            table (always runs); generated files (build objects,
            coverage outputs, .ci/baselines, .ci/reports) are
            excluded by design.
  project   sysref structural checks: Makefile SRC entries exist,
            every src/*.c is built, the workflow and GitLab CI
            files exist, the required phase-0 files are present.

Platform semantics (compilation, analyzer verdicts, man-page
behavior) stay with the platform build, the test suite and the CI
analysis jobs. Usage:
  python3 tools/sysref_check/harness.py [--root DIR] [--selftest]
"""
import argparse
import re
import sys
from pathlib import Path

SKIP_DIRS = {".git", "__pycache__", ".venv", "coverage"}
SKIP_PREFIXES = (".ci/baselines/", ".ci/reports/")
SKIP_NAMES = {"sysref", "coverage.txt", "coverage-summary.txt"}
SKIP_SUFFIXES = (".o", ".a", ".gcda", ".gcno", ".swp")
MANIFEST_ROW_RE = re.compile(r"^\|\s*`([^`]+)`")
SRC_RE = re.compile(r"^SRC\s*(?::=|\?=|\=)\s*(.+)$", re.MULTILINE)


def repo_root() -> Path:
    return Path(__file__).resolve().parents[2]


def skip_file(rel: str, name: str) -> bool:
    if rel.startswith(SKIP_PREFIXES):
        return True
    if name in SKIP_NAMES or name.endswith(SKIP_SUFFIXES):
        return True
    if name.startswith("coverage.html"):
        return True
    return False


def walk_files(root: Path) -> list:
    """Every file under root, excluding build and cache directories."""
    out = []
    for p in sorted(root.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(root)
        if any(part in SKIP_DIRS for part in rel.parts):
            continue
        if skip_file(rel.as_posix(), p.name):
            continue
        out.append(p)
    return out


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def check_manifest(root: Path) -> tuple:
    """MANIFEST.md lists every file of the tree. Runs in every phase."""
    info: list = []
    problems: list = []
    mf = root / "MANIFEST.md"
    if not mf.is_file():
        problems.append(
            "manifest: no MANIFEST.md at the root "
            "(one table row per file: backticked path, "
            "short description)")
        return info, problems
    listed = []
    for line in read_text(mf).splitlines():
        m = MANIFEST_ROW_RE.match(line.strip())
        if m:
            listed.append(m.group(1))
    actual = [p.relative_to(root).as_posix() for p in walk_files(root)]
    missing = [a for a in actual if a not in listed]
    ghosts = [l for l in listed if l not in actual]
    for a in missing:
        problems.append(f"manifest: {a} not listed in MANIFEST.md")
    for g in ghosts:
        problems.append(f"manifest: MANIFEST.md lists {g}, which does not exist")
    info.append(f"manifest: {len(actual) - len(missing)}/{len(actual)}"
                f" file(s) listed, {len(ghosts)} ghost entry(ies)")
    return info, problems


def check_project(root: Path) -> tuple:
    """sysref structural checks; all artifacts ship in phase 0."""
    info: list = []
    problems: list = []
    for rel in ("Makefile", "README.md", "LICENSE", "tests/test.sh",
                ".gitlab-ci.yml", ".pre-commit-config.yaml",
                ".github/workflows/lint.yml",
                ".github/workflows/analyse.yml",
                ".github/workflows/test.yml",
                ".ci/scripts/run-analysis.sh",
                ".ci/scripts/coverage-report.sh"):
        if not (root / rel).is_file():
            problems.append(f"project: required file {rel} missing")
    makefile = read_text(root / "Makefile")
    m = SRC_RE.search(makefile)
    src_dir = root / "src"
    built: list = []
    if m:
        built = [t for t in m.group(1).split() if t.endswith(".c")]
    else:
        problems.append("project: Makefile defines no SRC variable")
    for cfile in sorted(src_dir.glob("*.c")) if src_dir.is_dir() else []:
        rel = f"src/{cfile.name}"
        if rel not in built:
            problems.append(f"project: {rel} exists but is not in Makefile SRC")
    for entry in built:
        if not (root / entry).is_file():
            problems.append(f"project: Makefile SRC entry {entry} does not exist")
    info.append(f"project: Makefile builds {len(built)} source file(s)")
    cc = re.search(r"^CC\s*\?=\s*(\S+)", makefile, re.MULTILINE)
    if cc:
        info.append(f"project: compiler default is {cc.group(1)} (overridable)")
    return info, problems


def run_checks(root: Path) -> tuple:
    info, problems = check_manifest(root)
    i2, p2 = check_project(root)
    return info + i2, problems + p2


def selftest() -> None:
    import tempfile

    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "src").mkdir(parents=True)
        (root / "src/a.c").write_text("int a;", encoding="utf-8")
        (root / "Makefile").write_text(
            "SRC := src/a.c\n", encoding="utf-8")
        (root / "tests").mkdir()
        (root / "tests/test.sh").write_text(":", encoding="utf-8")
        (root / "MANIFEST.md").write_text(
            "# MANIFEST\n\n"
            "| File | Role |\n"
            "| ---- | ---- |\n"
            "| `MANIFEST.md` | manifest. |\n"
            "| `Makefile` | build. |\n"
            "| `src/a.c` | file a. |\n"
            "| `tests/test.sh` | suite. |\n", encoding="utf-8")
        # A minimal tree without the phase-0 artifacts is fine for the
        # manifest check; the project check reports them, so the
        # selftest asserts on the manifest part only.
        _, problems = run_checks(root)
        assert not any(p.startswith("manifest:") for p in problems), problems

        (root / "src/b.c").write_text("int b;", encoding="utf-8")
        _, problems = run_checks(root)
        assert any("b.c not listed" in p for p in problems), problems

        (root / "src/b.c").unlink()
        mf = root / "MANIFEST.md"
        mf.write_text(mf.read_text(encoding="utf-8")
                      + "| `gone.c` | ghost |\n", encoding="utf-8")
        _, problems = run_checks(root)
        assert any("gone.c" in p for p in problems), problems

        # an unlisted generated file must NOT be a manifest problem
        (root / ".ci").mkdir()
        (root / ".ci" / "reports").mkdir()
        (root / ".ci" / "reports" / "x.log").write_text("", encoding="utf-8")
        (root / "sysref").write_bytes(b"\x7fELF")
        _, problems = run_checks(root)
        assert not any("reports/x.log" in p for p in problems), problems
        assert not any("`sysref`" in p for p in problems), problems

    print("harness.py: selftest OK")


def main(argv: list) -> int:
    ap = argparse.ArgumentParser(
        description="Structural checks (manifest coverage first).")
    ap.add_argument("--root", default=str(repo_root()),
                    help="repository root (default: auto-detected)")
    ap.add_argument("--selftest", action="store_true",
                    help="run the built-in asserts and exit")
    args = ap.parse_args(argv)
    if args.selftest:
        selftest()
        return 0
    info, problems = run_checks(Path(args.root).resolve())
    for line in info:
        print(f"harness: {line}")
    for p in problems:
        print(f"harness: ERROR: {p}", file=sys.stderr)
    if problems:
        print(f"harness: {len(problems)} problem(s)", file=sys.stderr)
        return 1
    print("harness: checks OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
