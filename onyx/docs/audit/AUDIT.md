# Hyprmono repository audit and implementation plan

- Audit date: 2026-12-16
- Purpose: baseline for Patch 1. Describes the repository **as of `d7fc6b0`**; it is a point-in-time record and is not updated as patches land (see `ROADMAP.md` for live status once it exists)
- Repository: `yksouthx/Hyprmono`, `master` at `d7fc6b0` (2026-12-13)
- Spec: `Project-requirments.md` (source of truth)
- Environment: Ubuntu 24.04 sandbox. **No Hyprland, Quickshell, GPU or graphical session.** Everything below is static analysis or unit-level validation. No runtime behavior was observed.

## 0. Bottom line

`master` is not the broken, hardcoded Quickshell setup the spec describes. On 2026-12-13 the repo was restructured around a ~14k-line Quickshell shell (`onyx/shell/`, 102 QML files) and a ~5.2k-line Rust backend (`onyx/rust-core/`), and the old HyprMono/Niri/Caffyne/Calm tree was deleted. That work already covers most of spec §4, §7 and §9 in some form.

So this is a gap-closing job, not a rebuild. Biggest gaps against the spec:

1. **SDDM is unsupported.** The installer configures greetd by default (`INSTALL_GREETD=1`; enabling it asks for confirmation, default no, unless `--yes`) and the README states "SDDM is not used". The spec says the opposite.
2. **No Configurator.** One 26-page settings panel does both jobs, and it is a layer-shell overlay, not a floating ~2:3 window.
3. **No Minimal/Performance install profile**, and no install-time profile choice at all.
4. **Missing components:** caffeine mode, a standalone power menu, launcher categories, workspace specialization, media player selection, lyrics, multiple visualizer styles.
5. **No measured performance data**, and the shell has never been run in this audit.
6. **Reference projects are both GPL-3.0.** Hyprmono is MIT, so code cannot be copied from either (section 5).

## 1. Current architecture

```
greetd -> cage -> Quickshell greeter -> Hyprland (Lua config, 0.57+ per README)
                                           |
                    Quickshell shell (qs -c onyx)  <--Unix socket-->  onyx-core (Rust)
                    onyx/shell/ (102 QML, 14,357 lines)               onyx/rust-core/ (14 modules, 5,213 lines)
```

| Layer | Path | Notes |
| --- | --- | --- |
| Compositor | `onyx/config/hypr/` | Lua modules: 82 binds, 13 window rules, 10 workspace rules (syntax-checked only) |
| Shell | `onyx/shell/` | 6 bar layouts, launcher, control center, notifications, 12 widget types, settings (26 pages), setup wizard, lock surface |
| Backend | `onyx/rust-core/` | Hyprland IPC, `/proc` sampling, config persistence, wallpaper, weather, update checks, GRUB, inspect |
| Installer | `onyx/scripts/install.sh` (395 lines, 10 functions) + `onyx/installer/shell.qml` (1,109 lines) | dry-run, backups, restore manifest; greetd and GRUB are configured by default, with confirmation before enabling greetd or regenerating `grub.cfg` |
| Config split | `~/.config/onyx/*.toml` (backend), `shell.json` (presentation), `~/.config/hypr/onyx/` (compositor) | sensible ownership split |

Branches: `master` (current), `main` (stale, July), `Dev-build` (merged, behind), `feat/quickshell-shell` (5 commits, 761 lines, 5 QML files from Dec 1; superseded by `onyx/shell`, referenced by nothing on master). I leave all of them untouched.

## 2. What I ran

