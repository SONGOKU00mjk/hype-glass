# Hypr Glass Rice — Complete Build Plan

A self-contained **Hyprland 0.57.2 (Lua config)** rice modeled after your existing **niri** setup, borrowing **HyDE's** modular structure and glass-friendly UI feel *without* its destructive installer, with swappable real glass engines, a niri-like overview, curated animation presets, Foto-driven live switching, and a hard gaming mode.

> **Constraint:** Everything is self-contained under `~/.config/hypr/` and `~/.local/bin/hypr-rice*` using explicit config paths (`waybar -c`, `mako -c`, `foot -c`, `foto --config`). Your existing niri rice stays untouched until you explicitly opt in to `--replace-niri`.

---

## 1. System & Hardware Baseline

- **OS:** Arch Linux
- **GPU:** AMD RX 9050 / 9060 XT
- **Monitor:** `DP-1`, `1920x1080@180Hz`
- **CPU / RAM:** 12 cores / 15 GB
- **Display Manager:** `ly` (`niri.desktop` currently present)
- **Hyprland Version:** `0.57.2` (uses native **Lua** config: `hl.config`, `hl.animation`, `hl.window_rule`, `hl.bind`, etc.)
- **Already Installed:** `waybar`, `mako`, `foot`, `kitty`, `cliphist`, `grim`, `slurp`, `gamemode`, `mangohud`, `steam`, `umbriel`, `foto`, `wally` (plus Hyprland installed by user)
- **Not Added (by choice):** `hyprlock`, `hypridle`, `hyprshutdown`, `swaylock`, `wlogout`, `rofi`, `swaync`, `dunst`

---

## 2. Finalized Design Decisions

| Area | Decision |
| --- | --- |
| **HyDE integration** | Hybrid rebuild in this repo — HyDE-inspired structure & glass-friendly UI on top of your existing rice. No `HyDE/install.sh`. |
| **Glass engines** | Both `hyprglass` (v1.3.0, default) and `hyprliquid` (v0.3.0) supported and live-swappable via `hypr-rice glass set hyprglass\|hyprliquid\|off` or Foto picker. Native Hyprland blur stays **off**. |
| **Glass surfaces** | `foot` and `kitty` terminals, `waybar` capsule islands, `foto` popups, floating windows, overview UI. **Not** `mako`. Other tiled apps stay opaque. Auto-off for games/covering fullscreen (full-width keeps glass). |
| **Overview** | `yayuuu/hyprland-scroll-overview` (**ScrollOverview**) — vertical workspace strip (niri-style), live window previews, zoom animation, `Mod+O` toggle, **no blur**. Horizontal optional via one-line setting. |
| **Animations** | Five switchable presets (`minimal`, `fluid` default, `aurora`, `kinetic`, `showoff`) + auto-off in gaming. Plugins only included if they build cleanly against `0.57.2`. |
| **Layout** | Hyprland native `scrolling` layout as default (niri-like columns), with `dwindle`/`master` switchable. |
| **Keybinds** | `Super` = Mod, ported 1:1 from niri where possible; nearest scrolling/Hyprland equivalents for niri-only binds; no dead binds. |
| **App stack** | Keep existing apps only (`foot`, `kitty`, `mako`, `waybar`, `foto`, `wally`, `cliphist`, `grim`/`slurp`). **No** extra apps. |
| **Lock / Idle / Logout** | `Mod+Shift+E` kills the session instantly (like niri). No `hyprshutdown`, no `hyprlock`, no `hypridle`. `Super+Alt+L` removed. |
| **Themes** | Reuse your 7 existing themes (default: **Violet Bloom**, wallpaper `91.png`). Same palette keys, live switching. |
| **Switching UX** | Theme, animation and glass switching driven through **Foto** pickers with live preview on highlight, Enter accepts, Esc reverts — dedicated keys and a Foto hub (`Mod+Shift+Space`). Wallpapers follow the active theme via `hypr-rice theme set` and `wally`; there is no separate wallpaper picker. |
| **Gaming mode** | Auto per-window rules for games + `Mod+Shift+G` instant toggle (hides waybar, 2s `GAME ON` toast, mako DND, kills glass/animations/shadows/rounding, enables VRR + tearing). |
| **Rollout** | Self-contained repo with `install.sh` + opt-in `--replace-niri` flag to clean up niri later. |
| **HTML demo** | Single self-contained `preview/index.html` with embedded `91.png`, toolbar + keyboard/mouse navigation across all screens/flows. |

