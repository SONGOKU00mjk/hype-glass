# Design Lock — Explanation

This document explains the visual and motion decisions behind Hypr Glass: why the palettes, tokens, timings, glass surfaces and fonts are what they are. It is current as of the deployed rice (2026-12-31).

- `plan.md` remains the product spec.
- `preview/index.html` is the interactive visual reference.
- `config/hypr/rice/` holds the actual values; if this document and the config disagree, the config is the runtime truth and this document is a bug.

## 1. Themes and raw palettes

Seven palettes were copied read-only from `~/.config/niri/rice/themes/<id>/palette` into `config/hypr/rice/themes/<id>/palette` with matching SHA-256, along with `themes/index.tsv` copied byte-for-byte.

Default theme: **Violet Bloom** (`violet-bloom`); default wallpaper: **`91.png`**.

| Theme | Label | Wallpaper | Mode |
| --- | --- | --- | --- |
| `cappuccino` | Cappuccino | `67.jpg` | light (`prefer-light`) |
| `mocha` | Mocha | `76.png` | dark |
| `mauve` | Mauve | `81.png` | dark |
| `tokyo-night` | Tokyo Night | `13.png` | dark |
| `neon-tide` | Neon Tide | `91.png` | dark |
| `violet-bloom` | Violet Bloom | `91.png` | dark |
| `cobalt-noir` | Cobalt Noir | `91.png` | dark |

Palette keys are preserved exactly: `base`, `mantle`, `crust`, `surface0`, `surface1`, `surface2`, `text`, `subtext`, `accent`, `accent2`, `accent_fg`, `red`, `green`, `yellow`, `blue`, `mauve`, `teal`, `peach`, `island_bg`, `island_border`, `island_glow`, `shadow`, `mako_bg`, `foot_alpha`, plus the `regular0..7` / `bright0..7` ANSI sets.

## 2. Semantic token map

Raw palette values are never used directly in components; they flow through semantic roles into surfaces:

| Semantic token | Palette key(s) | Used by |
| --- | --- | --- |
| canvas | `base` | Hyprland background, foot/kitty background (with `foot_alpha`), foto canvas |
| raised | `mantle` | elevated panels, mako solid base (`mako_bg`) |
| inset | `crust` | root backdrop, segmented-control tracks |
| surface low / mid / high | `surface0` / `surface1` / `surface2` | chips, hovers, borders, elevation; `surface2` is **never** a text background |
| text primary | `text` | all labels, waybar, mako, foot, pickers |
| text muted | `subtext` | secondary labels, timestamps, hints |
| accent | `accent` | active border, focused workspace, cursor, picker highlight |
| accent secondary | `accent2` | gradient/secondary decorative accent only |
| on-accent | `accent_fg` | text/icon placed on `accent` |
| status | `red` / `green` / `yellow` / `blue` | error / success / warning / info |
| glass tint | `island_bg` | waybar capsules, foto popups, floating glass surfaces |
| glass rim | `island_border` | decorative translucent rim (supplementary) |
| glass glow | `island_glow` | accent glow / focus shadow |
| shadow | `shadow` | floating-window shadow (off in games) |
| notification surface | `mako_bg` | mako only — solid, never glass |
| terminal opacity | `foot_alpha` | foot/kitty opacity (solid fallback; state engine derives 0.35 while glass is active) |
| terminal ANSI | `regular0..7`, `bright0..7` | foot/kitty palette |

### Why some contrast pairs are documented exceptions

`python3 scripts/check-contrast.py` targets 4.5:1 for text and 3:1 for UI/accent pairs. Some pairs are intentionally exempt and the script fails on any *new* failure. Raw palettes are never modified to satisfy contrast.

