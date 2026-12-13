#!/usr/bin/env python3
"""Structural regression checks for the ONYX desktop UI and installer."""

from __future__ import annotations

import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHELL = ROOT / "onyx" / "shell"
SETTINGS = SHELL / "settings"


def fail(message: str) -> None:
    raise SystemExit(f"FAIL: {message}")


def strip_qml(text: str) -> str:
    """Remove comments and string literals before bracket balancing."""
    out: list[str] = []
    i = 0
    quote = ""
    while i < len(text):
        ch = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if quote:
            if ch == "\\":
                i += 2
                continue
            if ch == quote:
                quote = ""
            i += 1
            continue
        if ch in "\"'":
            quote = ch
            i += 1
            continue
        if ch == "/" and nxt == "/":
            end = text.find("\n", i)
            if end == -1:
                break
            out.append("\n")
            i = end + 1
            continue
        if ch == "/" and nxt == "*":
            end = text.find("*/", i + 2)
            if end == -1:
                break
            out.append("\n")
            i = end + 2
            continue
        out.append(ch)
        i += 1
    if quote:
        fail("unterminated string literal")
    return "".join(out)


def check_balanced(path: Path) -> None:
    text = strip_qml(path.read_text())
    pairs = {"{": "}", "[": "]", "(": ")"}
    stack: list[str] = []
    for index, ch in enumerate(text):
        if ch in pairs:
            stack.append(ch)
        elif ch in pairs.values():
            if not stack or pairs[stack.pop()] != ch:
                fail(f"unbalanced {ch} in {path}:{index}")
    if stack:
        fail(f"unclosed {stack[-1]} in {path}")


def page_ids() -> set[str]:
    text = (SETTINGS / "SettingsWindow.qml").read_text()
    return set(re.findall(r'\{ "id": "([\w-]+)"', text))


QML_ROOTS = [SHELL, ROOT / "onyx" / "greeter", ROOT / "onyx" / "installer"]
for qml in sorted(path for root in QML_ROOTS for path in root.rglob("*.qml")):
    check_balanced(qml)

QML_IMPORTS = {
    "Hyprland": "Quickshell.Hyprland",
    "IpcHandler": "Quickshell.Io",
    "StdioCollector": "Quickshell.Io",
    "IconImage": "Quickshell.Widgets",
    "Greetd": "Quickshell.Services.Greetd",
    "Mpris": "Quickshell.Services.Mpris",
    "Pam": "Quickshell.Services.Pam",
    "Pipewire": "Quickshell.Services.Pipewire",
    "SystemTray": "Quickshell.Services.SystemTray",
    "UPower": "Quickshell.Services.UPower",
    "Bluetooth": "Quickshell.Bluetooth",
    "Networking": "Quickshell.Networking",
    "WlrLayer": "Quickshell.Wayland",
    "WlrKeyboardFocus": "Quickshell.Wayland",
}

for qml in sorted(path for root in QML_ROOTS for path in root.rglob("*.qml")):
    body = strip_qml(qml.read_text())
    imports = set(re.findall(r'^\s*import\s+(Quickshell[\w.]*)', body, re.MULTILINE))
    for symbol, module in QML_IMPORTS.items():
        if re.search(rf'\b{re.escape(symbol)}\b', body) and module not in imports:
            fail(f"{qml} uses {symbol} without importing {module}")

for page in sorted(page_ids()):
    path = SETTINGS / "pages" / f"{page}.qml"
    if not path.is_file():
        fail(f"settings page is listed but missing: {path}")

for required in [
    SETTINGS / "pages" / "audio.qml",
    SETTINGS / "pages" / "network.qml",
    SETTINGS / "pages" / "bluetooth.qml",
    SETTINGS / "pages" / "displays.qml",
    SETTINGS / "pages" / "performance.qml",
    SETTINGS / "pages" / "gaming.qml",
    SETTINGS / "pages" / "startup.qml",
    SETTINGS / "pages" / "services.qml",
    SETTINGS / "pages" / "grub.qml",
    SETTINGS / "pages" / "updates.qml",
    SHELL / "bars" / "modules" / "UpdatesModule.qml",
    SETTINGS / "pages" / "profiles.qml",
    SETTINGS / "pages" / "transfer.qml",
    SETTINGS / "pages" / "backup.qml",
    SHELL / "setup" / "SetupWizard.qml",
    SHELL / "bars" / "DynamicIsland.qml",
    SHELL / "bars" / "BarPill.qml",
    SHELL / "bars" / "IslandMenu.qml",
    ROOT / "onyx" / "installer" / "shell.qml",
    ROOT / "onyx" / "scripts" / "onyx-installer",
    ROOT / "onyx" / "scripts" / "onyx-settings",
]:
    if not required.is_file():
        fail(f"required ONYX component is missing: {required}")

