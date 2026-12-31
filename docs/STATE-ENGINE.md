# State Engine — Reference

`config/bin/hypr-rice` (deployed as `~/.local/bin/hypr-rice`) is the single owner of theme, animation, glass, game mode and wallpaper. `config/bin/hypr-rice-menu` is its Foto script-mode picker backend.

## State files

| File | Values (default) |
| --- | --- |
| `config/hypr/rice/state/theme` | 7 theme ids (`violet-bloom`) |
| `config/hypr/rice/state/animation` | `minimal` / `fluid` / `aurora` / `kinetic` / `showoff` (`fluid`) |
| `config/hypr/rice/state/glass` | `hyprglass` / `hyprliquid` / `off` (`hyprglass`) |
| `config/hypr/rice/state/game-mode` | `on` / `off` (`off`) |
| `config/hypr/rice/state/wallpaper` | absolute image path (for example `~/Pictures/Wallpapers/91.png`) |
| `config/hypr/rice/current/state.lua` | **generated** single Lua file — never hand-edit |
| `config/hypr/rice/current/` | generated surface files: `kitty.conf`, `waybar.css`, `foot.ini`, `mako-theme.conf`, `foto.rasi` |

`hypr-rice render` atomically renders the generated files from the five state files plus the selected palette, animation preset, glass snippet and game-mode template. The generated `state.lua` starts with `-- hypr-rice state: key=value` metadata lines; `hypr-rice status` uses them to report `in sync` or `stale`.

### Render sources

- `config/hypr/rice/themes/<id>/palette` plus `index.tsv` metadata (label, wallpaper, mode)
- `config/hypr/rice/animations/*.lua` plus `meta.tsv`
- `config/hypr/rice/glass/*.lua` plus `meta.tsv`
- `config/hypr/rice/templates/{theme,game-off,game-on}.lua.tpl` and `waybar.css.tpl`, `foot.ini.tpl`, `kitty.conf.tpl`, `mako-theme.conf.tpl`, `foto.rasi.tpl`
- palette values converted to `rgb(...)`, `rgba(RRGGBBAA)` and `0xRRGGBBAA` in `hypr-rice`

## Glass-active surface tokens

HyprGlass and HyprLiquid draw their material *under* client/layer content, so an opaque surface would hide the glass. When glass is `hyprglass` or `hyprliquid` and game mode is `off`, `render_state` derives translucent tokens from the palette. With glass `off` or game mode `on`, the solid palette fallbacks are used (`island_bg` 0.86, `shadow` 0.52, `foot_alpha`, opaque foto background).

| Surface | Glass-active value | Notes |
| --- | --- | --- |
| waybar capsule bg | `island_bg` RGB at alpha 0.12 | HyprGlass layer uses `mask_mode = contour`, `mask_threshold = 0.08` so only the capsule shape is glassed |
| waybar shadow | `shadow` RGB at alpha 0.06 | stays below `mask_threshold`, so the CSS drop-shadow cannot create a rectangular glass halo |
| foot / kitty bg | alpha 0.35 | `foot_alpha` remains the solid/off fallback; `kitty.conf.tpl` renders its own palette and `background_opacity` |
| foto window | `base` RGB at alpha 0.12, transparent border | `*` background is transparent so the window pane is the translucent shape |
| HyprGlass tint | `island_bg` RGB in `0xRRGGBBAA` at alpha 0.66 (`glass_tint_0x`) | custom preset named `default` uses blur + refraction + rim; auto-off only for covering fullscreen states 2/3, so `Mod+F` full-width keeps glass |
| HyprLiquid tint | `island_bg` RGB at alpha 0.52 (`liquid_tint_rgba`) | liquid glass + highlight style 4 + RGB dispersion; waybar uses VDF mode 1 (`onchange`) |

## Load and reload boundary

`config/hypr/hyprland.lua` requires modules in this order: monitors, env, general, input, cursor, plugins, animations, keybinds, window-rules, layer-rules, gaming, startup.

`config.d/plugins.lua` declares `hl.plugin.load()` entries from state: ScrollOverview by default plus exactly one active glass plugin. Hyprland reconciles the declarative list, unloading the previous glass engine and loading the new one on reload; `hypr-rice` performs a second reload once the plugin settles so generated state applies to the loaded plugin.

Every mutation follows the same path:

1. validate input
2. write state atomically
3. render atomically
4. `hyprctl reload` (only when a live session is connected)
5. wait for plugin state when glass changes
6. check `hyprctl configerrors`
7. on failure: restore the previous state, re-render, reload

Additional invariants:

