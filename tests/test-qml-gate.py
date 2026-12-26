#!/usr/bin/env python3
"""Tests for tests/qml-gate.py: the gate must tell source failures, missing
dependencies and a broken toolchain apart. Needs qmlformat and qmllint; without
them the tests are skipped unless ONYX_REQUIRE_QML_TOOLS=1 (as in CI)."""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GATE = ROOT / "tests" / "qml-gate.py"
FIXTURES = ROOT / "tests" / "fixtures" / "qml"
failures: list[str] = []


def gate(*args: str, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    merged = dict(os.environ)
    merged.update(env or {})
    return subprocess.run(
        [sys.executable, str(GATE), *args], capture_output=True, text=True, env=merged
    )


def check(name: str, condition: bool, detail: str = "") -> None:
    print(("PASS " if condition else "FAIL ") + name)
    if not condition:
        failures.append(name + (f"\n    {detail}" if detail else ""))


# Probe: are the real tools available to the gate?
probe = gate("--root", str(FIXTURES), "--require-tools")
if probe.returncode == 2 and "required but not installed" in probe.stderr:
    if os.environ.get("ONYX_REQUIRE_QML_TOOLS") == "1":
        print("FAIL qmlformat and qmllint are required but not installed", file=sys.stderr)
        sys.exit(1)
    print("SKIP qml-gate tests: qmlformat/qmllint not installed")
    sys.exit(0)

with tempfile.TemporaryDirectory() as tmp:
    base = Path(tmp)

    def project(name: str, *fixtures: str) -> str:
        directory = base / name
        directory.mkdir()
        for fixture in fixtures:
            (directory / fixture).write_text((FIXTURES / fixture).read_text())
        return str(directory)

    # 1. A genuine syntax error fails the gate and names the file.
    broken = project("broken", "valid.qml", "syntax-error.qml")
    result = gate("--root", broken)
    check("syntax error fails the gate", result.returncode == 1, result.stderr)
    check("failure names the file", "syntax-error.qml" in result.stderr, result.stderr)

    # 2. A missing dependency alone does not fail, and is reported as such.
    dependent = project("dependent", "valid.qml", "missing-module.qml")
    result = gate("--root", dependent)
    check("unresolved import does not fail the gate", result.returncode == 0, result.stdout + result.stderr)
    check(
        "unresolved import is reported as a missing dependency",
        "OnyxGateNoSuchModule" in result.stdout and "missing dependencies" in result.stdout,
        result.stdout,
    )

    # 3. Both a dependency problem and a syntax error: the syntax error wins.
    mixed = project("mixed", "missing-module.qml", "syntax-error.qml")
    check("syntax error is not masked by dependency noise", gate("--root", mixed).returncode == 1)

    # 4. Tooling absent: loud skip by default, hard error when required.
    no_tools = {"QMLFORMAT": "none", "QMLLINT": "none"}
    result = gate("--root", broken, env=no_tools)
    check("no tools: skipped loudly, exit 0", result.returncode == 0 and "SKIPPED" in result.stdout, result.stdout)
    result = gate("--root", broken, "--require-tools", env=no_tools)
    check("no tools + --require-tools: exit 2", result.returncode == 2, result.stderr)
    result = gate("--root", broken, "--require-tools", env={"QMLLINT": "none"})
    check("one tool missing + --require-tools: exit 2", result.returncode == 2, result.stderr)

    # 5. Either tool alone still catches a syntax error.
    check("qmlformat alone catches syntax error", gate("--root", broken, env={"QMLLINT": "none"}).returncode == 1)
    check("qmllint alone catches syntax error", gate("--root", broken, env={"QMLFORMAT": "none"}).returncode == 1)

    # 6. A toolchain that cannot see errors is detected by the canaries.
    blind = {"QMLFORMAT": "/bin/true", "QMLLINT": "/bin/true"}
    result = gate("--root", dependent, env=blind)
    check("blind toolchain fails the canaries (exit 2)", result.returncode == 2, result.stdout + result.stderr)
    check("canary failure is explained", "canary" in result.stderr, result.stderr)

    # 7. Semantic diagnostics only count in --strict, and only if imports resolve.
    semantic_dir = base / "semantic"
    semantic_dir.mkdir()
    (semantic_dir / "semantic.qml").write_text(
        "import QtQuick\n\nItem {\n    Text { text: undefinedThing.name }\n}\n"
    )
    result = gate("--root", str(semantic_dir))
    evaluated = "evaluated for 1 files" in result.stdout
    check("semantic issue does not fail by default", result.returncode == 0, result.stdout + result.stderr)
    if evaluated:
        result = gate("--root", str(semantic_dir), "--strict")
        check("--strict fails on a semantic issue when imports resolve", result.returncode == 1, result.stdout + result.stderr)
    else:
        print("SKIP --strict semantic check: QtQuick does not resolve on this machine")

if failures:
    print("\n" + "\n".join("FAILED: " + item for item in failures), file=sys.stderr)
    sys.exit(1)
print("qml-gate tests passed")