shell_text = (SHELL / "shell.qml").read_text()
for token in ["SetupWizard", "IslandMenu", "runStartupApps"]:
    if token not in shell_text:
        fail(f"shell.qml does not integrate {token}")

bar_text = (SHELL / "bars" / "Bar.qml").read_text()
if '"pill": pillComponent' not in bar_text or 'BarPill' not in bar_text:
    fail("pill bar layout is not registered")

grub_text = (SETTINGS / "pages" / "grub.qml").read_text()
if "pendingAction" not in grub_text or "Backend.action(action, null, value, null, true)" not in grub_text:
    fail("GRUB page does not require explicit confirmation")

wizard_text = (SHELL / "setup" / "SetupWizard.qml").read_text()
if 'Settings.set("firstRun", false)' not in wizard_text or "Settings.saveNow()" not in wizard_text:
    fail("setup wizard does not persist first-run completion")

installer_text = (ROOT / "onyx" / "installer" / "shell.qml").read_text()
for token in ["Inspect this machine", "Install ONYX", "pkexec"]:
    if token not in installer_text:
        fail(f"graphical installer is missing {token}")

update_page = (SETTINGS / "pages" / "updates.qml").read_text()
for token in ["confirmInstall", "Backend.checkUpdates", "Backend.installUpdates", "last_operation", "supported"]:
    if token not in update_page:
        fail(f"update page is missing {token}")

backend_qml = (SHELL / "Backend.qml").read_text()
for token in ["property var updates", "function checkUpdates", "function installUpdates", '"updates"']:
    if token not in backend_qml:
        fail(f"backend client is missing {token}")

update_backend = (ROOT / "onyx" / "rust-core" / "src" / "updates.rs").read_text()
for token in ["detect_manager", "apt-get", "pacman", "dnf", "last_operation", "free_bytes", "log_path"]:
    if token not in update_backend:
        fail(f"update backend is missing {token}")

update_server = (ROOT / "onyx" / "rust-core" / "src" / "server.rs").read_text()
if 'require_confirm(confirm, "installing system updates")' not in update_server:
    fail("system updates are not gated by explicit confirmation")

installer_script = (ROOT / "onyx" / "scripts" / "install.sh").read_text()
for token in ["--dry-run", "--optional", "--no-grub", "--purge-legacy", "backup_path", "onyx-grub"]:
    if token not in installer_script:
        fail(f"installer is missing {token}")

purge_script = ROOT / "onyx" / "scripts" / "onyx-purge-legacy"
for token in ["--dry-run", "--restore", "manifest.tsv", "hypr/onyx"]:
    if token not in purge_script.read_text():
        fail(f"legacy purge script is missing {token}")

for token in ["--purge-legacy", "Quarantine legacy rices"]:
    if token not in installer_text:
        fail(f"graphical installer is missing {token}")

qmllint = shutil.which("qmllint")
if qmllint is None and Path("/usr/lib/qt6/bin/qmllint").is_file():
    qmllint = "/usr/lib/qt6/bin/qmllint"
if qmllint:
    qml_files = sorted(path for root in QML_ROOTS for path in root.rglob("*.qml"))
    result = subprocess.run([qmllint, *map(str, qml_files)], text=True, capture_output=True)
    if result.returncode != 0:
        detail = "\n".join(
            line for line in (result.stdout + result.stderr).splitlines()
            if line.startswith("Error") or "Expected token" in line or "Syntax error" in line
        )
        fail("qmllint rejected QML:\n" + (detail or result.stdout[-2000:] + result.stderr[-2000:]))
else:
    print("qmllint not installed; skipped QML parser validation.")

print("ONYX UI, setup, settings, installer and GRUB checks passed.")
