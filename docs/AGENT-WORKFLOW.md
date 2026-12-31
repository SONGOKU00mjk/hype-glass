# Contributor Workflow — How-to

This is the **how-to** guide for contributors (human or agent) working on Hypr Glass. It explains how to change the rice safely, verify it, and hand it off. For product decisions see [plan.md](../plan.md); for the technical baseline see [RICING-GUIDE.md](RICING-GUIDE.md); for repository rules see [AGENTS.md](../AGENTS.md).

## The working loop

Every change follows: **rehydrate → choose the smallest slice → gather evidence → implement → verify → record → hand off**.

- Start by reading `AGENTS.md`, `plan.md`, this workflow and the technical guide, and by inspecting the actual workspace (note: this repository has no git history unless you initialized it).
- Run `./scripts/preflight.sh` before implementing and again after environment changes.
- Keep changes inside the repository until you deliberately deploy. Never edit `~/.config/niri` or remove niri.
- Never install system packages, fonts or plugins without explicit approval. Show the exact command and why.
- Never start, switch or kill a graphical session without explicit instruction. Live checks use `hyprctl` against the running session.
- When a check fails, diagnose the cause before editing; fix the owner file, not the symptom. Do not add a second switcher or hand-edit generated `rice/current/`.

### Authority order

1. Current user instruction and explicit approvals define scope.
2. Runtime evidence (`Hyprland --version`, `--verify-config`, `hyprctl configerrors`, `hyprctl plugin list`, actual session behavior) is the final arbiter.
3. Installed skill references in `.agents/skills/hyprland/references/` are the API syntax authority for Hyprland 0.57 Lua.
4. `plan.md` is the product spec; its environment and plugin statements are hypotheses until checked.
5. `preview/index.html` is visual intent, not proof Hyprland can do something.

## Common recipes

### Change a config option

1. Find the owning module in `config/hypr/config.d/`.
2. Check the option against `.agents/skills/hyprland/references/` and the installed binary.
3. Edit the module.
4. Parse-test: `Hyprland --config "$PWD/config/hypr/hyprland.lua" --verify-config` → final line `config ok`.
5. In a live session: `hyprctl reload && hyprctl configerrors`.

Note the `require("./config.d/<name>")` path: the folder is literally named `config.d`, so the leading `./` is required. Without it, Hyprland looks for `config/d/`.

### Add or change a theme

