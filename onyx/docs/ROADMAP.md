# Roadmap

Live status of the Hyprmono rebuild against the project specification. The
baseline analysis behind it is [audit/AUDIT.md](audit/AUDIT.md); the behavior
lost in the Dec 13 restructure is in [audit/REGRESSIONS.md](audit/REGRESSIONS.md).

Labels: **Completed** (done and tested as stated), **Pending** (planned, not
started), **Blocked** (needs something outside the code), **Experimental** (none
yet). Nothing on this page is promised for a date.

## Completed

### Patch 1: baseline (five commits)

| Commit | Result | Verified by |
| --- | --- | --- |
| Audit and regression report | `audit/AUDIT.md`, `audit/REGRESSIONS.md`, erratum in `FUNCTIONALITY_MATRIX.md` | Documentation; findings cite the code they rest on |
| Rust clippy fix | `Box<Settings>` in `ServerEvent`; wire format pinned by a test | `fmt`, `clippy -D warnings`, `cargo test --locked` (30 tests) on rustc 1.91.1; clippy and tests on the 1.85.1 minimum |
| QML gate | `tests/qml-gate.py` separates source failures from missing dependencies | `tests/test-qml-gate.py` (14 checks); 104 QML files parse |
| CI | Pinned toolchains, `--locked`, MSRV job, QML tools required | `actionlint` clean; steps replayed locally. Not yet run on GitHub |
| Documentation foundation | This documentation set, notices, AI disclosure | Link check (`tests/check-doc-links.py`) |

### Patch 2: installer architecture (four commits)

| Commit | Result | Verified by |
| --- | --- | --- |
| Characterization tests | `tests/test-installer.sh` and goldens pin what `install.sh` does, written against the unmodified installer | 41 checks; deterministic as root and non-root; three deliberate mutations each detected |
| Split | `install.sh` is a 76-line orchestrator plus modules in `onyx/scripts/lib/` | No golden changed. The greetd and GRUB phases were also run for real, old versus new, in a private mount namespace: identical output, command log and written files. `grub-defaults.py` matches the old inline program on 7 files |
| Package manifest | `onyx/config/packages.tsv` is the single package list for the installer and `onyx-core inspect` | 33 Rust tests; inspect output identical for the 40 existing entries; manifest corruption caught by both readers |
| Docs | Installer structure, manifest, roadmap | Link check |

Deviation from the plan: the terminal installer does **not** consume
`onyx-core inspect` yet. The graphical installer already does (it runs inspect,
then calls `install.sh` with the chosen flags), and the terminal installer
cannot rely on a built binary before the build phase. Detection that actually
drives decisions (display manager, profile) is Patch 3's work, so wiring it
belongs there. Patch 3 closed this where a binary exists; a first install from
source still has none before the build phase (K10).

### Patch 3: profiles and detection (five commits)

| Commit | Result | Verified by |
| --- | --- | --- |
| Dry-run output | The package step prints the command it would run (was K7) | Two goldens changed, nothing else |
| Detection and profiles in `onyx-core` | `inspect` reports login manager, Hyprland/Quickshell, services, existing configuration and applications by role; `inspect --shell`; `profile list/show/set/recommend`; `minimal` mode; `profiles.tsv` | 61 Rust tests (33 before); clippy `-D warnings` and tests on rustc 1.91.1 and 1.85.1 |
| Shell | `minimal` turns off compositor animations, blur and the visualizer; offered in every selector | `tests/test-profiles.py` (15 checks); 104 QML files parse. **Not run on a desktop** |
| Installer | `--profile`, install-time question, detection summary, greetd never replaces another login manager under `--yes` | 104 installer checks (50 before), including prompts under a pseudo-terminal and hostile detection output |
| Docs | Profiles, detection, installation, troubleshooting | Link check |

The specification's Minimal profile is only partly met: lazy loading and
stopping unneeded services are not done (K8).

## Pending

Numbers are the patch order from the audit. Scope can change when earlier work
shows a dependency; a patch that grows too large is split.

| # | Patch | Scope |
| --- | --- | --- |
| 4 | Display manager | Detect and preserve the existing display manager; SDDM support and optional theme; greetd greeter becomes opt-in; backups and recovery notes |
| 5 | Shell core | Shared power menu with confirmation (also fixes R3); caffeine mode; microphone control in quick settings |
| 6 | Media and audio | Single player-selection service and selector; additional visualizer styles; visualizers stop when hidden; lyrics if a source fits without a hard dependency |
| 7 | Widget engine | Manifest-based registry with discovery, lifecycle, lazy loading; restore "widgets only on an empty workspace" per monitor (R2) |
| 8 | Settings and Configurator | Separate applications, floating windows, ~2:3 responsive sizing |
| 9 | Launcher and workspaces | Launcher categories; data-driven, opt-in workspace specialization (R1) |
| 10 | Adaptive Widget Canvas | Wallpaper-aware accent colors; user placement takes priority |
| 11 | Performance and release | Benchmark harness, per-profile measurements, documentation pass, release preparation |

## Known issues (open)

| ID | Issue | Planned in |
| --- | --- | --- |
| R1 | Workspace specialization removed in the Dec 13 restructure | Patch 9 |
| R2 | Widgets no longer hide on an occupied workspace | Patch 7 |
| R3 | `SUPER+M` exits Hyprland immediately, with no confirmation | Patch 5 |
| K1 | greetd is the only supported login manager; SDDM is not supported. The installer now detects another active manager and leaves it enabled | Patch 4 |
| K2 | No measured performance data; only configured sampling intervals are documented | Patch 11 |
| K3 | The fullscreen rule for widgets follows the focused window, not each screen | Patch 7 |
| K4 | MPRIS code picks the first player in five places; no player selection | Patch 6 |
| K5 | Two scripts edit `/etc/default/grub` with overlapping keys and different values (`install.sh` via `grub-defaults.py`, and `onyx-grub apply-theme`) | Patch 4 |

| K8 | `minimal` does not lazy-load shell components or stop services, and `visual` differs from `balanced` only by sampling cadence and installing `cava` | Patches 6, 7 and 11 |
| K9 | `install.sh --optional` with no value exits 1 without a message | Patch 4 |
| K10 | On a first install from source the terminal installer has no `onyx-core` yet, so it cannot detect the login manager or suggest a profile; a second login manager is then handled as before | Patch 4 |
| K11 | `master` carries `config/quickshell/hyprmono/`, the pre-restructure shell brought back by the PR #11 merge. `tests/test-onyx.sh` rejects that path, so the suite (and CI) fails on `master` | Owner decision |

## Blocked

| Item | Blocked on |
| --- | --- |
| Runtime verification of any shell change | A machine with Hyprland and Quickshell. The development sandbox has neither, so UI patches ship as statically validated with a runtime checklist for the owner |
| Performance numbers | Measuring on the owner's hardware; the harness arrives in Patch 11 |
| Provenance of `wall.webp` and `grub/background.png` | The owner; see [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md) |
| First GitHub run of the CI workflow | Pushing, which needs the owner's permission |
