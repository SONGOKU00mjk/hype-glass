# Hypr Glass

A self-contained **Hyprland 0.57.2 (Lua)** desktop rice built around real glass: HyprGlass and HyprLiquid materials, frosted capsule islands, glass terminals, a niri-style overview, curated motion presets, and a single state engine for themes, animations, glass and game mode.

![HyprGlass desktop](screenshots/desktop-hyprglass.png)

## Screenshots

| HyprGlass (default) | HyprLiquid |
| --- | --- |
| ![HyprGlass desktop](screenshots/desktop-hyprglass.png) | ![HyprLiquid desktop](screenshots/desktop-hyprliquid.png) |
| Frosted lens material on waybar, foot and the wallpaper | Liquid glass with dispersion on the same layout |

| Foto glass popup | Cappuccino light theme |
| --- | --- |
| ![Foto glass popup](screenshots/foto-glass.png) | ![Cappuccino light theme](screenshots/theme-cappuccino.png) |
| Floating Foto launcher popup with glass behind it | Light Cappuccino palette with HyprGlass |

![Overview preview](screenshots/overview-preview.png)

_Overview scene from the interactive preview: ScrollOverview vertical workspace cards, no blur._

## Features

- **Hyprland 0.57.2 Lua config** in `config/hypr/` — modular `config.d/*.lua`, scrolling layout, explicit config paths for every app.
- **Two real glass engines** — `hyprglass` (default frosted lens preset) and `hyprliquid` (liquid glass with dispersion), live-swappable with `hypr-rice glass set hyprglass|hyprliquid|off` or `Mod+Shift+X`.
- **Glass surfaces** — waybar capsule islands, `foot` and `kitty` terminals, the floating `foto` launcher popup, and floating windows. `mako` stays solid and other tiled apps stay opaque. Covering fullscreen and game content disable glass automatically; full-width (`Mod+F`) keeps it.
- **Seven themes** — Cappuccino (light), Mocha, Mauve, Tokyo Night, Neon Tide, Violet Bloom (default) and Cobalt Noir. Switching a theme updates Hyprland borders, waybar, mako, foot, kitty, foto and the wally wallpaper.
- **Five animation presets** — `minimal`, `fluid` (default), `aurora` (silky slidefade), `kinetic` (snappy springs) and `showoff`.
- **ScrollOverview** — `Mod+O` opens a vertical workspace overview with live previews, spaced workspace cards and shadows.
- **Game mode** — automatic game window rules plus a `Mod+Shift+G` toggle: stops waybar and mako polling, strips glass/animations/shadows/rounding, enables tearing and fullscreen game/video VRR, and restores everything on exit.
- **Single state owner** — `hypr-rice` renders `rice/current/` from `rice/state/`; `hypr-rice-menu` powers the Foto pickers and hub. Generated files are never hand-edited.

## Requirements

- Hyprland **0.57.2** with Lua config support
- `waybar`, `mako`, `foot`, `kitty`, `foto`, `wally`, `cliphist`, `grim`, `slurp`, `playerctl`, `brightnessctl`
- Fonts: `JetBrainsMono Nerd Font` (UI, waybar, foto) and `ComicShannsMono Nerd Font` (foot terminals)
- Plugins live outside the repo at `~/.local/lib/hypr-rice/`:
  - `hyprglass.so` v1.3.0 (pinned `11c0dd6`, built from source)
  - `libhyprliquid.so` v0.3.0 (pinned `16abd07`, built from source)
  - `scrolloverview.so` (`3f8df166` main build; no 0.57.2 pin upstream — retest after updates)

## Quick start

Preview what the installer will do, then install or update:

```bash
./install.sh --dry-run    # preview actions; validates state rendering, changes nothing
./install.sh              # install or update (prompts before installing missing packages)
```

The installer:

- backs up existing `~/.config/hypr`, `~/.local/bin/hypr-rice*`, kitty config files and installed plugins under `~/.local/state/hypr-rice/backups/<timestamp>-<pid>/`;
- preserves your current theme, animation, glass, game-mode and wallpaper state while replacing the config tree;
- renders `rice/current/`, copies the prebuilt plugins from `tests/plugins/` into `~/.local/lib/hypr-rice/`, and adds the kitty include to `~/.config/kitty/kitty.conf` once;
- leaves identical plugin files untouched, swaps changed plugins atomically, and skips the live reload when plugin binaries change (asking for a session restart instead);
- reloads Hyprland in a live session, checks `hyprctl configerrors`, restarts waybar/mako if running, and rolls back on reload failure.

Options: `--dry-run`, `--no-packages`, `--no-reload`, `-y/--yes`, `--replace-niri` (opt-in: backs up and removes niri user configs and the user session entry; prints the sudo command if a system session file remains).

Manual fallback: copy `config/hypr/.` to `~/.config/hypr/`, copy `config/bin/hypr-rice*` to `~/.local/bin/` (`chmod +x`), copy the three `.so` files from `tests/plugins/` to `~/.local/lib/hypr-rice/`, run `hypr-rice render`, `hyprctl reload`, and `pkill -SIGUSR2 -x waybar`.

Rollback: copy `hypr/`, `bin/`, `kitty/` and `plugins/` back from the printed backup directory, then run `hyprctl reload` and `pkill -SIGUSR2 waybar`.

## Everyday commands

```bash
hypr-rice status
hypr-rice theme current|list|set <id> [--no-wallpaper]
hypr-rice animation current|list|set <minimal|fluid|aurora|kinetic|showoff>
hypr-rice glass current|list|set <hyprglass|hyprliquid|off>
hypr-rice game toggle|on|off|current
hypr-rice wallpaper current|set <path>|apply <path>|restore
hypr-rice menu theme|animation|glass|hub
```