---

## 3. Repository Layout

```text
/mnt/Movies/Obs/Hyprland-config/
├── plan.md                      # This document
├── README.md                    # Install guide, keybind table, niri→Hyprland notes, plugin compat
├── install.sh                   # Idempotent installer (optional --replace-niri flag)
├── preview/
│   └── index.html               # Single-file interactive demo (embedded wallpapers, all flows)
└── config/
    ├── hypr/
    │   ├── hyprland.lua         # Entry point: requires all modules in config.d/
    │   ├── config.d/
    │   │   ├── monitors.lua     # DP-1 1920x1080@180Hz
    │   │   ├── env.lua          # Wayland/AMD/cursor/toolkit env vars
    │   │   ├── general.lua      # Gaps, borders, scrolling layout default
    │   │   ├── input.lua        # Keyboard, mouse, scroll, repeat
    │   │   ├── cursor.lua       # Cursor theme, size, dynamic cursor settings
    │   │   ├── animations.lua   # Loads active preset (minimal | fluid | aurora | kinetic | showoff)
    │   │   ├── keybinds.lua     # Full niri-ported binds + gaming/glass/hub binds
    │   │   ├── window-rules.lua # Glass, floating, opacity, scrolling rules
    │   │   ├── layer-rules.lua  # Waybar & foto glass; mako excluded
    │   │   ├── plugins.lua      # ScrollOverview + active glass engine loader
    │   │   ├── gaming.lua       # Auto game rules, VRR, tearing, game-mode overrides
    │   │   └── startup.lua      # Launches waybar, mako, cliphist, wally with explicit paths
    │   ├── rice/
    │   │   ├── themes/          # 7 existing themes (Violet Bloom default)
    │   │   ├── animations/      # minimal.lua, fluid.lua, aurora.lua, kinetic.lua, showoff.lua
    │   │   ├── glass/           # hyprglass.lua, hyprliquid.lua, off.lua
    │   │   ├── templates/       # Templates rendered into current/ on switch
    │   │   ├── state/           # Active theme, animation, glass, game-mode state
    │   │   └── current/         # Generated active config snippets
    │   ├── waybar/              # Hyprland-adapted capsule islands config + scripts + rice CSS
    │   ├── mako/                # Config + rice theme (NO glass)
    │   ├── foot/                # foot.ini + rice.ini (glass terminal)
    │   ├── kitty/               # kitty.conf (explicit glass terminal config)
    │   └── foto/                # config.toml + rice theme + script-mode picker configs
    └── bin/
        ├── hypr-rice            # CLI: theme | animation | glass | wallpaper | game | menu | status
        └── hypr-rice-menu       # Foto script-mode pickers (live preview) + Foto hub
```

### Deployment Targets (`install.sh`)
- `config/hypr/` → `~/.config/hypr/`
- `config/bin/hypr-rice*` → `~/.local/bin/hypr-rice*`
- Explicit daemon invocations in `startup.lua`:
  - `waybar -c ~/.config/hypr/waybar/config.jsonc -s ~/.config/hypr/waybar/style.css`
  - `mako -c ~/.config/hypr/mako/config`
  - `foot -c ~/.config/hypr/foot/foot.ini`
  - `foto --config ~/.config/hypr/foto/config.toml`
  - `wally` (wallpaper setter)

---

## 4. Plugins & Glass Engines

All plugins must be verified against **Hyprland 0.57.2**.

