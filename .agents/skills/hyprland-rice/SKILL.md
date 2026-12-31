---
name: hyprland-rice
description: Orchestrate building, auditing, or changing the self-contained Hypr Glass Hyprland 0.57.2 Lua rice in this repository. Use for planning slices, Hyprland config, themes, animations, glass plugins, waybar/mako/foot/foto integration, pickers, gaming mode, installer, or preview work. Not for unrelated Hyprland questions or rice builds outside this workspace.
---

# Hyprland Rice

This is the project-specific orchestrator for the Hypr Glass rice. It routes work to the installed skills and the project docs instead of duplicating their reference material.

## Start here

1. Read [AGENTS.md](../../../AGENTS.md), [plan.md](../../../plan.md), and [docs/AGENT-WORKFLOW.md](../../../docs/AGENT-WORKFLOW.md).
2. Check the current state of the repo and the live host. `plan.md` is the product spec; it is not evidence that a plugin, package, font, or API works.
3. Load only the skills needed for the current phase (see routing below). The `hyprland` skill contains the current Hyprland Lua reference in `references/`.
4. Work on one slice. Run the phase gate, record the evidence, then continue.

## Non-negotiable guardrails

- Keep writes inside this workspace unless the user explicitly authorizes a deployment or system change.
- Never modify `~/.config/niri`, remove niri, or run `install.sh --replace-niri` unless the user explicitly asks.
- Do not install system packages, fonts, plugins, or AUR packages without explicit approval. Report the exact packages and why.
- Treat the plan's plugin and environment claims as hypotheses. Verify against the installed Hyprland version before designing around them. Missing plugin/build packages block Phase 4 and plugin-dependent features, not the Phase 3 minimal config.
- A build-only plugin result is not PASS. Test load/smoke in a user-approved live Hyprland session, or leave the runtime result unverified and do not claim it works.
- Use the installed `hyprland` skill's `references/` for API syntax. Do not guess option names. Verify a repo config with `Hyprland --config <path> --verify-config` and a live config with `hyprctl reload && hyprctl configerrors`.
- Do not put blocking work (sleeps, network I/O, `io.popen`, clipboard commands) in Lua keybind callbacks; dispatch external commands instead.
- Keep the app stack and explicit config paths from the plan. Mako stays solid (no glass), tiled apps stay opaque, and games get no glass/animations/shadows.
- Keep one owner for theme/animation/glass state. Render `rice/current/` from state; do not hand-edit generated output or create a second switcher.
- Preview `preview/index.html` is visual intent, not proof of a working Hyprland feature. Live behavior and generated files must agree.
- Before claiming completion, load `verification-before-completion` and provide exact commands with observed results, remaining gaps, and rollback.

## Skill routing

| Need | Use |
| --- | --- |
| Hyprland 0.57 Lua, binds, rules, monitors, plugins, `hyprctl` | `hyprland` |
| Theme architecture and semantic tokens | `theming-system`, then `color-system` |
| Duration/easing vocabulary and reduced-motion behavior | `motion-system` |
| Preview, visual direction, typography, non-generic polish | `frontend-design` |
| Missing capability or finding/installing a new skill | `find-skills`, through `./scripts/skills.sh` |
| Bug, crash, plugin failure, or regression | `systematic-debugging` before changing code |
| Docs and handoff | `documentation-writer` |
| Final evidence before handoff | `verification-before-completion` |

Do not bulk-load unrelated skills. Load the skill when its phase starts.

## Execution phases

Each phase ends with a gate. Details, commands, and acceptance tests live in [docs/AGENT-WORKFLOW.md](../../../docs/AGENT-WORKFLOW.md) and [docs/RICING-GUIDE.md](../../../docs/RICING-GUIDE.md).

0. **Rehydrate** — inspect the workspace, current plan, and existing artifacts. Name the slice and the skills needed.
1. **Preflight** — run `./scripts/preflight.sh`; verify Hyprland version, Lua parsing, packages, fonts, plugins, and session state. Ask before installing missing dependencies. No implementation before this evidence exists.
2. **Design lock** — extract the seven theme palettes, map semantic color and motion tokens, lock glass surfaces and typography. Use the design skills.
3. **Minimal vertical slice** — create the repo `config/hypr/hyprland.lua` skeleton and a minimal `config.d/` set. Verify it parses.
4. **Plugin spike** — only after `hyprpm` and build dependencies are approved/installed, test each planned plugin against 0.57.2 one at a time. Record pins, build/load results, and fallbacks. This is a go/no-go gate.
5. **Core and state engine** — build the Hyprland modules, theme/animation/glass templates, and the single `hypr-rice` switcher. Verify each state transition and revert.
6. **Surfaces** — configure waybar, mako, foot, foto, and startup with explicit paths. Verify each launches from its explicit config and follows the state engine.
7. **Actions** — port keybinds, pickers/hub, cliphist/screenshot, gaming auto/manual rules, and session actions. Test the bind table, not just registration.
8. **Installer and preview** — idempotent install/backups, opt-in `--replace-niri`, staged-HOME test, and preview parity for any visual change.
9. **Validate and hand off** — full acceptance matrix, real-session smoke test, docs, rollback, remaining gaps, and next slice.

## Stop and ask

- Installing or upgrading system packages/fonts/plugins, or using sudo.
- Launching/switching the user's session, killing Hyprland, or touching niri or any file outside the workspace.
- A plugin fails to build/load or has no compatible pin and no approved fallback.
- A plan choice is ambiguous or conflicts with verified Hyprland behavior.
- Paid image generation or any external service is proposed.
- A change would add an app/dependency outside the plan's app stack.

## Handoff

Report: slice done, files changed, commands run and observed results, acceptance checks passed/failed, remaining gaps, rollback, and the next recommended slice. Never call a slice complete from file presence alone.