- `island_border` on `base`/`mantle` (all 7 themes, 1.4:1–2.2:1): translucent decorative rim. It is supplementary; component identity never depends on it and no text sits on it.
- `cappuccino`: `subtext` on `mantle` (4.11:1) and `surface0` (3.43:1) — use `text` there. `accent` on `surface0` (2.92:1) — use `accent` on `base`/`mantle` (3.83:1 / 3.50:1). `yellow` on `base` (2.96:1) and `peach` on `base` (2.75:1) — terminal/semantic tokens only. `text` on `surface2` (4.31:1) — `surface2` is not a text background. `accent2` on `base`/`mantle` (2.11:1 / 1.92:1) and `accent_fg` on `accent2` (2.51:1) — `accent2` is decorative gradient only, never text background.
- `mauve`: `subtext` on `surface0` (4.26:1) — use `text` there; `text` on `surface2` (3.61:1) — `surface2` is not a text background.

All other checked pairs pass in all seven themes.

## 3. Motion lock

Preview durations (ms) convert to Hyprland `speed` in **deciseconds** by dividing by 100. There is no second timing scale.

| Token | minimal | fluid (default) | showoff |
| --- | --- | --- | --- |
| `dur-fast` | 80 ms → **0.8** | 140 ms → **1.4** | 220 ms → **2.2** |
| `dur-normal` | 120 ms → **1.2** | 220 ms → **2.2** | 380 ms → **3.8** |
| `dur-slow` | 180 ms → **1.8** | 340 ms → **3.4** | 560 ms → **5.6** |
| `dur-ws-slide` | 160 ms → **1.6** | 300 ms → **3.0** | 480 ms → **4.8** |
| `ease` bezier | `(.2,.75,.25,1)` | `(.22,.9,.24,1)` | `(.3,1.1,.3,1)` |
| `ease-spring` bezier | `(.2,.8,.3,1)` | `(.34,1.32,.4,1)` | `(.3,1.85,.38,1)` |
| windows spring physics | — (bezier) | mass 1, stiffness 100, damping 16 (ζ=0.80) | mass 1, stiffness 70, damping 8 (ζ=0.48) |

| Animation leaf | minimal | fluid | showoff |
| --- | --- | --- | --- |
| `global` enabled | true | true | true |
| `windows` | speed 1.2, `minimal_spring`, `popin 95%` | speed 2.2, `fluid_spring_physics`, `popin 90%` | speed 3.8, `showoff_spring_physics`, `popin 80%` |
| `windowsMove` | speed 0.8, `minimal_ease` | speed 1.4, `fluid_ease` | speed 2.2, `showoff_ease` |
| `layers` | speed 1.2, `minimal_ease`, `fade` | speed 2.2, `fluid_ease`, `fade` | speed 3.8, `showoff_ease`, `fade` |
| `fade` | speed 1.2, `minimal_ease` | speed 2.2, `fluid_ease` | speed 3.8, `showoff_ease` |
| `workspaces` | speed 1.6, `minimal_ease`, `slide` | speed 3.0, `fluid_ease`, `slide` | speed 4.8, `showoff_ease`, `slide` |
| `border` | speed 1.8, `minimal_ease` | speed 3.4, `fluid_ease` | speed 5.6, `showoff_ease` |
| `zoomFactor` | speed 1.2, `minimal_ease` | speed 2.2, `fluid_ease` | speed 3.8, `showoff_ease` |
| game mode | all animation disabled | all animation disabled | all animation disabled |

`windowsIn`/`windowsOut` inherit `windows`; `specialWorkspace` inherits `workspaces`. `borderangle`/`shadowangle`/`glowangle` are not loop-animated because loop styles render constantly at refresh rate. Game mode is the reduced-motion behavior: no animations.

### Added presets (`aurora`, `kinetic`)

These sit beside the original three; `fluid` remains the default.