| Component | Source / Package | Purpose | Config Notes |
| --- | --- | --- | --- |
| **ScrollOverview** | `yayuuu/hyprland-scroll-overview` | Niri-like vertical workspace strip overview | Lua config, `Mod+O`, live previews, zoom animation, **no blur**, horizontal option available. |
| **HyprGlass** *(default)* | `hyprglass` v1.3.0 (`hyprpm` / pinned) | True refraction / lens / chromatic rim glass | `clear`/`lens` preset, specular rim, replaces Hyprland blur, per-window & per-layer control. |
| **HyprLiquid** *(alternate)* | `hyprliquid` v0.3.0 (AUR) | Alternate glass engine (`liquid_glass` material) | Lua-ready, supports `liquid_glass`, `acrylic`, `mica`, `aero`. Live-swappable with HyprGlass. |
| **Optional animation extras** | Verified `hyprpm` plugins only | Dynamic cursors, genie/stretch minimize | Included in `fluid`/`showoff` *only* if they build cleanly on `0.57.2`. |

**Glass swapping:** `hypr-rice glass set hyprglass|hyprliquid|off` unloads the inactive plugin and loads/applies the active one live with no session restart.

---

## 5. Look, Themes & Typography

- **Themes:** Copy all 7 existing themes from your niri rice. Default: **Violet Bloom** with wallpaper `91.png`.
- **Live palette targets:**
  - Hyprland active/inactive borders & glass tint
  - Waybar capsule islands CSS (`hyprland/workspaces`, `hyprland/window`, `hyprland/language`, temps, CPU, mem, net, pulse, clock, tray, + `GAME` badge)
  - Mako notification colors *(solid, no glass)*
  - Foot terminal palette *(glass enabled)*
  - Kitty terminal palette *(glass enabled)*
  - Foto launcher & picker theme *(glass enabled)*
  - Wallpaper via `wally`
- **Fonts:** Installed families unchanged (verified 2026-12-30)
  - **UI / Waybar / Foto:** `JetBrainsMono Nerd Font` (also exposes the `JetBrainsMono NF` alias)
  - **Terminal (`foot`):** `ComicShannsMono Nerd Font`
  - **Terminal (`kitty`):** `CaskaydiaCove Nerd Font Mono`
  - The earlier shorthand `ComicShannsMono NF` is not a valid Fontconfig alias and silently falls back; use the real family name shown above.

---

## 6. Switching UX (All via Foto)

Every picker uses `hypr-rice-menu` in Foto script mode with **live preview on highlight**, `Enter` to confirm, and `Esc` to revert.

| Keybind | Command | Picker |
| --- | --- | --- |
| `Mod+Shift+T` | `hypr-rice menu theme` | Themes (7 presets) |
| `Mod+Shift+A` | `hypr-rice menu animation` | Animations (`minimal` / `fluid` / `aurora` / `kinetic` / `showoff`) |
| `Mod+Shift+X` | `hypr-rice menu glass` | Glass engine (`HyprGlass` / `HyprLiquid` / `Off`) |
| `Mod+Shift+Space` | `hypr-rice menu hub` | **Foto Hub** — themes, animations, glass + Game Mode toggle |
| `Mod+Shift+G` | `hypr-rice game toggle` | Instant Game Mode toggle (no picker, usable mid-game) |

---

## 7. Animation Presets

All defined natively in Lua under `config/hypr/rice/animations/`:

1. **`minimal`**
   - Fast bezier curves
   - 95% popin, quick fades and slides
   - No extra animation plugins beyond ScrollOverview
2. **`fluid`** *(default)*
   - Spring physics on windows
   - Smooth workspace slides, layer fades, ScrollOverview zoom
   - Subtle border glow + dynamic cursors (if verified on `0.57.2`)
3. **`aurora`**
   - Soft spring windows (`popin 88%`)
   - `slidefade 20%` workspaces and top-sliding layers
   - Special workspace slidefade
4. **`kinetic`**
   - Snappy spring pop-in (`popin 82%`), quick windows-out popin
   - Bouncy layer popin and `slidefade 12%` workspaces
