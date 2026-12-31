# Agent Instructions — Hypr Glass Rice

This repository builds a self-contained Hyprland 0.57.2 (Lua config) rice: the Hypr Glass design from `plan.md`, targeting the existing app stack (foot, kitty, waybar, mako, foto, wally, cliphist, grim/slurp) without touching the working niri setup.

**Current state (verified 2026-12-31):** `plan.md`, `preview/index.html`, and project skills exist; `config/hypr/` contains the locked seven palettes, five animation presets (`minimal`, `fluid`, `aurora`, `kinetic`, `showoff`), glass presets, modular Lua config, and the generated Phase 5 state engine; `config/bin/hypr-rice` and `hypr-rice-menu` implement switching/pickers; `install.sh` installs/updates idempotently with backups, state preservation, kitty includes, plugin placement, live reload validation/rollback and opt-in `--replace-niri`. `docs/DESIGN-LOCK.md`, `docs/PLUGIN-COMPATIBILITY.md`, and `docs/STATE-ENGINE.md` record design, plugin-gate, and state-engine evidence. Phase 4 plugins were built from pinned source and live-tested in disposable nested Hyprland sessions (all three PASS; one plugin at a time); live checks confirm glass visibility, both glass engines, `foot` + `kitty` glass, waybar/Foto glass, overview bind, game mode stop/restart, and state switches. The rice is deployed to `~/.config/hypr` and `~/.local/bin`; niri remains untouched. `plan.md` is the product spec, not evidence that a plugin, package, font, or API works.

## Start here

1. Use the `hyprland-rice` project skill; it is the orchestrator for this repo.
2. Read [docs/AGENT-WORKFLOW.md](docs/AGENT-WORKFLOW.md) for the phases, gates, and handoff contract.
3. Read [plan.md](plan.md) for product decisions. Use [docs/RICING-GUIDE.md](docs/RICING-GUIDE.md) for preflight checks, Lua examples, plugin gates, and verification commands.
4. Run `./scripts/preflight.sh` before implementation. Missing plugin/build packages (`hyprpm`, `cmake`, `meson`, `hyprland-protocols`, `hyprwayland-scanner`, `stb`) block Phase 4 and plugin-dependent features, not the Phase 3 minimal config/design work. Live-session checks need explicit approval; if unavailable, mark runtime checks unverified.

## Non-negotiable guardrails

- Keep writes inside this workspace unless the user explicitly authorizes deployment or another target. Never edit `~/.config/niri`, remove niri, or run `install.sh --replace-niri` without explicit instruction.
- Do not install system packages, fonts, plugins, or AUR packages without explicit approval. Show the exact command and why.
- Do not launch, switch, or kill the user's graphical session without explicit instruction. The current session is Hyprland (Rice deployed manually); live checks use `hyprctl` against the user's session and must not switch/kill it without instruction. If live testing is deferred, deliver static evidence only and never label runtime checks passed.
- Verify every Hyprland option against the installed `hyprland` skill's references (auto-generated from the official wiki) and against the real binary. No guessed keys or dispatchers.
- Parse-test repo config with `Hyprland --config <absolute path> --verify-config`; in a live session, run `hyprctl reload && hyprctl configerrors` after every change.
- Treat the plan's plugin claims as hypotheses. Run the plugin gate before building features that depend on a plugin. No blind `.so` files.
- Keep the plan's app stack and explicit config paths. Mako stays solid (no glass), tiled apps except foot/kitty stay opaque, and games get no glass/animations/shadows.
- Keep one state owner for theme/animation/glass/game mode. Render `rice/current/` from state; do not hand-edit generated files or add a second switcher.
- Preserve the existing niri rice and its assets. Copy only what the new rice needs; never use the niri config tree as a write target.
- Before claiming completion, load `verification-before-completion` and report commands, observed results, gaps, and rollback.

## Skill routing

| Work | Skill |
| --- | --- |
| Project orchestration and guardrails | `hyprland-rice` |
| Hyprland 0.57 Lua API, binds, rules, plugins, `hyprctl` | `hyprland` |
| Theme architecture, semantic tokens, contrast | `theming-system`, `color-system` |
| Motion/duration/easing vocabulary | `motion-system` |
| Preview and visual direction | `frontend-design` |
| Find/install a missing capability | `find-skills` |
| Bugs, crashes, plugin failures | `systematic-debugging` |
| Docs and handoff | `documentation-writer` |
| Completion evidence | `verification-before-completion` |

Use `./scripts/skills.sh` for skill discovery and installation. It keeps the npm cache inside the workspace because the host cache is read-only. Do not use bare `npx skills` in this environment.

```bash
./scripts/skills.sh list
./scripts/skills.sh find <query>
./scripts/skills.sh add <owner/repo> --skill <name> -p --agent universal --copy -y
```

Installed project skills live in `.agents/skills/` and are recorded in `skills-lock.json`. The custom `hyprland-rice` skill is repo-owned. Add a skill only when it fills a real gap; prefer official/high-trust sources and record why others were rejected in the workflow doc.

## Fact status from the last preflight

Canonical, detailed baseline: [docs/RICING-GUIDE.md §1](docs/RICING-GUIDE.md#1-verified-baseline-2026-12-30). If this snapshot and the current preflight differ, rerun preflight and update the guide baseline.

| Claim | Observed |
| --- | --- |
| Hyprland | 0.57.2-6, Lua config; `--verify-config` works |
| Active session | Hyprland 0.57.2 (Lua config); rice deployed manually with backups |
| `~/.config/hypr/hyprland.lua` | Deployed rice entry point |
| `hyprpm` | Installed at `/usr/sbin/hyprpm` |
| Build deps | Installed: `cmake`, `meson`, `make`, `gcc`, `g++`, `git`, `cpio`, `pkg-config`, `hyprland-protocols`, `hyprwayland-scanner`, `stb` |
| Preflight | 0 failures; warning: ScrollOverview unpinned |
| Fonts | `JetBrainsMono Nerd Font` and `ComicShannsMono Nerd Font` installed; the plan's `ComicShannsMono NF` shorthand is not a valid Fontconfig alias |
| hyprglass / hyprliquid | Live nested PASS in Phase 4/5 (hyprglass 11c0dd6/v1.3.0; hyprliquid 16abd07/v0.3.0; built from source; hyprpm `/var/cache/hyprpm` state store not created) |
| ScrollOverview | No 0.57.2 pin in manifest; `main` HEAD 3f8df166 live PASS; retest on updates |
| Repo rice / state | `config ok`; 210/210 offline render/parse matrix; live `configerrors` empty across state switches; screenshots in `screenshots/` |

## Ask before

Installing/upgrading packages or fonts; switching/killing sessions; editing anything outside this workspace; deleting niri; trusting a new plugin source; adding an app outside the plan; paid image generation; or choosing a fallback that changes the planned UX.

## Handoff

State the slice completed, files changed, commands with observed results, checks passed/failed, remaining gaps, rollback, and the next recommended slice.
