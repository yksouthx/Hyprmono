# Third-party notices

Hyprmono's own code is released under the MIT License (see [LICENSE](LICENSE)).
This file records what else the repository contains, depends on, or was
influenced by, and what is *not* here. It describes the repository at the
commit that introduced it; keep it current when dependencies or assets change.

## 1. Reference projects: ideas only, no code

Two projects were studied for architecture and design ideas. Both are licensed
**GPL-3.0**, which cannot be combined into an MIT-licensed work, so **no code
from either project may be copied into Hyprmono**.

| Project | Repository | License |
| --- | --- | --- |
| Caelestia Shell | https://github.com/caelestia-dots/shell | GPL-3.0 |
| end4pC++ (C++ Material 3 shell) | https://github.com/pctrade/end4pC | GPL-3.0 |

Not to be confused with `end-4/dots-hyprland`, a separate GPL-3.0 project.

What was checked, on 2026-12-16 against the upstream `master` of each project:

- Exact and near-identical (git similarity of 50% or more) file matches between
  the current tree and the repository's older trees (`77a2780^` and `c904d03`):
  none, apart from the default wallpaper and `LICENSE`.
- A normalized-line comparison (lines of 55 or more characters, excluding
  imports, comments and braces) of Hyprmono's QML, JavaScript, Rust, Lua, shell
  and Python against each upstream. Caelestia: 1 shared line,
  `acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton`, a
  standard Qt property assignment. end4pC: 0 shared lines.
- References to either project in the tree are limited to documentation about
  them and the legacy-cleanup script.

This is evidence, not a legal clearance: it cannot detect rewritten or
translated code. Design ideas (for example a single media-player selection
service, Quickshell's idle-inhibitor type for a caffeine mode, a dedicated
power-menu component) are re-implemented independently against public APIs, and
new work follows the rule above.

## 2. Git history before 2026-11-20

The repository began on 2026-06-29. Early history includes material that
appears to derive from HyDE (https://github.com/HyDE-Project/HyDE, license
GPL-3.0): the old tree contained paths such as `bin/Hyde`, `bin/Hyde-install`
and `bin/Configs/hyprdots.conf`, and commit messages describe a
"HyDE-inspired transformation". The MIT license was added on 2026-06-30.

That material was removed in `77a2780` (2026-11-20). The current tree has no
exact or near-identical file from it. **Older revisions of the history may
contain GPL-3.0 material, so check out and reuse only the current tree under
MIT.** How each old file originated was not investigated; this is an open
question for the project owner, not a conclusion.

## 3. Bundled assets

| File | Provenance |
| --- | --- |
| `onyx/assets/wall.webp` | Default wallpaper, 2048x1152. Present since 2026-11-20 (carried over from the older tree). **Author and license are not recorded in the repository.** Open item for the owner |
| `onyx/grub/background.png` | GRUB background, 1920x1080. Added 2026-12-13. **Author and license are not recorded.** Open item for the owner |

No font binaries are bundled. Fonts come from distribution packages
(`ttf-jetbrains-mono-nerd`, `noto-fonts`, `noto-fonts-emoji`).
`onyx/shell/Emoji.js` is a short hand-written list of Unicode characters with
search keywords.

## 4. Runtime dependencies (not redistributed)

Hyprland, Quickshell, greetd, cage, PipeWire, NetworkManager, BlueZ and the
other programs listed in [onyx/docs/dependencies.md](onyx/docs/dependencies.md)
are installed from the user's distribution packages. This repository does not
contain or redistribute them, and their licenses are their own. Check each
package's license before redistributing an installation image that includes
them.

## 5. Rust crates

`onyx-core` is built from source on the user's machine. Its dependencies are
fetched by Cargo and are not vendored here. The list below is generated from
`onyx/rust-core/Cargo.lock`: 33 third-party crates, none under a
copyleft license. Licenses are the ones declared in each crate's metadata.
When distributing a binary build of `onyx-core`, include the notices required by
these licenses.

| Crate | Version | License |
| --- | --- | --- |
| `anyhow` | 1.0.105 | MIT OR Apache-2.0 |
| `bytes` | 1.12.2 | MIT |
| `equivalent` | 1.0.3 | Apache-2.0 OR MIT |
| `errno` | 0.3.15 | MIT OR Apache-2.0 |
| `hashbrown` | 0.17.2 | MIT OR Apache-2.0 |
| `indexmap` | 2.15.0 | Apache-2.0 OR MIT |
| `itoa` | 1.0.19 | MIT OR Apache-2.0 |
| `libc` | 0.2.191 | MIT OR Apache-2.0 |
| `memchr` | 2.8.4 | Unlicense OR MIT |
| `mio` | 1.2.6 | MIT |
| `pin-project-lite` | 0.2.19 | Apache-2.0 OR MIT |
| `proc-macro2` | 1.0.107 | MIT OR Apache-2.0 |
| `quote` | 1.0.47 | MIT OR Apache-2.0 |
| `serde` | 1.0.230 | MIT OR Apache-2.0 |
| `serde_core` | 1.0.230 | MIT OR Apache-2.0 |
| `serde_derive` | 1.0.230 | MIT OR Apache-2.0 |
| `serde_json` | 1.0.157 | MIT OR Apache-2.0 |
| `serde_spanned` | 0.6.9 | MIT OR Apache-2.0 |
| `signal-hook-registry` | 1.4.9 | MIT OR Apache-2.0 |
| `socket2` | 0.6.7 | MIT OR Apache-2.0 |
| `syn` | 3.0.10 | MIT OR Apache-2.0 |
| `tokio` | 1.54.2 | MIT |
| `tokio-macros` | 2.7.2 | MIT |
| `toml` | 0.8.23 | MIT OR Apache-2.0 |
| `toml_datetime` | 0.6.11 | MIT OR Apache-2.0 |
| `toml_edit` | 0.22.27 | MIT OR Apache-2.0 |
| `toml_write` | 0.1.2 | MIT OR Apache-2.0 |
| `unicode-ident` | 1.0.27 | (MIT OR Apache-2.0) AND Unicode-3.0 |
| `wasi` | 0.11.1+wasi-snapshot-preview1 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| `windows-link` | 0.2.1 | MIT OR Apache-2.0 |
| `windows-sys` | 0.61.2 | MIT OR Apache-2.0 |
| `winnow` | 0.7.15 | MIT |
| `zmij` | 1.0.23 | MIT |
