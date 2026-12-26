#!/usr/bin/env python3
"""QML source gate.

Decides whether the repository's QML is syntactically valid, and keeps that
verdict separate from "a Qt/Quickshell module is not installed here".

Why this exists: qmllint's exit code cannot be trusted. On distro Qt 6.4 it
exits non-zero for a perfectly valid file because of a packaging warning
("Failed to find the following builtins"), and it reports every Quickshell
import as unresolved on a machine without Quickshell. Gating on its exit code
therefore either fails everywhere or, when skipped, validates nothing.

Verdicts, per file:

  source failure  qmlformat cannot parse the file, or qmllint reports a parse
                  error. Always fails the gate. Independent of installed
                  modules: qmlformat parses without resolving imports.
  dependency      an import did not resolve (Quickshell, qs, QtQuick, ...) or
                  qmllint reported a packaging problem. Reported, never fails.
                  Semantic lint results for such files are not meaningful and
                  are not evaluated.
  semantic        any other qmllint diagnostic on a file whose imports all
                  resolved. Informational by default; fails with --strict.

Exit codes: 0 pass, 1 source failure, 2 the gate itself is not trustworthy
(required tool missing, or the built-in canary fixtures were misclassified).
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIXTURES = ROOT / "tests" / "fixtures" / "qml"
DEFAULT_ROOTS = [
    ROOT / "onyx" / "shell",
    ROOT / "onyx" / "greeter",
    ROOT / "onyx" / "installer",
]

EXIT_OK, EXIT_SOURCE, EXIT_TOOLING = 0, 1, 2

TOOL_DIRS = ("/usr/lib/qt6/bin", "/usr/lib/qt/bin", "/usr/lib64/qt6/bin")
FORMAT_NAMES = ("qmlformat", "qmlformat6", "qmlformat-qt6")
LINT_NAMES = ("qmllint", "qmllint6", "qmllint-qt6")

# qmllint lines that mean "the source does not parse".
SYNTAX_RE = re.compile(r"Expected token|Unexpected token|Syntax error|\[syntax\]", re.I)
# qmllint lines that mean "an import or the Qt installation is incomplete".
MODULE = r"\w+(?:\.\w+)*"
IMPORT_FAILED_RE = re.compile(rf"Failed to import ({MODULE})")
IMPORT_MODULE_RE = re.compile(rf'importing module "({MODULE})"')
NOT_INSTALLED_RE = re.compile(rf'module "({MODULE})" is not installed')
DEPENDENCY_HINTS = (
    "Failed to find the following builtins",
    "Warnings occurred while importing",
    "Did you add all import paths",
    "[import]",
)
DIAGNOSTIC_START_RE = re.compile(r"^(Warning|Error|Info)\b")
# qmllint 6.4 prints parse errors as bare "file:line:col: message" lines.
FILE_LOCATION_RE = re.compile(r"^[^\s:][^:]*:\d+:\d+:")
ANSI_RE = re.compile(r"\x1b\[[0-9;]*m")


class ToolingError(Exception):
    """The gate cannot produce a trustworthy verdict."""


@dataclass
class Tools:
    fmt: str | None
    lint: str | None


@dataclass
class FileResult:
    path: Path
    syntax: list[str] = field(default_factory=list)
    modules: set[str] = field(default_factory=set)
    dependency_noise: bool = False
    semantic: list[str] = field(default_factory=list)

    @property
    def dependency_limited(self) -> bool:
        # Packaging warnings (dependency_noise) are ignored; only an import
        # that failed to resolve makes semantic results meaningless.
        return bool(self.modules)


def find_tool(names: tuple[str, ...], override_var: str) -> str | None:
    """Locate a Qt tool. $QMLFORMAT / $QMLLINT override discovery; the value
    "none" (or empty) declares the tool absent."""
    override = os.environ.get(override_var)
    if override is not None:
        return None if override.strip().lower() in ("", "none") else override
    for name in names:
        found = shutil.which(name)
        if found:
            return found
    for directory in TOOL_DIRS:
        for name in names:
            candidate = Path(directory) / name
            if candidate.is_file() and os.access(candidate, os.X_OK):
                return str(candidate)
    return None


def run(command: list[str]) -> subprocess.CompletedProcess[str]:
    env = dict(os.environ)
    env.setdefault("QT_QPA_PLATFORM", "offscreen")
    try:
        return subprocess.run(
            command, capture_output=True, text=True, env=env, timeout=120
        )
    except subprocess.TimeoutExpired as error:
        raise ToolingError(f"{Path(command[0]).name} timed out on {command[-1]}") from error


def split_diagnostics(text: str) -> list[str]:
    blocks: list[list[str]] = []
    for line in ANSI_RE.sub("", text).splitlines():
        if DIAGNOSTIC_START_RE.match(line) or FILE_LOCATION_RE.match(line):
            blocks.append([line])
        elif blocks:
            blocks[-1].append(line)
    return ["\n".join(block) for block in blocks]


def first_line(block: str) -> str:
    return block.splitlines()[0].strip()


def analyze(path: Path, tools: Tools) -> FileResult:
    result = FileResult(path)

    format_message: str | None = None
    if tools.fmt:
        # qmlformat parses without resolving imports, so its exit code is a
        # pure syntax verdict. Output is discarded; the file is not modified.
        proc = run([tools.fmt, str(path)])
        if proc.returncode != 0:
            messages = [
                ANSI_RE.sub("", line).strip()
                for line in proc.stderr.splitlines()
                if "Error" in line or "Expected" in line
            ]
            format_message = messages[0] if messages else f"qmlformat exited {proc.returncode}"

    if tools.lint:
        proc = run([tools.lint, str(path)])
        for block in split_diagnostics(proc.stdout + proc.stderr):
            head = first_line(block)
            module_hits = (
                IMPORT_FAILED_RE.findall(block)
                + IMPORT_MODULE_RE.findall(block)
                + NOT_INSTALLED_RE.findall(block)
            )
            if module_hits:
                result.modules.update(module_hits)
            elif any(hint in block for hint in DEPENDENCY_HINTS):
                result.dependency_noise = True
            elif SYNTAX_RE.search(head) or head.startswith("Error"):
                if not any(head in existing for existing in result.syntax):
                    result.syntax.append(head)
            elif not head.startswith("Info"):
                result.semantic.append(head)

    # qmllint's message carries a clean file:line:col; fall back to qmlformat's
    # verdict when qmllint is absent or did not flag the parse error itself.
    if format_message and not result.syntax:
        result.syntax.append(format_message)
    return result


def run_canaries(tools: Tools) -> None:
    """Prove the gate can tell the three situations apart on known fixtures."""
    expectations = (
        ("valid.qml", False),
        ("syntax-error.qml", True),
        ("missing-module.qml", False),
    )
    problems: list[str] = []
    results = {}
    for name, expect_syntax in expectations:
        fixture = FIXTURES / name
        if not fixture.is_file():
            raise ToolingError(f"canary fixture missing: {fixture}")
        results[name] = analyze(fixture, tools)
        if bool(results[name].syntax) != expect_syntax:
            problems.append(
                f"{name}: expected {'a syntax error' if expect_syntax else 'valid syntax'}, "
                f"got {results[name].syntax or 'none'}"
            )
    if tools.lint and "OnyxGateNoSuchModule" not in results["missing-module.qml"].modules:
        problems.append(
            "missing-module.qml: the unresolved import was not classified as a "
            "dependency problem, so missing modules would be misreported"
        )
    if results["missing-module.qml"].syntax:
        problems.append("missing-module.qml: an unresolved import was treated as a source failure")
    if problems:
        raise ToolingError("canary fixtures misclassified:\n  " + "\n  ".join(problems))


def display(path: Path) -> Path:
    try:
        return path.relative_to(ROOT)
    except ValueError:
        return path


def annotate(level: str, path: Path, message: str) -> None:
    if os.environ.get("GITHUB_ACTIONS") == "true":
        print(f"::{level} file={display(path)}::{message}")


def collect(roots: list[Path]) -> list[Path]:
    files: list[Path] = []
    for root in roots:
        files.extend(sorted(root.rglob("*.qml")))
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--root", action="append", type=Path, help="directory to scan (repeatable)")
    parser.add_argument(
        "--require-tools",
        action="store_true",
        help="fail (exit 2) instead of skipping when qmlformat/qmllint are missing",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="also fail on semantic qmllint diagnostics for files whose imports all resolve",
    )
    args = parser.parse_args()

    tools = Tools(find_tool(FORMAT_NAMES, "QMLFORMAT"), find_tool(LINT_NAMES, "QMLLINT"))
    if not tools.fmt and not tools.lint:
        message = "neither qmlformat nor qmllint is installed; QML was NOT validated"
        if args.require_tools:
            print(f"qml-gate: ERROR: {message}", file=sys.stderr)
            return EXIT_TOOLING
        print(f"qml-gate: SKIPPED: {message}")
        return EXIT_OK
    if args.require_tools and not (tools.fmt and tools.lint):
        missing = "qmlformat" if not tools.fmt else "qmllint"
        print(f"qml-gate: ERROR: {missing} is required but not installed", file=sys.stderr)
        return EXIT_TOOLING

    try:
        run_canaries(tools)
        roots = args.root or DEFAULT_ROOTS
        files = collect(roots)
        if not files:
            raise ToolingError("no QML files found under " + ", ".join(map(str, roots)))
        with ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(lambda path: analyze(path, tools), files))
    except ToolingError as error:
        print(f"qml-gate: ERROR: {error}", file=sys.stderr)
        return EXIT_TOOLING

    failed = [item for item in results if item.syntax]
    limited = [item for item in results if item.dependency_limited]
    evaluated = [item for item in results if tools.lint and not item.dependency_limited]
    semantic = [item for item in evaluated if item.semantic]
    modules = Counter(module for item in results for module in item.modules)

    used = ", ".join(name for name, tool in (("qmlformat", tools.fmt), ("qmllint", tools.lint)) if tool)
    print(f"qml-gate: {len(results)} files checked with {used} (canaries passed)")
    print(f"  source:     {len(results) - len(failed)} valid, {len(failed)} with syntax errors")
    if tools.lint:
        print(
            f"  semantic:   evaluated for {len(evaluated)} files, "
            f"not evaluated for {len(limited)} files with unresolved imports"
        )
    else:
        print("  semantic:   not evaluated (qmllint not installed)")
    noisy = sum(1 for item in results if item.dependency_noise)
    if noisy:
        print(f"  note:       {noisy} files triggered qmllint packaging warnings (ignored)")
    if modules:
        summary = ", ".join(f"{name} ({count})" for name, count in modules.most_common(8))
        print(f"  unresolved: {summary}")
        print("              these are missing dependencies, not source failures")
    if not tools.fmt:
        print("  note:       qmlformat missing, syntax verdict relies on qmllint messages only")

    for item in failed:
        for message in item.syntax:
            print(f"qml-gate: SOURCE FAILURE {display(item.path)}: {message}", file=sys.stderr)
            annotate("error", item.path, message)
    for item in semantic:
        label = "SEMANTIC FAILURE" if args.strict else "semantic"
        for message in item.semantic[:5]:
            print(f"qml-gate: {label} {display(item.path)}: {message}")
            if args.strict:
                annotate("error", item.path, message)

    if failed or (args.strict and semantic):
        print("qml-gate: FAIL")
        return EXIT_SOURCE
    print("qml-gate: PASS (syntax" + (" and semantics)" if args.strict else ")"))
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
