#!/usr/bin/env python3
"""Set the ONYX values in a GRUB defaults file (default: /etc/default/grub).

Keys listed in WANTED are rewritten in place when present and appended when
absent; every other line is kept. Called by phase_grub, which backs the file up
first. Usage: grub-defaults.py [path]
"""

import sys
from pathlib import Path

WANTED = {
    "GRUB_THEME": '"/boot/grub/themes/onyx/theme.txt"',
    "GRUB_TIMEOUT": "5",
    "GRUB_GFXMODE": "1920x1080,auto",
    "GRUB_TERMINAL_OUTPUT": '"gfxterm"',
    "GRUB_DISABLE_RECOVERY": "false",
}


def apply(lines):
    seen = set()
    out = []
    for line in lines:
        key = line.split("=", 1)[0].strip() if "=" in line else ""
        if key in WANTED:
            out.append(f"{key}={WANTED[key]}")
            seen.add(key)
        else:
            out.append(line)
    for key, value in WANTED.items():
        if key not in seen:
            out.append(f"{key}={value}")
    return out


def main():
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "/etc/default/grub")
    lines = path.read_text().splitlines()
    path.write_text("\n".join(apply(lines)) + "\n")


if __name__ == "__main__":
    main()