5. **`showoff`**
   - Slower bouncy springs
   - 80% popin
   - Brighter border / glass focus light, stronger cursor physics
   - Genie/stretch minimize *only if verified on `0.57.2`*

All animations automatically turn **off** when Game Mode is active or a matched game window is focused/fullscreen.

---

## 8. Keybind Map (niri → Hyprland 0.57.2 Lua)

`Mod` = `Super`.

| Category | Keybind | Action |
| --- | --- | --- |
| **Focus** | `Mod+H/J/K/L` & Arrows | Move focus left / down / up / right |
| **Move window** | `Mod+Ctrl+H/J/K/L` & Arrows | Move window in direction |
| **Workspaces** | `Mod+U` / `Mod+I` & `PgUp`/`PgDn` | Previous / next workspace |
| **Workspaces** | `Mod+1..9` | Switch to workspace 1–9 |
| **Workspaces** | `Mod+Shift+1..9` | Move window to workspace 1–9 |
| **Workspaces** | `Mod+Wheel Up/Down` | Cycle workspaces |
| **Overview** | `Mod+O` | Toggle ScrollOverview (vertical strip, no blur) |
| **Apps** | `Mod+T` | Terminal (`foot` with Hyprland config) |
| **Apps** | `Mod+A` | Launcher (`foto`) |
| **Apps** | `Mod+D` | Clipboard (`cliphist` via `foto`) |
| **Apps** | `Mod+E` | File manager |
| **Apps** | `Mod+B` | Browser |
| **Apps** | `Mod+G` | Irori |
| **Window** | `Mod+Q` | Close active window |
| **Layout** | `Mod+R` | Cycle scrolling column width preset |
| **Layout** | `Mod+F` | Toggle full width (maximize column) |
| **Layout** | `Mod+Shift+F` | Toggle fullscreen |
| **Layout** | `Mod+V` | Toggle floating |
| **Layout** | `Mod+W` | Toggle tabbed group |
| **Layout** | `Mod+C` | Center current column (nearest equivalent) |
| **Screenshots** | `Print` / `Ctrl+Print` / `Alt+Print` | Region / screen / window (`grim` + `slurp`) |
| **Media** | `XF86Audio*` / `XF86MonBrightness*` | Volume & playback via `wpctl` / `playerctl` |
| **Pickers** | `Mod+Shift+T/A/X` | Theme / Animation / Glass pickers |
| **Hub** | `Mod+Shift+Space` | Foto Hub (all switchers + Game Mode) |
| **Gaming** | `Mod+Shift+G` | Toggle Game Mode |
| **Cheat sheet** | `Mod+Shift+Slash` | Keybind cheat sheet rendered via `foto` |
| **Monitors** | `Mod+Shift+P` | Monitors off (`dpms off`) |
| **Session** | `Mod+Shift+E` | Kill Hyprland session immediately |
| **Removed** | ~~`Super+Alt+L`~~ | Dropped (no locker / no `hyprlock` / no `hypridle`) |

> Niri-only binds with no exact Hyprland equivalent are either mapped to the closest scrolling-layout action above or documented as unmapped in `README.md` with no dead binds.

---

## 9. Gaming Mode & Auto Rules

### Automatic per-window rules (`config/hypr/config.d/gaming.lua`)
Matched classes/titles: `steam_app_*`, `*.exe`, `lutris`, `heroic`, `gamescope`, `mpv-vrr`.

- Glass / blur: **off**
- Animations: **off**
- Shadows, rounding, borders: **off**
- VRR (`vrr`): **on-demand**
- Tearing (`immediate`): **enabled**

### Manual toggle (`Mod+Shift+G`)
- Stops `waybar` completely (no polling while gaming) and shows a 2-second `GAME ON` toast via `mako`, then stops `mako` too
- Saves a snapshot (`waybar_running/visible`, `mako_running/dnd`) before stopping, and restarts both from it when toggled off
- Kills glass, animations, shadows, and rounding globally
- Enables fullscreen game/video VRR (`misc.vrr = 3`) + tearing
- Toggling off restores apps, DND, effects and options cleanly

