#!/usr/bin/env python3
"""Verify relative links and heading anchors in the repository's Markdown.

External (http, https, mailto) links are not fetched. Fenced code blocks and
inline code are ignored. Exit 1 lists every broken link.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINK_RE = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
FENCE_RE = re.compile(r"^\s*(```|~~~)")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")


def tracked_markdown() -> list[Path]:
    try:
        out = subprocess.run(
            ["git", "-C", str(ROOT), "ls-files", "-z", "--cached", "--others", "--exclude-standard", "*.md"],
            capture_output=True, text=True, check=True,
        ).stdout
        return sorted(ROOT / name for name in out.split("\0") if name)
    except (OSError, subprocess.CalledProcessError):
        return sorted(p for p in ROOT.rglob("*.md") if "target" not in p.parts and ".git" not in p.parts)


def strip_code(text: str) -> list[tuple[int, str]]:
    lines, in_fence = [], False
    for number, line in enumerate(text.splitlines(), 1):
        if FENCE_RE.match(line):
            in_fence = not in_fence
            continue
        if not in_fence:
            lines.append((number, re.sub(r"`[^`]*`", "", line)))
    return lines


def slug(heading: str) -> str:
    text = re.sub(r"`", "", heading).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def anchors(path: Path) -> set[str]:
    found: dict[str, int] = {}
    result: set[str] = set()
    for _, line in strip_code(path.read_text()):
        match = HEADING_RE.match(line)
        if match:
            base = slug(match.group(2))
            count = found.get(base, 0)
            found[base] = count + 1
            result.add(base if count == 0 else f"{base}-{count}")
    return result


def main() -> int:
    broken: list[str] = []
    checked = 0
    anchor_cache: dict[Path, set[str]] = {}
    for path in tracked_markdown():
        for number, line in strip_code(path.read_text()):
            for target in LINK_RE.findall(line):
                if re.match(r"^(https?:|mailto:)", target):
                    continue
                checked += 1
                file_part, _, fragment = target.partition("#")
                resolved = (path.parent / file_part).resolve() if file_part else path
                where = f"{path.relative_to(ROOT)}:{number}"
                if not resolved.exists():
                    broken.append(f"{where}: missing file {target}")
                    continue
                if fragment and resolved.suffix == ".md":
                    if resolved not in anchor_cache:
                        anchor_cache[resolved] = anchors(resolved)
                    if fragment.lower() not in anchor_cache[resolved]:
                        broken.append(f"{where}: missing anchor {target}")
    if broken:
        print("Broken documentation links:", file=sys.stderr)
        print("\n".join("  " + item for item in broken), file=sys.stderr)
        return 1
    print(f"Documentation links ok ({checked} relative links checked)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
