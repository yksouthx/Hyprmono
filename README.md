# Hyprmono

Hyprmono is a minimal, dark, performance-minded desktop environment for Arch
Linux. It combines Hyprland 0.57+ with a native Lua compositor configuration, a
custom Quickshell shell, a Rust system backend, greetd and a custom GRUB theme
into one system.

The shell, backend and installer are named **ONYX** in code, paths and commands
(`onyx-core`, `onyx-doctor`, `~/.config/onyx`). The repository contains one
desktop environment; the earlier pre-ONYX experiments have been audited and
removed.

## Status

Hyprmono is being rebuilt against its specification, one reviewable patch at a
time. What exists today is real code that is validated **statically**: the QML
parses, the Rust backend builds and passes its unit tests, and the Lua, shell and
installer checks pass. It has not been verified in a running Quickshell and
Hyprland session by the authors of the current docs. Do not read a green CI run as
"the desktop works".

| Area | State |
| --- | --- |
| Top bar (6 layouts), launcher, control center, notifications, dashboard, setup wizard, settings (26 pages) | Implemented, static validation only |
| Desktop widgets (12 types, edit mode, named layouts) | Implemented, static validation only. Known gaps in [WIDGETS.md](onyx/docs/WIDGETS.md) |
| Rust backend, graphical and terminal installer, rollback, GRUB helper | Implemented, backend unit-tested; installer dry-run and portable install tested |
| greetd login | The only supported login manager. **SDDM is not supported yet** |
| Separate Configurator, floating settings windows, Minimal profile, caffeine mode, power menu, workspace specialization, media player selection, extra visualizer styles | **Planned**, not implemented. See [ROADMAP.md](onyx/docs/ROADMAP.md) |
| Measured performance numbers | **None yet** |

Known problems, including a keybinding that exits the session without
confirmation, are listed in [ROADMAP.md](onyx/docs/ROADMAP.md) and
[onyx/docs/audit/REGRESSIONS.md](onyx/docs/audit/REGRESSIONS.md).

## Quick start

```sh
git clone https://github.com/yksouthx/Hyprmono
cd Hyprmono
./install.sh --dry-run
./install.sh
```

If this machine still carries the older pre-ONYX desktop collection, preview and
quarantine it first:

```sh
./install.sh --dry-run --purge-legacy
./install.sh --purge-legacy --yes
```

Then reboot to use the ONYX greeter, or log out and select the ONYX Hyprland
session. The installer asks before enabling greetd and before regenerating GRUB
(`--no-greetd` and `--no-grub` skip them). Rollback and uninstall are in
[INSTALLATION.md](onyx/docs/INSTALLATION.md).

## What is included

- Modular Hyprland configuration in `onyx/config/hypr/`.
- Quickshell desktop shell in `onyx/shell/`:
  - top bar with six layouts, including a pill layout with a Dynamic Island;
  - launcher with apps, calculations, commands, emoji and wallpapers;
  - notification popups and history;
  - control center for audio, brightness, power profiles, Wi-Fi, Bluetooth,
    media and power actions;
  - dashboard and desktop widgets with an edit mode;
  - a first-run setup wizard;
  - a settings application with pages for appearance, top bar, Dynamic Island,
    audio, network, Bluetooth, displays, performance, gaming, startup,
    services, system updates, GRUB, profiles, import/export and backup.
- Rust backend in `onyx/rust-core/`: Hyprland IPC and event stream; CPU, memory,
  disk, network, temperature, battery and uptime sampling; wallpaper selection
  and rotation; weather via Open-Meteo; asynchronous package update checks;
  configuration persistence and system actions.
- greetd + cage + Quickshell graphical greeter in `onyx/greeter/`.
- GRUB theme and safe installer integration in `onyx/grub/`.
- Graphical installer (`onyx/scripts/onyx-installer`) and terminal installer
  with dry-run, backups and rollback.

## Repository layout

