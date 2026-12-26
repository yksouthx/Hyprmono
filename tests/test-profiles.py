#!/usr/bin/env python3
"""Cross-checks that keep the profile list consistent everywhere it appears.

onyx/config/profiles.tsv is the single list of profiles. This test verifies
that every place that lists profiles by hand (the QML selectors) offers what the
manifest says, and that the shell actually acts on the minimal profile. The
Rust side is checked by `cargo test` (profile::tests::manifest_and_modes_agree).
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ONYX = ROOT / "onyx"

checked = 0


def fail(message: str) -> None:
    raise SystemExit(f"FAIL: {message}")


def check(condition: bool, description: str) -> None:
    global checked
    checked += 1
    if not condition:
        fail(description)
    print(f"PASS {description}")


def read_manifest() -> list[dict[str, str]]:
    rows = []
    for number, line in enumerate((ONYX / "config" / "profiles.tsv").read_text().splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        fields = line.split("\t")
        if len(fields) != 5:
            fail(f"profiles.tsv line {number}: expected 5 tab-separated fields, got {len(fields)}")
        name, install, spec, packages, summary = fields
        if install not in ("yes", "no"):
            fail(f"profiles.tsv line {number}: install must be yes or no")
        rows.append({"name": name, "install": install, "spec": spec, "packages": packages, "summary": summary})
    return rows


def offered(path: Path) -> set[str]:
    """Profile names a QML file lists as selectable options."""
    text = path.read_text()
    return set(re.findall(r'"(?:value|id)":\s*"([a-z]+)"', text))


profiles = read_manifest()
names = [row["name"] for row in profiles]
installable = {row["name"] for row in profiles if row["install"] == "yes"}
runtime_only = {row["name"] for row in profiles if row["install"] == "no"}

check(len(names) == len(set(names)), "profile names are unique")
check({"balanced", "visual", "minimal"} <= installable, "balanced, visual and minimal can be chosen at install")
check(runtime_only == {"gaming"}, "gaming is the only runtime-only mode")

# Selectors in the running shell offer every profile, runtime modes included.
for relative in (
    "shell/settings/pages/performance.qml",
    "shell/settings/pages/appearance.qml",
    "shell/setup/SetupWizard.qml",
    "shell/bars/IslandMenu.qml",
):
    found = offered(ONYX / relative)
    missing = set(names) - found
    check(not missing, f"{relative} offers every profile (missing: {sorted(missing) or 'none'})")

# The graphical installer offers exactly the install-time profiles.
installer = (ONYX / "installer" / "shell.qml").read_text()
block = re.search(r'model: \[\s*((?:\{ "id": "[a-z]+", "label": "[A-Za-z]+" \},?\s*)+)\]\s*Rectangle \{\s*width: \(parent.width - 12\) / 3', installer)
check(block is not None, "installer profile picker has a recognizable three-button layout")
installer_offered = set(re.findall(r'"id": "([a-z]+)"', block.group(1))) if block else set()
check(installer_offered == installable, f"installer offers the install-time profiles (offered: {sorted(installer_offered)})")

passed = re.search(r'if \(\[([^\]]+)\]\.indexOf\(root\.selectedMode\) >= 0\)\s*flags\.push\("--profile", root\.selectedMode\)', installer)
check(passed is not None, "installer passes the chosen profile to install.sh")
check(set(re.findall(r'"([a-z]+)"', passed.group(1))) == installable if passed else False, "installer passes exactly the install-time profiles")

# The shell acts on the minimal profile.
onyx_qml = (ONYX / "shell" / "Onyx.qml").read_text()
check('effectiveMode === "minimal"' in onyx_qml, "Onyx.qml defines minimalProfile")
check("root.minimalProfile" in onyx_qml, "reduced motion follows the minimal profile")
check("Onyx.minimalProfile" in (ONYX / "shell" / "shell.qml").read_text(), "compositor animations and blur follow the minimal profile")
check("Onyx.minimalProfile" in (ONYX / "shell" / "Cava.qml").read_text(), "the audio visualizer stays off in the minimal profile")

print(f"profile consistency checks passed ({checked})")
sys.exit(0)