| Preset | Curves | Leaves and styles |
| --- | --- | --- |
| `aurora` | `aurora_ease` bezier `(.16,.84,.24,1)`; `aurora_glide` bezier `(.32,.72,0,1)`; `aurora_spring` spring mass 1, stiffness 160, damping 14 | windows 2.6 `aurora_spring` `popin 88%`; windowsMove 1.8 `aurora_ease`; layers 2.2 `aurora_ease` `slide top`; fade 2.0; workspaces 3.2 `aurora_glide` `slidefade 20%`; specialWorkspace 3.2 `aurora_glide` `slidefadevert 20%`; border 4.0; zoomFactor 2.6 |
| `kinetic` | `kinetic_ease` bezier `(.2,.8,.2,1)`; `kinetic_bounce` bezier `(.34,1.56,.64,1)`; `kinetic_spring_physics` spring mass 1, stiffness 210, damping 14 | windows 2.0 `kinetic_spring_physics` `popin 82%`; windowsOut 1.2 `kinetic_ease` `popin 92%`; windowsMove 1.1; layers 1.6 `kinetic_bounce` `popin 94%`; fade 1.4; workspaces 2.0 `kinetic_bounce` `slidefade 12%`; specialWorkspace 2.0 `slidefadevert 12%`; border 2.0; zoomFactor 1.6 |

## 4. Glass surface lock

Native Hyprland blur stays **off** (`decoration.blur.enabled = false`); exactly one glass plugin owns glass. Never co-load HyprGlass and HyprLiquid.

| Surface | Glass | Native blur | Notes |
| --- | --- | --- | --- |
| foot / kitty terminals | yes, selected plugin | off | explicit tiled glass exceptions; `foot_alpha` is the solid/off fallback, state engine derives 0.35 alpha when glass is active |
| waybar capsules | yes, selected plugin | off | layer namespace `waybar`; solid fallback with glass off; glass-active capsule bg 0.12 + shadow 0.06 under a 0.08 contour mask threshold |
| foto popups | yes, selected plugin | off | layer namespace `foto`; glass-active window bg `base` at 0.12 alpha, transparent border |
| floating windows | yes, selected plugin | off | tiled windows other than foot/kitty stay opaque |
| overview UI | ScrollOverview | off | native overlay, no layer surface, not integrated with a glass engine |
| mako notifications | **no** | off | solid `mako_bg`; never glass |
| tiled apps (non-foot/kitty) | **no** | off | opaque |
| games / game content | **no** | off | no glass, animations, shadows, rounding or borders; immediate tearing allowed |

Chrome lock: `gaps_in = 8`, `gaps_out = 16`, `border_size = 2`, window `rounding = 14` (preview window radius 17px), waybar capsule radius 18px, foto popup radius 16px (hub 20px). Active border uses `accent`, inactive border uses `surface2` (decorative). Window active/inactive opacity is `1.0`; foot/kitty use `foot_alpha` as solid fallback and a state-derived 0.35 alpha with glass active. Shadows are on for floating windows and off in games.

Glass is drawn *under* client/layer content by both engines, so glass-active surfaces must be translucent; `island_bg`/`foot_alpha` remain the off/game fallbacks. See [STATE-ENGINE.md](STATE-ENGINE.md) for the derived tokens and the HyprGlass contour mask threshold that excludes CSS shadows.

## 5. Typography

| Role | Family | Evidence |
| --- | --- | --- |
| UI / waybar / foto | `JetBrainsMono Nerd Font` | `fc-match` resolves to `JetBrainsMono Nerd Font` (`JetBrainsMono NF` is also an alias) |
| Terminal (foot) | `ComicShannsMono Nerd Font` | `fc-match` resolves to `ComicShannsMono Nerd Font` |

`ComicShannsMono NF` is deliberately **not** used: `fc-match` resolves it to `Nimbus Mono PS`, a silent fallback. Both intended families are installed.

## 6. Resolved plugin decisions

The plugin questions left open at design time are settled in [PLUGIN-COMPATIBILITY.md](PLUGIN-COMPATIBILITY.md):

- **HyprGlass** is the default glass engine (pinned to 0.57.2, live PASS).
- **HyprLiquid** is the verified alternate engine, live-swappable, never co-loaded with HyprGlass.
- **ScrollOverview** is used for the overview; it has no upstream 0.57.2 pin, so retest after updates.
- Optional animation-extra plugins (dynamic cursors, genie/stretch minimize) are excluded unless verified clean on 0.57.2.