1. Put the palette under `config/hypr/rice/themes/<id>/palette` and add its row to `themes/index.tsv` (label, wallpaper, mode).
2. Keep the standard palette keys so templates and the preview stay aligned.
3. Run `python3 scripts/check-contrast.py`; document any new intentional exception in [DESIGN-LOCK.md](DESIGN-LOCK.md) rather than silently altering the palette.
4. Render and verify with the offline matrix in `tests/` (see [Verification](#verification)).
5. Switch to it live: `hypr-rice theme set <id>`, then check `hyprctl configerrors` and `hypr-rice status`.

### Add or change an animation preset

1. Add/edit the preset under `config/hypr/rice/animations/` and its entry in `meta.tsv` if it is new.
2. Keep Hyprland `speed` in deciseconds (preview ms ÷ 100); do not introduce a second timing scale.
3. Update `preview/index.html` and the picker metadata if visible behavior changes.
4. Verify parse on every affected state combination and inspect `hyprctl animations` after a switch.

### Change glass behavior

- Native Hyprland blur stays off; exactly one glass plugin owns glass. Never co-load HyprGlass and HyprLiquid.
- Surface alpha must stay translucent while glass is active, because both engines draw *under* client/layer content. The derived values live in `hypr-rice` `render_state`; see [STATE-ENGINE.md](STATE-ENGINE.md#glass-active-surface-tokens).
- Keep mako solid, tiled non-foot/kitty apps opaque, and game content unglassed.
- Test both glass engines and `off`, plus game mode on/off.

### Change generated app surfaces

- Templates live in `config/hypr/rice/templates/`; render through `hypr-rice render`; never edit `rice/current/`.
- Verify with `foot --check-config -c ...`, waybar restart (`pkill -SIGUSR2 waybar`), mako reload (`makoctl reload`), and a fresh kitty.
- Update the preview when visible tokens change so it stays in parity.

### Add or update a plugin

1. Verify source reputation and read the source before adopting it.
2. Prefer a pinned commit matching Hyprland 0.57.2; record source URL, pin, build result, load result, smoke result, decision and fallback in [PLUGIN-COMPATIBILITY.md](PLUGIN-COMPATIBILITY.md).
3. Test one plugin at a time in a user-approved disposable nested session; never co-load the two glass engines.
4. Never ship a random `.so`; artifacts go in `tests/plugins/` and are installed by `install.sh` to `~/.local/lib/hypr-rice/`.

### Update the installer

- Keep it idempotent and default-safe: back up conflicts, preserve state, leave niri untouched unless `--replace-niri` is explicit.
- Gate package installation behind a prompt/flag (`--yes` / `--no-packages`).
- Never overwrite a mapped plugin `.so` in place: skip identical files and atomically rename changed ones; skip live reload when plugin binaries change.
- Test with a disposable HOME: fresh install, re-run/idempotence, conflicting files, `--dry-run`, `--replace-niri`.

### Update the preview

If a visual or interaction change affects `preview/index.html`, update it and compare all seven themes, all five animations, the glass modes, game mode and the picker flows. The preview must use the same token values as the config.

## Verification

Static checks:

```bash
Hyprland --config "$PWD/config/hypr/hyprland.lua" --verify-config
foot --check-config -c "$PWD/config/hypr/foot/foot.ini"
for f in config/bin/hypr-rice config/bin/hypr-rice-menu install.sh; do bash -n "$f"; done
python3 scripts/check-contrast.py
./scripts/preflight.sh
```

`bash -n` checks only its first file when given multiple arguments, so keep the loop.

Live Hyprland checks:

```bash
hyprctl reload && hyprctl configerrors
hyprctl monitors
hyprctl clients
hyprctl layers
hyprctl plugin list
```

### Acceptance matrix

| Area | Test | Evidence to record |
| --- | --- | --- |
| Config syntax | `Hyprland --config <repo>/config/hypr/hyprland.lua --verify-config` | Last line `config ok` |
| Live config | `hyprctl reload && hyprctl configerrors` | No errors/warnings from the rice |
| Monitor | `hyprctl monitors` | Expected mode (DP-1 1920x1080@180 or documented actual) |
| Plugins | `hyprctl plugin list`, load/smoke/unload each | Matrix with source pins and results |
| Themes | Switch all seven; inspect borders, waybar, mako, foot, kitty, foto, wallpaper, preview | All targets change and match `current/` |
| Animations | Switch all five; test game-off override | Behavior matches the locked tokens |
| Glass | `hyprglass`, `hyprliquid`, `off`; test each surface | Mako solid, tiled opaque, game off, no crash |
| Overview | `Mod+O`; workspace strip, previews, no blur | Works in a real session |
| Keybinds | Invoke every documented bind | No dead binds; session exit tested only manually |
| Pickers | Live preview, `Enter` accept, `Esc` revert, hub | State restored on cancel; no drift |
| Gaming | Auto rule + manual toggle; fullscreen; toggle off | Waybar/mako stop, toast, DND, effects off, VRR/tearing, restore |
| Installer | Fresh HOME, re-run, conflict backup, `--replace-niri` | Idempotent, niri untouched by default, backups restore |
| Preview | Browser check of themes/animations/glass/game/hub | Visual parity with tokens and flows |
| Fonts | `fc-match` for both families | Both resolve to the intended font |

If no live test route is available, record the static evidence set and mark runtime rows **unverified**; never call them passed.

## Stop and ask when

- A system package, font, plugin manager or AUR package must be installed or upgraded.
- Work would leave the workspace, launch/switch/kill a session, or touch niri.
- A plugin fails, has no compatible pin, or would change the planned UX.
- A plan choice is ambiguous, inconsistent, or conflicts with verified Hyprland behavior.
- A new app or runtime dependency outside the plan app stack is proposed.

When blocked, finish independent read-only work, then report the exact blocker and the smallest decision needed. Do not hide a blocker under a silent fallback.

## Skills

Load the repo-owned `hyprland-rice` skill at the start of every task in this repo. Route other work by capability:

| Work | Skill |
| --- | --- |
| Hyprland 0.57 Lua API, binds, rules, plugins, `hyprctl` | `hyprland` |
| Theme architecture, tokens, contrast | `theming-system`, `color-system` |
| Motion durations, easing, reduced motion | `motion-system` |
| Preview and visual direction | `frontend-design` |
| Find/install a missing capability | `find-skills` |
| Bugs, crashes, regressions | `systematic-debugging` |
| Docs and handoff | `documentation-writer` |
| Completion evidence | `verification-before-completion` |

Use `./scripts/skills.sh` for discovery and installation (it keeps the npm cache inside the workspace). Installed project skills live in `.agents/skills/` and are recorded in `skills-lock.json`. Record why a skill was added and why alternatives were rejected. Do not run skill-provided install/regeneration scripts blindly.

## Handoff template

```markdown
## Slice
<what changed and why>

## Evidence
- `<command>` → `<observed result>`
- `<manual check>` → `<observed result>`

## Files
- `<path>`

## Gaps / risks
- `<none or concrete gap + owner>`

## Rollback
- `<command/steps>`

## Next slice
- `<concrete first action>`
```