```
.
├── install.sh              entry point, forwards to onyx/scripts/install.sh
├── uninstall.sh            entry point, forwards to onyx/scripts/uninstall.sh
├── README.md               this file
├── CHANGELOG.md            notable changes
├── CONTRIBUTING.md         how to contribute, style and validation commands
├── SECURITY.md             security reporting
├── AI_USAGE.md             how AI assistants are used in this project
├── THIRD_PARTY_NOTICES.md  third-party code, assets, dependencies, references
├── LICENSE                 MIT
├── .github/
│   ├── workflows/ci.yml    CI: fmt, clippy, tests, QML gate, MSRV
│   └── dependabot.yml      GitHub Actions updates
├── tests/
│   ├── test-onyx.sh        full validation entry point
│   ├── test-onyx-features.py  structure, settings, installer and UI checks
│   ├── test-installer.sh   characterization tests for the installer
│   ├── test-profiles.py    keeps profiles.tsv and the QML selectors consistent
│   ├── qml-gate.py         QML syntax gate (source failures vs missing deps)
│   ├── test-qml-gate.py    tests for the gate
│   ├── check-doc-links.py  verifies relative links in the Markdown docs
│   ├── hypr-lua-check.lua  Hyprland Lua module checks
│   ├── golden/installer/   expected installer output, trees and manifests
│   └── fixtures/           test inputs, including QML canary files
└── onyx/
    ├── assets/             default wallpaper and asset notes
    ├── config/
    │   ├── hypr/           Hyprland Lua entry point and modules
    │   ├── onyx/           backend and shell default configuration
    │   ├── packages.tsv    package list shared by the installer and onyx-core inspect
    │   └── profiles.tsv    profile list shared by the installer and onyx-core
    ├── docs/               documentation (see below)
    ├── greeter/            Quickshell greetd UI
    ├── greetd/             greetd session config
    ├── grub/               GRUB theme and background
    ├── installer/          Quickshell graphical installer
    ├── rust-core/          onyx-core backend (Rust; detect.rs and profile.rs are the
    │                       read-only desktop detection and the profile list)
    ├── scripts/            installer, uninstaller, doctor and helper commands
    │   └── lib/            installer modules, one per phase
    ├── sessions/           Wayland session entry
    └── shell/              Quickshell shell
        ├── bars/           top bar layouts, Dynamic Island, modules
        ├── launcher/       application launcher
        ├── control-center/ quick controls
        ├── notifications/  popups and history
        ├── widgets/        desktop widget canvas, frame and 12 built-ins
        ├── settings/       settings window and 26 pages
        ├── dashboard/      dashboard panel
        ├── setup/          first-run wizard
        └── components/     shared controls
```

## Design rules

- Minimal and dark, with restrained motion and a single accent.
- One backend process and one shell process at idle.
- Configuration is split by concern; no monolithic files.
- Hyprland and Quickshell communicate through Quickshell's native Hyprland
  service and the backend's Unix socket.
- Privileged and long-lived system actions go through `onyx-core`; the shell
  uses Quickshell services and local tools for interactive controls such as
  PipeWire, UPower, MPRIS and Networking.
- Existing user files are backed up before the installer replaces them.
- greetd is currently the only supported login manager. Display-manager
  independence (including SDDM) is planned.

## Documentation

All documentation is under `onyx/docs/` unless a file sits at the root.

| Document | Purpose |
| --- | --- |
| [ARCHITECTURE](onyx/docs/ARCHITECTURE.md) | Components and how they communicate |
| [INSTALLATION](onyx/docs/INSTALLATION.md) | Install, update, roll back, uninstall |
| [CONFIGURATION](onyx/docs/CONFIGURATION.md) | Configuration files and ownership |
| [SETTINGS](onyx/docs/SETTINGS.md) | The Settings application |
| [WIDGETS](onyx/docs/WIDGETS.md) | Desktop widgets |
| [PERFORMANCE](onyx/docs/PERFORMANCE.md) | Performance design and what is measured |
| [DEVELOPMENT](onyx/docs/DEVELOPMENT.md) | Build, test, QML gate, CI |
| [TROUBLESHOOTING](onyx/docs/TROUBLESHOOTING.md) | Diagnosis and recovery |
| [ROADMAP](onyx/docs/ROADMAP.md) | Completed, pending and blocked work |
| [CONTRIBUTING](CONTRIBUTING.md) | How to contribute |
| [CHANGELOG](CHANGELOG.md) | Notable changes |
| [AI_USAGE](AI_USAGE.md) | AI assistance disclosure |
| [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES.md) | Licenses, assets, references |
| [Audit](onyx/docs/audit/AUDIT.md), [regressions](onyx/docs/audit/REGRESSIONS.md) | Baseline audit and Dec 13 regression findings |
| [More](onyx/docs/README.md) | Dependencies, GRUB, desktop experience, visual language, earlier audits |

## License

MIT. See [LICENSE](LICENSE). Third-party material and reference projects are
recorded in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md); do not copy code
from GPL-licensed projects into this repository.