- `misc.disable_autoreload = true` prevents partial auto-reloads while state is being rendered.
- `flock -n` on `rice/state/.lock` prevents concurrent switches.
- In repo/test mode (`CONFIG_DIR` is not `~/.config/hypr`) live app reloads (waybar/mako/wally) are skipped so nested tests cannot touch the running session.
- Wallpapers follow `theme set` (using the theme's default from `index.tsv`) unless `--no-wallpaper` is passed. There is no wallpaper picker.

## CLI reference

```text
hypr-rice status
hypr-rice render
hypr-rice reload
hypr-rice theme current|list|set <id> [--no-wallpaper]
hypr-rice animation current|list|set <minimal|fluid|aurora|kinetic|showoff>
hypr-rice glass current|list|set <hyprglass|hyprliquid|off>
hypr-rice game toggle|on|off|current
hypr-rice wallpaper current|set <path>|apply <path>|restore
hypr-rice menu theme|animation|glass|hub
hypr-rice-menu   # Foto script-mode backend (+ cheatsheet entry)
```

Picker behavior: `menu` snapshots current values; `Enter` accepts the highlighted row, `Esc` restores the snapshot. The script-mode backend uses the Foto protocol (`FOTO_RETV`/`ROFI_RETV`, `FOTO_INFO`/`ROFI_INFO`, NUL/US rows, keep-selection, anchor row).

### Environment overrides

| Variable | Purpose |
| --- | --- |
| `HYPR_RICE_CONFIG_DIR` | Use an alternate config tree instead of `~/.config/hypr` |
| `HYPR_RICE_PLUGIN_DIR` | Override the plugin directory (default `~/.local/lib/hypr-rice`) |
| `HYPR_RICE_HYPRGLASS_SO` | Override `hyprglass.so` path |
| `HYPR_RICE_HYPRLIQUID_SO` | Override `libhyprliquid.so` path |
| `HYPR_RICE_SCROLLOVERVIEW_SO` | Override `scrolloverview.so` path |
| `HYPR_RICE_ENABLE_SCROLLOVERVIEW=0` | Skip ScrollOverview in isolated tests |
| `WALLPAPER_DIR` | Wallpaper directory used for defaults (default `~/Pictures/Wallpapers`) |

## Generated files and app reload boundaries

- **Hyprland**: atomic render, then `hyprctl reload`; check `hyprctl configerrors`.
- **Waybar**: `pkill -SIGUSR2 waybar`; launched with explicit `-c`/`-s` paths.
- **Mako**: `makoctl reload`; DND handled by mode toggles.
- **foot**: `foot --check-config -c <path>` before deploying; existing windows keep their theme, new terminals read the generated config.
- **kitty**: `~/.config/kitty/kitty.conf` includes `~/.config/hypr/kitty/kitty.conf`, which includes generated `rice/current/kitty.conf`.
- **foto**: launched with `--config`; pickers read current state fresh.
- **wally**: `wally <image>` or `wally --query` for the current wallpaper.

## What is verified

Static checks:

- `Hyprland --config "$PWD/config/hypr/hyprland.lua" --verify-config` → `config ok`
- `bash -n config/bin/hypr-rice config/bin/hypr-rice-menu` (checked one file at a time) → OK
- `python3 scripts/check-contrast.py` → exit 0, 25 documented palette exceptions
- Offline render/parse matrix: 7 themes × 5 animations × 3 glass states × 2 game states → 210/210 `config ok`, no unresolved placeholders

Live checks (recorded in `tests/evidence/`):

- Theme switch to `tokyo-night`: border `ff7aa2f7`/`ff414868`, wallpaper `13.png`, clean; revert restores `ffb98cff` and `91.png`.
- Animation switch: `minimal`, `aurora`, `kinetic`, `showoff` curves/speeds apply; revert to `fluid` restores defaults.
- Glass switch: only the selected plugin loads; `off` leaves no glass plugin loaded; targeting draws on foot/kitty/waybar/Foto only.
- Game mode: `on` disables shadow, rounding, border, animations and stops waybar/mako; `off` restores them and restarts both.
- Invalid input and concurrent switches are rejected without state change.
- Picker live preview, `Enter` accept, `Esc` restore verified with the Foto backend.
- Installer live re-run: skipped identical plugins, reloaded Hyprland, empty `configerrors`, state preserved, state lock released.

## Not yet verified / deferred

- Installer failure-rollback branch is implemented but has not been failure-injected on a live session.
- Synthetic key-press injection into Hyprland global binds is unavailable; bind registration and dispatcher calls were verified instead.
- GPU/VRR/tearing behavior beyond Hyprland option state has not been benchmarked; synthetic foot fullscreen reported `vrr: false` (verify with a real fullscreen game).