---

## 10. Interactive HTML Preview (`preview/index.html`)

Single self-contained HTML file (no network, `91.png` embedded).

- **Top toolbar:** Theme switcher (all 7), animation preset (`minimal` / `fluid` / `aurora` / `kinetic` / `showoff`), glass engine (`hyprglass` / `hyprliquid` / `off`), Game Mode toggle.
- **Interactive flows (click + keyboard with browser-safe `Ctrl`/`Cmd`):**
  1. **Desktop** — waybar capsule islands, glass `foot`, non-glass `mako`, floating window
  2. **Overview** — vertical ScrollOverview strip with zoom animation, no blur
  3. **Launcher / Clipboard** — glass `foto` overlay
  4. **Foto Pickers & Hub** — live preview on hover/highlight (`Theme`, `Animation`, `Glass`, `Hub`)
  5. **Game Mode** — bar auto-hidden, `GAME ON` toast, effects stripped
  6. **Monitors Off** — dark DPMS preview

---

## 11. Installer (`install.sh`)

- **Default mode (`./install.sh`):**
  - Checks required commands and, after confirmation (`-y` for non-interactive), installs missing packages via `paru`/`pacman` (`hyprland`, `waybar`, `mako`, `foot`, `kitty`, `grim`, `slurp`, `cliphist`, etc.) — no `hyprlock`, `hypridle`, or `hyprshutdown`. `--no-packages` skips package handling.
  - Backs up existing `~/.config/hypr`, `~/.local/bin/hypr-rice*`, kitty config files and installed plugins to `~/.local/state/hypr-rice/backups/<timestamp>-<pid>/`.
  - Preserves current `theme`, `animation`, `glass`, `game-mode` and `wallpaper` state, copies `config/hypr` → `~/.config/hypr`, `config/bin/*` → `~/.local/bin`, prebuilt plugins → `~/.local/lib/hypr-rice`, and wires the kitty include + `theme.conf` stub idempotently.
- Renders state, reloads Hyprland when live (`--no-reload` skips), checks `configerrors`, reloads waybar/mako if running, and rolls back config/bin/kitty/plugins from the backup on reload failure.
- Plugin files are never overwritten in place while mapped: identical artifacts are skipped, differing ones are atomically renamed, and a changed plugin skips live reload with a restart instruction.
  - `--dry-run` validates staging/rendering and prints actions without changing user files. Never touches `~/.config/niri` unless `--replace-niri` is passed.
- **Cleanup mode (`./install.sh --replace-niri`):**
  - Opt-in flag to back up and remove niri user configs and user session entries so Hyprland is the only session in `ly`; a system session file is reported with its manual `sudo rm` command.

---

## 12. Build Checklist

- [ ] Build `preview/index.html` (single-file interactive demo with embedded `91.png`)
- [ ] Create `config/hypr/hyprland.lua` and all `config.d/*.lua` modules (verified against Hyprland 0.57.2 Lua API)
- [ ] Copy 7 existing themes into `config/hypr/rice/themes/` and create `templates/`
- [x] Create animation presets: `minimal.lua`, `fluid.lua`, `aurora.lua`, `kinetic.lua`, `showoff.lua`
- [ ] Create glass configs: `hyprglass.lua`, `hyprliquid.lua`, `off.lua`
- [ ] Port `waybar`, `mako` (no glass), `foot` (glass), and `foto` configs with explicit paths
- [ ] Write `config/bin/hypr-rice` and `config/bin/hypr-rice-menu` (pickers + hub + live preview)
- [x] Write `install.sh` (with backups, dry-run, state preservation, kitty wiring, rollback and optional `--replace-niri`) and update `README.md`
- [ ] Verify plugin builds on Hyprland `0.57.2` (`ScrollOverview`, `hyprglass`, `hyprliquid`, optional extras)
- [ ] Apply to `~/.config/hypr/` and test in Hyprland session