Wallpapers follow the active theme (`theme set <id>` also applies the theme's wallpaper through `wally`). There is no separate wallpaper picker.

## Keybinds (`Mod` = `Super`)

| Keybind | Action |
| --- | --- |
| `Mod+H/J/K/L` or arrows | Focus left/down/up/right |
| `Mod+Ctrl+H/J/K/L` or arrows | Move window |
| `Mod+U` / `Mod+I`, `PgDn` / `PgUp` | Next / previous workspace |
| `Mod+1..9` / `Mod+Shift+1..9` | Switch workspace / move window to workspace |
| `Mod+O` | Toggle ScrollOverview |
| `Mod+T` | Foot terminal |
| `Mod+A` | Foto launcher |
| `Mod+D` | Clipboard history |
| `Mod+E` / `Mod+B` / `Mod+G` | Files / browser / Irori |
| `Mod+Q` | Close active window |
| `Mod+R` | Cycle scrolling column width preset |
| `Mod+F` | Toggle full width (maximized column, keeps bar) |
| `Mod+Shift+F` | Toggle fullscreen (covering screen) |
| `Mod+V` / `Mod+W` / `Mod+C` | Toggle floating / tabbed group / center column |
| `Print` / `Ctrl+Print` / `Alt+Print` | Screenshot region / screen / window (`grim` + `slurp`) |
| `XF86Audio*` / `XF86MonBrightness*` | Volume / playback / brightness |
| `Mod+Shift+T` / `Mod+Shift+A` / `Mod+Shift+X` | Theme / animation / glass pickers |
| `Mod+Shift+Space` | Foto hub (themes, animations, glass, game mode, cheat sheet, monitors off, exit) |
| `Mod+Shift+G` | Toggle game mode |
| `Mod+Shift+Slash` | Keybind cheat sheet |
| `Mod+Shift+P` | Monitors off (DPMS) |
| `Mod+Shift+E` | Exit Hyprland immediately |

Kitty launched normally picks up the rice palette and glass opacity: `~/.config/kitty/kitty.conf` includes `~/.config/hypr/kitty/kitty.conf`, which includes the generated `rice/current/kitty.conf`.

## Repository layout

```text
config/hypr/hyprland.lua          # entry point; requires config.d modules
config/hypr/config.d/             # monitors, env, general, input, cursor, plugins,
                                  # animations, keybinds, window/layer rules, gaming, startup
config/hypr/rice/themes/          # 7 locked palettes + index.tsv
config/hypr/rice/animations/      # minimal, fluid, aurora, kinetic, showoff + meta.tsv
config/hypr/rice/glass/           # hyprglass, hyprliquid, off + meta.tsv
config/hypr/rice/templates/       # theme, game, waybar.css, foot.ini, kitty.conf,
                                  # mako-theme.conf, foto.rasi templates
config/hypr/rice/state/           # theme, animation, glass, game-mode, wallpaper
config/hypr/rice/current/         # generated by hypr-rice (never hand-edit)
config/hypr/{waybar,mako,foot,kitty,foto}/
config/bin/hypr-rice              # state owner/switcher/renderer
config/bin/hypr-rice-menu         # Foto script-mode pickers + hub + cheat sheet
preview/index.html                # self-contained interactive preview
screenshots/                      # repository screenshots
tests/                            # nested/live tests, plugin artifacts, recorded evidence
docs/                             # tutorial, how-to, reference, explanation, workflow
```

## Verification at a glance

- `Hyprland --config ./config/hypr/hyprland.lua --verify-config` → `config ok`
- Offline render/parse matrix: 7 themes × 5 animations × 3 glass states × 2 game states = **210/210** `config ok`
- `./scripts/preflight.sh` → 0 failures (one ScrollOverview unpinned warning); `python3 scripts/check-contrast.py` → pass
- Live checks: `hyprctl configerrors` empty across theme/animation/glass/game switches; both glass engines render on foot, kitty, waybar and Foto; game mode restores; overview opens with no runtime error
- Installer tests: staged-HOME fresh, state-preserving, idempotent, `--dry-run` and `--replace-niri` paths, plus a live re-run

## Documentation

- [docs/RICING-GUIDE.md](docs/RICING-GUIDE.md) — **Tutorial**: install, make your first switches, verify, recover
- [docs/AGENT-WORKFLOW.md](docs/AGENT-WORKFLOW.md) — **How-to**: contributor and agent workflow, phases, gates, skills
- [docs/STATE-ENGINE.md](docs/STATE-ENGINE.md) — **Reference**: CLI, state files, generated tokens, verification record
- [docs/DESIGN-LOCK.md](docs/DESIGN-LOCK.md) — **Explanation**: palettes, contrast exceptions, motion, glass surfaces, typography
- [docs/PLUGIN-COMPATIBILITY.md](docs/PLUGIN-COMPATIBILITY.md) — **Reference**: plugin pins, builds, live evidence and limits
- [plan.md](plan.md) — product specification and design decisions

## Known gaps

- ScrollOverview has no upstream 0.57.2 commit pin; rebuild and retest after Hyprland or plugin updates.
- No lock or idle app by design (`hyprlock`/`hypridle` omitted); `Mod+Shift+E` exits the session.
- Heavy glass blur can strain low-end GPUs: lower `blur_strength` in `config/hypr/rice/glass/hyprglass.lua` or use the `off` glass engine.
- VRR follows global `misc.vrr = 3` (fullscreen `game`/`video` only); enable Adaptive Sync in the monitor OSD and verify with a real fullscreen game.