| Check | Result |
| --- | --- |
| `cargo test` (rustc 1.91.1) | **29 passed** (reproduces the repo's claim) |
| `cargo fmt --check` | clean |
| `cargo clippy --all-targets -D warnings` (1.91.1) | **fails**: `large_enum_variant`, `protocol.rs:39` (`Settings` variant is 1,008 bytes). One-line fix (`Box<Settings>`) |
| `shellcheck -S warning` on all install/uninstall/helper scripts + test script | clean |
| `tests/test-onyx.sh` as non-root | exit 0, but the qmllint step was **skipped** (tool absent at that moment). Refuses to run as root, by design |
| Hyprland Lua structural check | passes (82/13/10). This is a syntax/structure check, not a Hyprland load |
| qmllint 6.4.2 over all 102 QML files | **0 syntax errors** (a deliberately broken file is caught, so the check works). 21,781 warnings, all from unresolved `Quickshell`/`qs` imports |
| `tests/test-onyx-features.py` with qmllint present | **fails here**: it gates on qmllint's exit code, which is nonzero for the unresolved-import warnings. This is environmental (Quickshell not installed), not a code defect |

Takeaways:

- The QML gate in `test-onyx-features.py` is **not hermetic**. It passes or fails depending on whether Quickshell's QML modules are installed. It should gate on syntax errors only.
- CI uses `dtolnay/rust-toolchain@stable`, so the clippy failure above is likely red in CI today. **Unconfirmed:** the GitHub API was rate-limited, so I could not read the run history.
- `onyx/docs/CODEBASE_AUDIT.md` says it is based on commit `4e65d7d` in a shallow clone. That commit is not in the published history (136 commits, not shallow). The prior audit came from a different checkout. Where I could reproduce its numbers (29 tests, 26 pages, 12 widgets, 6 layouts) they match.

## 3. Status against the spec

"Implemented" means present in code and plausible by reading it. It does not mean runtime-verified.

| Spec | Status | Evidence / gap |
| --- | --- | --- |
| 4.1 Top bar | Implemented | 6 layouts share one `ModuleHost`; modules read Quickshell services (PipeWire, UPower, Mpris, Hyprland) |
| 4.2 Launcher | Partial | `DesktopEntries` discovery, `Quickshell.iconPath` icons, pins/history, emoji/calc/commands/wallpapers, keyboard handlers present. **No categories** |
| 4.3 Widget engine | Partial | 12 builtin widgets, edit mode, persistence. Registry is a hardcoded array in `Widgets.qml` (line 14): no discovery, new widgets require editing core. `Loader` used in 6 files |
| 4.4 Media | Partial | MPRIS used in 5 files, each hardcoding `players.values[0]`: no selection, no player discovery UI, no lyrics. Duplicated logic |
| 4.4 CAVA | Partial | One consumer (Dynamic Island), one style. Ref-counted `hold()/release()` start/stop is good and worth keeping |
| 4.5 Notifications | Implemented | Quickshell `NotificationServer`, popups, history, DND |
| 4.6 Icons | Implemented | Dynamic via icon theme with fallbacks |
| 5 Settings / Configurator | **Not split** | 26 pages in one `PanelWindow` at `WlrLayer.Overlay` with margins. Not a floating window, not 2:3. Composition pages (bar, widgets, island, wallpaper, themes, profiles) mixed with runtime pages |
| 6.1 Power menu | Partial | Two-step confirm exists in `IslandMenu.qml` and `ControlCenter.qml` separately, plus raw actions in `PowerModule`, `Launcher`, `LockSurface`. No shared component |
| 6.2 Quick settings | Partial | Audio, brightness, profiles, Wi-Fi, Bluetooth, media, power in `ControlCenter`. Mic mute exists only under Settings, Audio. **Caffeine absent** (no `IdleInhibitor` anywhere) |
| 7 Installer | Partial | Graphical review/apply, dry-run, backups, rollback, uninstall, legacy purge. `inspect.rs` (629 lines) does system detection. No profile selection, no display-manager detection |
| 7.2 Profiles | Partial | Runtime modes `balanced / visual / gaming` exist and switch live. No `minimal`, no install-time profile |
| 7.3 Display manager | **Missing** | greetd only: configured by default (`INSTALL_GREETD=1`), enabling it asks first. Zero SDDM code |
| 7.4 App discovery | Partial | Backend probes known commands (e.g. firefox/kitty/thunar). Not desktop-entry/category based. I read only part of `inspect.rs` |
| 8 Hyprland integration | Mostly | IPC via Quickshell service + backend, Lua modules, window rules. **No workspace specialization** (10 numeric workspaces; app rules only as a commented example) |
| 9 Backend | Implemented | Rust is justified here (sampling, IPC, config, GRUB). Validation/defaults in `config.rs`. Versioned migration not verified |
| 10 Performance | **Not measured** | `performance.md` lists configured intervals, not measurements |
| 11 Extra feature | None yet | See section 7 |
| 12 Docs | 6 of 14 missing | Missing: WIDGETS, SETTINGS, TROUBLESHOOTING, ROADMAP, AI_USAGE, THIRD_PARTY_NOTICES. Exist under other names/locations: ARCHITECTURE, CONFIGURATION, PERFORMANCE (`onyx/docs/`), INSTALLATION (`install.md`), DEVELOPMENT (partly `testing.md`) |
| 13 License | Partial | MIT present. No AI_USAGE or third-party notices |

Spec premise check: "hardcoded widgets, broken icons, static elements" matches older states of the repo, not `master`. I found no mock data in the spots I read (launcher, bar modules, media, widget registry), but I did **not** read all 14k QML lines.

## 4. Behavior lost or changed in the Dec 13 restructure

Investigated in detail in `onyx/docs/audit/REGRESSIONS.md`. Summary:

| ID | Finding | Severity | Fix |
| --- | --- | --- | --- |
| R1 | **Workspace specialization removed.** Named persistent Music/Discord workspaces with class-based window assignment and `SUPER+M/D` binds existed at `c904d03`. Now: 10 numeric workspaces only | Feature regression | Patch 9, rebuilt data-driven and opt-in |
| R2 | **"Widgets only on an empty workspace" removed.** Widgets are now always drawn on the Bottom layer when enabled, so they show through gaps, translucent windows and small floating windows | Feature regression | Patch 7, per-monitor rule restored with a setting |
| R3 | **`SUPER+M` now exits Hyprland immediately** (`hl.dsp.exit()`, no confirmation). The old config had deliberately moved exit to `SUPER+SHIFT+Q` and used `hyprshutdown` when present | Safety hazard | Patch 5, exit goes through the shared guarded power menu |

`onyx/docs/FUNCTIONALITY_MATRIX.md` states that no useful legacy feature lacks an owner. R1 and R2 contradict that; it now carries an erratum.

Neither R1 nor R2 was runtime-verified before the restructure either: the visibility logic was tested against a mocked `hl` API only, and the Music/Discord window classes were documented as "not measured on your machine". The old code and docs remain intact at `c904d03`.

Also dropped, documented as deliberate: kitty/fastfetch/fnott/fuzzel configs and the NType82/Ndot57 fonts (the theme now uses JetBrainsMono Nerd Font).

## 5. Reference projects and licensing

| Project | Exact repo | License | Nature |
| --- | --- | --- | --- |
| end4pC++ | `github.com/pctrade/end4pC` (44 stars, pre-alpha; last commit 2026-12-16) | **GPL-3.0** | Pure **C++** shell (109 C++ files, 0 QML) for Hyprland/niri/sway, meson build. A C++ port of a Quickshell config. Do not confuse with `end-4/dots-hyprland` (illogical-impulse, QML, also GPL-3.0), which it credits |
| Caelestia Shell | `github.com/caelestia-dots/shell` | **GPL-3.0** | Quickshell: 284 QML + 161 C++/hpp, Nix packaging |

**Consequence:** copying code from either into an MIT repo is not permitted; the combined work would have to be GPL-3.0. The spec asks for MIT, so I will **not copy any code**. I use them for architecture ideas only, and `THIRD_PARTY_NOTICES.md` will say so. Each idea below can be built on public Quickshell APIs.

Useful ideas (not code):

- Caelestia keeps **one `Players` singleton** with active-player selection: manual choice, then configured default, then first. This fixes our 5 duplicated `values[0]` lookups.
- Caelestia's **caffeine** is the public Quickshell `IdleInhibitor` type (`Quickshell.Wayland`). The repo already imports that module for `IdleMonitor`.
- It has a dedicated **session module** for the power menu, with daemons split from UI (`GameMode`, `IdleInhibit`, `BatteryMonitor`).
- end4pC is relevant mostly for installer UX: `--dry-run`, ask-before-change, backup rather than delete (this repo already does the same).

If you ever want actual code reuse, the cost is relicensing Hyprmono to GPL-3.0. I recommend against it.

## 6. Decisions (proposed in the audit, approved by the owner on 2026-12-16)

1. **No code copied** from either reference project (section 5). Both are architectural and design references only; Hyprmono stays MIT.
2. **Name:** user-facing docs say Hyprmono per the spec. I keep `onyx/`, `onyx-core` and `~/.config/onyx` internally for now: renaming them breaks existing installs' state and needs a migration. A rename, if wanted, becomes its own late patch.
3. **SDDM:** the installer becomes display-manager-agnostic (approach approved). Detect and preserve the existing DM; greetd greeter becomes an opt-in; SDDM theme is opt-in. This deliberately reverses the Dec 13 README rule "greetd is the only login manager".
4. **Profiles:** add a real `minimal` mode beside `balanced / visual`, without reducing what Full Visual provides. `gaming` stays a runtime overlay. Installer exposes **Minimal/Performance** and **Full Visual**.
5. **Delivery:** `git am`-able patch series, one commit per patch, nothing pushed. The sandbox does not persist, so patches are the deliverable.
6. **Extra feature:** Adaptive Widget Canvas, scoped to wallpaper-aware accent colors plus user placement taking priority. It builds on the existing `Wallpaper.qml`, `WidgetCanvas.qml` and five-palette `Theme.qml`. The color extraction should avoid a heavy new dependency; I decide that when I get to it.

7. **Documentation location:** everything lives under `onyx/docs/`. The structure test in `tests/test-onyx.sh` rejects a root-level `docs/` as a legacy path, and I follow the owner's layout. `README.md`, `CONTRIBUTING.md`, `CHANGELOG.md`, `SECURITY.md` and `LICENSE` stay at the repository root.

## 7. Patch plan

| # | Patch | Scope |
| --- | --- | --- |
| 1 | Baseline and hygiene | Five reviewable commits: audit + regression report; clippy fix; reliable QML gate; CI; documentation foundation |
| 2 | Installer architecture | Split `install.sh` into modules (detect, packages, backup, config, services); detection from `onyx-core inspect`; keep dry-run/rollback behavior |
| 3 | Profiles and detection | `minimal` mode; installer profile choice (CLI + GUI); post-install switching; display-manager and app detection |
| 4 | Display manager | DM-agnostic install, optional SDDM theme, backups, recovery docs |
| 5 | Shell core | Shared `PowerMenu` (also fixes R3: guarded session exit), caffeine (`IdleInhibitor`) and mic tiles in Quick Settings |
| 6 | Media and audio | `Players` singleton + selector UI; CAVA styles (bars, waveform, circular), stopped when hidden; lyrics only if a source can be integrated without a hard dependency |
| 7 | Widget engine | Manifest-based registry with directory discovery (builtin + user dir), lifecycle, lazy loading; restore the empty-workspace visibility rule per monitor (R2) |
| 8 | Settings / Configurator | Floating windows with Hyprland rules, ~2:3 responsive sizing; split the 26 pages by responsibility |
| 9 | Launcher and workspaces | Categories; workspace specialization rebuilt data-driven (R1), proposed from discovered apps, never moved without consent |
| 10 | Adaptive Widget Canvas | Wallpaper-aware accents, placement priority |
| 11 | Performance and release | Benchmark harness, per-profile measurements, full docs, release prep |

I will split any patch that grows too large to review rather than hit a number. Estimates are scale only. 8 and 10 are the riskiest because they are UI-heavy and I cannot run them here.

## 8. Limits of this audit and of what I can deliver

- **Runtime is unverifiable here.** The spec's definition of done needs "works in the actual desktop environment". I can validate Rust, shell, Lua syntax and QML syntax; I cannot run QML against Quickshell/Hyprland. UI patches will ship as "statically validated, runtime-unverified" until you run a checklist on your machine. Each UI patch will include that checklist.
- **Performance numbers** (startup, idle RAM/CPU per profile) must be measured on your hardware. The repo targets Intel UHD 620 class machines. Patch 11 delivers a harness; I will not publish estimates as measurements.
- Not verified: CI run history; what Hyprland 0.57 specifically adds beyond Lua config (Lua config landed in 0.55 per end-4's README, so a 0.57 floor is plausible); `inspect.rs` and most of the settings pages beyond sampling.
- Read in full: README, onyx docs (audit, matrix, architecture), Cargo.toml, CI, `windowrules.lua`, `workspaces.lua`, `Standalone.qml`; in part: `performance.qml`, `Cava.qml`, `SettingsWindow.qml`. Everything else was grep- or structure-level.
