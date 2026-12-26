# Contributing to ONYX

ONYX is an independent Arch Linux desktop environment built on Hyprland,
Quickshell/QML and a Rust backend. Contributions should preserve the current
architecture, the low-resource target and the existing user's configuration.

## Code of conduct

- Use welcoming and inclusive language.
- Be respectful of differing viewpoints and experiences.
- Gracefully accept constructive criticism.
- Focus on what is best for the community.
- Show empathy towards other community members.

## Reporting bugs

Check the repository issues first. If the problem is new, include:

- ONYX commit or release;
- Arch Linux version, Hyprland version and Quickshell version;
- whether the issue is in the shell, compositor, backend, greeter, installer or
  GRUB integration;
- exact reproduction steps and relevant logs (`onyx-doctor`, `qs -c onyx`,
  `hyprctl configerrors`, `journalctl --user`).

Do not include passwords, tokens, private screenshots or full home-directory
dumps.

## Proposing changes

Open an issue before a large change. Keep the scope focused:

- one authoritative implementation per desktop feature;
- no reintroduction of Niri, Noctalia, Caffyne, Calm or legacy Lua configs;
- modular files under `onyx/` rather than new root-level configuration;
- no new background daemons unless the backend or shell cannot own the work;
- preserve the dark, low-contrast ONYX visual language.

## Pull requests

1. Fork the repository and create a feature branch.
2. Keep commits logical and descriptive.
3. Do not overwrite an existing ONYX or user configuration path.
4. Add or update tests for behavior changes.
5. Run the validation commands below.
6. Open a pull request against `master`.

## Style

### QML and Quickshell

- Keep presentation in `onyx/shell/`; use `Theme`, `PanelSurface`,
  `ActionRow`, `ChoiceRow`, `InfoRow`, `SliderRow`, `TextFieldRow` and
  `ToggleRow` instead of duplicating controls.
- Use Quickshell services for Hyprland, audio, networking, Bluetooth, UPower,
  MPRIS, tray and notifications.
- Avoid polling from QML. Add backend data instead.
- Use short transitions and inexpensive surfaces; target Intel UHD 620.

### Rust

- Keep modules separated by responsibility under `onyx/rust-core/src/`.
- Use async I/O for process, socket and filesystem work where appropriate.
- Run `cargo fmt`, `cargo clippy --locked --all-targets -- -D warnings` and
  `cargo test --locked`.
- Do not add a dependency unless a retained module uses it.

### Shell scripts

- Use `#!/usr/bin/env bash` and `set -Eeuo pipefail`.
- Quote paths and preserve dry-run/backup behavior.
- Never modify `/etc/default/grub`, `/boot/grub`, greetd or user files without
  an explicit confirmation path and a backup.
- Run ShellCheck at warning severity.

## Validation

```sh
cargo fmt --check --manifest-path onyx/rust-core/Cargo.toml
cargo clippy --locked --manifest-path onyx/rust-core/Cargo.toml --all-targets -- -D warnings
cargo test --locked --manifest-path onyx/rust-core/Cargo.toml
bash tests/test-onyx.sh
python3 tests/test-qml-gate.py
python3 tests/check-doc-links.py
./install.sh --dry-run --no-deps --no-greetd --no-grub --skip-build
```

The QML shell needs a real Wayland session for runtime validation. State
clearly when a graphical check could not be run.

## Licensing and AI assistance

Hyprmono is MIT-licensed. Do not copy code from GPL-licensed projects, including
Caelestia Shell and end4pC++, into this repository; use them for ideas only and
re-implement independently. Record any third-party material you add in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). AI-assisted contributions are
welcome and held to the same standard; see [AI_USAGE.md](AI_USAGE.md).

## Questions

Open an issue for design discussion. Architecture and audit details are in
`onyx/docs/`.
