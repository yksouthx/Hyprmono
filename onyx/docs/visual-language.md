# ONYX visual language

ONYX uses one visual system across the bar, launcher, panels, settings,
first-run setup, greeter, installer and boot menu. The goal is a quiet,
technical desktop with clear hierarchy and very little GPU work.

## Palette and depth

The default `obsidian` palette is a layered near-black rather than a flat
black. `Theme.qml` exposes semantic tokens, so every surface follows the active
palette and the user's accent colour:

- `bg` — the compositor/background layer;
- `surface`, `surfaceAlt`, `surfaceHigh` — raised content and controls;
- `panel` — the translucent shell layer used by panels and the bar;
- `border`, `borderStrong`, `hairline` — separation without heavy shadows;
- `fg`, `muted`, `textFaint` — three levels of readable text hierarchy;
- `accent`, `accentSoft`, `accentBorder`, `onAccent` — the single interactive
  signal colour.

Depth comes from a restrained top-to-bottom surface gradient, a one-pixel
inner rim, and a hairline border. ONYX does not depend on blur, shaders or a
large effects stack. This keeps panels legible on the Intel UHD 620 target and
avoids extra compositor work.

## Shared primitives

Reusable QML components live in `onyx/shell/components/`:

- `PanelSurface.qml` — gradient panel, inner rim, border and optional accent
  edge. Used by floating panels, the pill bar, widget cards, settings and the
  first-run wizard.
- `IconButton.qml` — consistent icon/close/active button with fast colour
  transitions.
- `ActionButton.qml` — labelled action button with an icon and an optional
  primary state.
- `SectionHeader.qml` — uppercase mono label, hairline rule and optional
  detail text.
- `KeyCap.qml` — compact keyboard-hint keycap.

Using these primitives keeps radius, border contrast and hover behaviour the
same in every surface. A component should be added here before a new one-off
button or card is introduced.

## Typography

- `JetBrainsMono Nerd Font` is used for the ONYX wordmark, eyebrow labels,
  numbers, keyboard hints and small technical values.
- `Noto Sans` is used for prose, descriptions and longer labels.
- Eyebrows use uppercase mono text with generous letter spacing. They establish
  the location in the interface without adding a second title bar.
- Headings are light-weight with modest letter spacing. Avoid bold everywhere;
  bold is reserved for the active item or the primary action.

## Layout rhythm

- Base spacing comes from `Theme.dp()`; text sizes come from `Theme.fs()`.
- Radius is controlled by `Settings.cornerRadius` (16 by default). Small
  controls use `radiusSmall`; floating panels use `radiusLarge`.
- The default `pill` bar groups left and right modules into two capsules and
  keeps the Dynamic Island centred. The capsule is inset from the bar edge so
  the bar reads as a floating object instead of a full-width strip.
- All bar layouts use the same `PanelSurface` treatment. Switching layouts
  changes composition, not the visual language.
- Panels use a 12 px inner rhythm and 8 px control spacing. Section headings
  add a horizontal rule, which makes long control centres scannable without
  adding more card backgrounds.

## Interaction states

- Hover uses `Theme.hover`; selected/active uses `Theme.accentSoft` plus
  `Theme.accentBorder`.
- Active items also receive a one- or two-pixel accent edge. This makes state
  visible without relying only on colour.
- Transitions are limited to colour, position and small geometry changes. They
  respect `Theme.motion`, `Settings.animations` and Gaming Mode.
- Destructive actions use the danger colour only for the confirmation state;
  the initial button remains neutral.

## Customisation

Users can change the result without editing QML:

- Settings → Appearance: palette, accent, opacity, corner radius, UI scale,
  font scale and animation speed.
- Settings → Top bar: layout, position, height, margins and module order.
- Settings → Dynamic Island: visibility, width, media and profile states.
- Settings → Themes: switch the five built-in palettes.
- `~/.config/onyx/shell.json` stores the same values for dotfile management.

When adding a new surface, use the semantic tokens and shared primitives; do
not hardcode a new grey. When a new palette is added, add it to `Theme.qml` and
the theme selectors in the setup wizard and graphical installer.
