# Ricing Guide — Getting Started with Hypr Glass

This is the **tutorial**. It takes you from a fresh clone to a running, verified Hypr Glass desktop. Each step has a visible result you can check.

If you want a recipe for a specific task instead, jump to the reference docs listed in the [README](../README.md#documentation). Product decisions live in [plan.md](../plan.md).

## What you need before you start

| Requirement | Check |
| --- | --- |
| Hyprland 0.57.2-6 with Lua config | `Hyprland --version` |
| `waybar`, `mako`, `foot`, `kitty`, `foto`, `wally`, `cliphist`, `grim`, `slurp`, `playerctl`, `brightnessctl` | `command -v waybar mako foot kitty foto wally` |
| Fonts `JetBrainsMono Nerd Font` and `ComicShannsMono Nerd Font` | `fc-match "JetBrainsMono Nerd Font"`, `fc-match "ComicShannsMono Nerd Font"` |
| Plugin artifacts `hyprglass.so`, `libhyprliquid.so`, `scrolloverview.so` | Present under `tests/plugins/` or `~/.local/lib/hypr-rice/` |

Run the read-only preflight to check all of this on your machine:

```bash
./scripts/preflight.sh
SKIP_NETWORK=1 ./scripts/preflight.sh   # offline: skips plugin pin checks
```

It never installs anything and exits non-zero while a blocker exists.

## 1. Back up and preview the install

The installer is idempotent and backs up anything it replaces into `~/.local/state/hypr-rice/backups/<timestamp>-<pid>/`.

```bash
./install.sh --dry-run
```

Read the output. It prints the planned backup, state preservation, plugin copy and reload steps without changing your system.

If you also want to remove a previous niri configuration, that is opt-in only:

```bash
./install.sh --replace-niri
```

It backs up niri user configs and the user session entry first. Without that flag, niri is never touched.

## 2. Install

```bash
./install.sh
```

Expected result:

- `~/.config/hypr/` contains the rice, with your previous files backed up.
- `~/.local/bin/hypr-rice` and `hypr-rice-menu` exist and are executable.
- `~/.local/lib/hypr-rice/` contains the three plugins.
- `rice/current/state.lua` is rendered.
- If Hyprland is running, it reloads and `hyprctl configerrors` is empty.

If you are not in a Hyprland session, the installer skips reload and tells you to reload later.

## 3. Check that the installed state is healthy

In a Hyprland session:

```bash
hyprctl reload
hyprctl configerrors
hypr-rice status
```

Expected result: `configerrors` prints nothing, and `hypr-rice status` reports the current theme, animation, glass engine, game mode and wallpaper, with state and generated output **in sync**.

You can also parse-test the repo config without touching your session:

```bash
Hyprland --config "$PWD/config/hypr/hyprland.lua" --verify-config
```

The final line must be `config ok`.

## 4. Make your first switches

Each command validates the value, writes state, renders `rice/current/`, reloads Hyprland when connected and checks for config errors.

Switch theme (also applies that theme's wallpaper):

```bash
hypr-rice theme list
hypr-rice theme set tokyo-night
```

Expected result: borders, waybar, mako, foot, kitty, foto and the wallpaper change to the Tokyo Night palette.

Switch animation preset:

```bash
hypr-rice animation list
hypr-rice animation set aurora
```

Expected result: windows and workspaces use the `aurora` curves and slidefade styles.

Switch the glass engine:

```bash
hypr-rice glass list
hypr-rice glass set hyprliquid
hypr-rice glass set hyprglass
```

Expected result: only the selected glass plugin is loaded (`hyprctl plugin list`). Never co-load both engines.

For the same switches from the keyboard:

- `Mod+Shift+T` — theme picker (live preview, `Enter` accepts, `Esc` restores)
- `Mod+Shift+A` — animation picker
- `Mod+Shift+X` — glass picker
- `Mod+Shift+Space` — Foto hub with all of the above

## 5. Try the overview and game mode

Press `Mod+O` to open ScrollOverview: a vertical strip of workspace cards with live previews. Press it again to return.

Press `Mod+Shift+G` to toggle game mode. Expected result:

1. A `GAME ON` toast appears.
2. Waybar stops immediately; mako stops after the toast.
3. Glass, animations, shadows and rounding are disabled; tearing and fullscreen game/video VRR are enabled.
4. Toggling off restores waybar, mako, DND state and all visual settings.

## 6. Verify your installation

Run the same checks the project records:

```bash
Hyprland --config "$PWD/config/hypr/hyprland.lua" --verify-config
foot --check-config -c "$PWD/config/hypr/foot/foot.ini"
for f in config/bin/hypr-rice config/bin/hypr-rice-menu install.sh; do bash -n "$f"; done
python3 scripts/check-contrast.py
```

In a live session:

```bash
hyprctl configerrors
hyprctl plugin list
hyprctl monitors
```

Expected result: `config ok`, no shell syntax errors, contrast check passes, empty `configerrors`, and the selected plugins listed.

## 7. Recover from a bad switch

Every state command snapshots the previous state and reverts it if rendering or reload validation fails. If you need to roll back files manually, copy `hypr/`, `bin/`, `kitty/` and `plugins/` back from the backup directory the installer printed, then:

```bash
hyprctl reload
hyprctl configerrors
pkill -SIGUSR2 -x waybar
```

If the session is broken before binds register, log out to a TTY and restore the backup from there.
