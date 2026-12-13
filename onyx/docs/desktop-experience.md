# Desktop experience

ONYX is one desktop, not a collection of unrelated windows. The shell, backend,
login experience and boot menu share the same visual language and the same
configuration ownership rules.

## Visual language

The shared visual system is documented in
[visual-language.md](visual-language.md). In short: layered `obsidian`
surfaces, a one-pixel inner rim, a single accent edge, mono eyebrow labels and
a 16 px base radius. The `pill` bar groups modules into two floating capsules
with the Dynamic Island centred between them. All alternate bar layouts use
the same `PanelSurface` component, so changing layout does not change the
visual language.

Surfaces are intentionally cheap: gradients, borders and small colour/position
transitions only. There is no blur stack, shader effect or duplicate polling
behind the visual treatment.

## Graphical installer

Run from a Wayland session with Quickshell available:

```sh
./onyx/scripts/onyx-installer
```

The installer is a Quickshell window. It performs a read-only inspection first,
then shows the packages that are already present, the packages that are
missing, and optional components. The Install ONYX button is the only action
that changes the system. Administrative work is delegated to `pkexec`; the
terminal fallback remains available:

```sh
./onyx/scripts/install.sh --dry-run
./onyx/scripts/install.sh
```

The graphical flow never partitions a disk, never assumes a boot layout, and
does not modify GRUB unless the GRUB checkbox is selected. The terminal
installer also defaults to an explicit prompt before greetd or GRUB changes.

## First-run setup

On a new shell configuration, `Settings.firstRun` opens a nine-step wizard:

1. welcome and compatibility summary;
2. hardware and dependency inspection;
3. wallpaper selection;
4. theme selection;
5. top bar layout and position;
6. performance profile and effects;
7. optional services;
8. read-only GRUB inspection;
9. review and finish.

The finish action writes `~/.config/onyx/shell.json` and clears the first-run
flag. Every choice is available later in Settings.

## Settings

Open Settings from the bar, launcher, or:

```sh
onyx-settings
```

If the shell is running, `onyx-settings` uses its IPC handler. Otherwise it
starts the standalone settings root. The sidebar is scrollable and contains:

- General, Appearance, Themes, Wallpapers;
- Top bar and Dynamic Island;
- Widgets, Notifications, Control Center;
- Audio, Network, Bluetooth, Displays;
- Performance, Gaming Mode, Startup, Services, System updates;
- GRUB, System information;
- Profiles, Import & export, Backup & restore;
- Weather, Launcher, Advanced.

Audio, network and Bluetooth pages use the Quickshell services directly; they
do not start duplicate monitoring daemons. System updates are checked by the
backend and cached; installation is never automatic and requires confirmation.
GRUB changes always pass through the backend and require an explicit
confirmation. Profiles are ordinary JSON files
in `~/.config/onyx/profiles/`.

## Top bar and Dynamic Island

The default `pill` layout groups left and right modules into compact pills and
places the Dynamic Island at the visual center. The island has two states:

- media: active MPRIS player, artwork, title/artist and transport controls;
- profile: user, active ONYX profile, and CPU/RAM indicators.

Clicking the profile state opens the island menu. The menu switches ONYX
profiles (Balanced, Visual, Gaming), opens Settings, locks the session, or
performs restart/shutdown after a second confirmation click. Media state does
not poll: MPRIS events are supplied by Quickshell.

The island is optional. Disable it in Settings → Dynamic Island or select a
different bar layout in Settings → Top bar.

## Performance behavior

The shell is designed for an Intel Core i3-8130U, Intel UHD Graphics 620 and
8 GB RAM:

- one long-lived backend process;
- one shell process;
- event-driven media, notifications, audio, network and Hyprland state;
- one system sampler at a configurable interval;
- CAVA is held by the island only while media is playing;
- Gaming Mode slows sampling and removes motion/blur for matching fullscreen
  windows.

When changing a setting does not produce a visible difference, check
Settings → Services for backend state and Settings → System information for
the effective profile.
