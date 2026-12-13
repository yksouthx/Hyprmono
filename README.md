# ONYX

ONYX is a minimal, dark, performance-minded desktop environment for Arch Linux.
It combines Hyprland 0.57+ with a native Lua compositor configuration, a custom
Quickshell shell, a Rust system backend, greetd, and a custom GRUB theme into
one cohesive system.

The repository contains one desktop environment: ONYX. The abandoned
pre-ONYX desktop experiment has been audited and removed; the remaining root
files are stable entry points, repository policy and the current test suite.

## Quick start

```sh
git clone https://github.com/yksouthx/Hyprmono
cd Hyprmono
./install.sh --dry-run
./install.sh
```

If this machine still carries the older pre-ONYX desktop collection, preview
and quarantine it first:

```sh
./install.sh --dry-run --purge-legacy
./install.sh --purge-legacy --yes
```

Then reboot to use the ONYX greeter, or log out and select the ONYX Hyprland
session.

## What is included

- Modular Hyprland configuration in `onyx/config/hypr/`.
- Quickshell desktop shell in `onyx/shell/`:
  - top bar with six layouts, including the pill layout with a Dynamic Island;
  - launcher with apps, calculations, commands, emoji, and wallpapers;
  - notification popups and history;
  - control center for audio, brightness, power profiles, Wi-Fi, Bluetooth,
    media, and power actions;
  - dashboard and desktop widgets with an edit mode;
  - a first-run setup wizard;
  - a complete settings application with pages for appearance, top bar,
    Dynamic Island, audio, network, Bluetooth, displays, performance, gaming,
    startup, services, system updates, GRUB, profiles, import/export and backup.
- Rust backend in `onyx/rust-core/`:
  - Hyprland IPC and event stream;
  - CPU, memory, disk, network, temperature, battery, and uptime sampling;
  - wallpaper selection and rotation;
  - weather via Open-Meteo;
  - asynchronous package update checks with cached state and logs;
  - configuration persistence and system actions.
- greetd + cage + Quickshell graphical greeter in `onyx/greeter/`.
- GRUB theme and safe installer integration in `onyx/grub/`.
- Graphical installer (`onyx/scripts/onyx-installer`) and safe terminal
  installer with dry-run, backups and opt-in greetd/GRUB changes.
- Installation, rollback, GRUB and dependency documentation in `onyx/docs/`.

## Layout

```
onyx/
├── assets/            default wallpaper + asset notes
├── config/
│   ├── hypr/          Hyprland Lua entry point + modules
│   └── onyx/          backend TOML files
├── docs/              architecture, audit, install, configuration
├── greeter/           Quickshell greetd UI
├── greetd/            greetd session config
├── grub/              theme + background
├── installer/         Quickshell graphical installer
├── rust-core/         onyx-core backend
├── scripts/           installer, helpers, uninstall
├── sessions/          Wayland session entry
└── shell/             Quickshell shell
```

## Design rules

- Minimal and dark, with restrained motion and a single accent.
- One backend process and one shell process at idle.
- Configuration is split by concern; no monolithic files.
- Hyprland and Quickshell communicate through Quickshell's native Hyprland
  service and the backend's Unix socket.
- Privileged and long-lived system actions go through `onyx-core`; the shell
  uses Quickshell services and local tools for interactive controls such as
  Pipewire, UPower, MPRIS, and Networking.
- Existing user files are backed up before the installer replaces them.
- greetd is the only login manager; SDDM is not used.

## Documentation

- [Architecture](onyx/docs/architecture.md)
- [Codebase audit](onyx/docs/CODEBASE_AUDIT.md)
- [Legacy component classification](onyx/docs/LEGACY_COMPONENTS.md)
- [Functionality matrix](onyx/docs/FUNCTIONALITY_MATRIX.md)
- [Dependency audit](onyx/docs/DEPENDENCY_AUDIT.md)
- [Migration plan](onyx/docs/MIGRATION_PLAN.md)
- [Removal plan](onyx/docs/REMOVAL_PLAN.md)
- [Dependencies](onyx/docs/dependencies.md)
- [Install, update, rollback](onyx/docs/install.md)
- [Desktop experience](onyx/docs/desktop-experience.md)
- [GRUB inspection and recovery](onyx/docs/grub.md)
- [Configuration](onyx/docs/configuration.md)
- [Performance](onyx/docs/performance.md)
- [Build and test](onyx/docs/testing.md)
- [Change report](onyx/docs/change-report.md)

## Status

The Rust backend builds and its unit tests pass. The QML shell targets
Quickshell 0.3.x and requires the Quickshell runtime (`qs`) for a real runtime
test; the container used to prepare this tree does not include a graphical
session. Configuration syntax and installer shell syntax are checked in CI and
locally where the required tools exist.

## License

MIT. See [LICENSE](LICENSE).
