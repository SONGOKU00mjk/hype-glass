# Plugin Compatibility — Reference

Target: **Hyprland 0.57.2-6** (commit 11cbc6c577b84ffb1edf4df3fc5b6128c3ae6947), Lua config.

This page records which plugins are used, how they were built and tested, and what remains unproven. Each plugin was tested in a disposable nested Hyprland session with exactly **one** plugin loaded, and Phase 5 live checks kept `HYPR_RICE_ENABLE_SCROLLOVERVIEW=0` so the two glass engines were never co-loaded. Combined ScrollOverview + active glass is the production configuration and was later loaded and exercised live.

## How plugins are built and loaded

- `hyprpm` requires a global state store under `/var/cache/hyprpm` created by root. That store does not exist on the build host, so plugins were built from **pinned upstream Git sources** under `tests/plugins/` against the installed system Hyprland headers (`pkg-config hyprland`, `/usr/include/hyprland`).
- No prebuilt `.so` was downloaded. Sources were cloned and reviewed for unsafe behavior (no network/exec/system calls; HyprGlass only `dlopen`s its bundled memfd helper) and built locally.
- Production plugin path: `~/.local/lib/hypr-rice/{hyprglass.so,libhyprliquid.so,scrolloverview.so}`. `install.sh` copies the artifacts from `tests/plugins/` there and prints the exact build command when an artifact is missing; it never downloads plugin binaries.
- Path overrides: `HYPR_RICE_HYPRGLASS_SO`, `HYPR_RICE_HYPRLIQUID_SO`, `HYPR_RICE_SCROLLOVERVIEW_SO`. `HYPR_RICE_ENABLE_SCROLLOVERVIEW=0` skips ScrollOverview in isolated tests.
- Config declares plugins declaratively with `hl.plugin.load()` in `config.d/plugins.lua` from state; verify loaded state with `hyprctl plugin list`.

## Compatibility matrix

| Plugin | Source | Pin tested | Build | Load | Live smoke | Off / unload | Decision |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **HyprGlass** (default glass) | https://github.com/hyprnux/hyprglass | `11c0dd6a3f8ce7ecfb22471a67931244b24ce367` (v1.3.0); manifest pins Hyprland 0.57.2 | make exit 0; `hyprglass.so` sha256 `0106dc9cc71756b6f815f0c7fc6fd7f4a51e42ed319990af27808f7d0e92c2c4` | plugin hyprglass v1.3.0; `configerrors` empty; versionCheck match | floating foot stats `win_draws` > 0, shaders ready; generated config: floating foot and tiled `class=foot` both `windows.active=true`, tiled non-foot `windows.active=false` and 0 draws; game-mode layers off/on restored | `hg.config({enabled=false})` + `hyprctl plugin unload` → no plugins loaded | **PASS** — default glass engine |
| **HyprLiquid** (alternate glass) | https://github.com/zaregototsukai/hyprliquid | `16abd07344cd97643e3b95e724afc42c7d33c610` (v0.3.0); manifest pins Hyprland 0.57.2 | make release exit 0; `build/Release/libhyprliquid.so` sha256 `312ef7dd000ebb10569473359702d5a6925773a661135a807ffac0cde55b8c9a` | plugin hyprliquid v0.3.0; `configerrors` empty | translucent foot with rule `hyprliquid:effect=liquid_glass`: on/off screenshots differ across 349,432 pixels > 3; `hypr-rice glass set hyprliquid` loads only hyprliquid | config plugin disabled + unload → no plugins loaded | **PASS** — verified alternate, live-swappable |
| **ScrollOverview** | https://github.com/yayuuu/hyprland-scroll-overview | **No 0.57.2 pin** in manifest (last pin 0.56.2 `07a944e4...`); tested main HEAD `3f8df16649dc13ddf6015003f05c6739704f69d0` | make all exit 0 (upstream deprecation warning only); `scrolloverview.so` sha256 `d86ebc474c4051ec28d70291cc0be3606b4d15d6d906ee01c640f10c6a1f5e90` | plugin scrolloverview (version `3f8df16649dc-dirty`); `configerrors` empty | `hyprctl dispatch 'hl.plugin.scrolloverview.overview("toggle all")'`: overview shows scaled workspace cards, toggle off returns to desktop; Lua namespace available | toggle off + unload → no plugins loaded | **PASS on tested HEAD** — rebuild/retest after plugin or Hyprland updates |
| Optional animation extras (dynamic cursors / genie) | — | Not tested | — | — | — | — | **EXCLUDED** — include only if verified clean on 0.57.2 |

## Evidence files

- `tests/evidence/phase4/hyprglass/` — plugin list, configerrors, stats/status, screenshots, log lines
- `tests/evidence/phase4/hyprliquid/` — plugin list, configerrors, on/off screenshots, unload evidence
- `tests/evidence/phase4/scroll-overview/` — plugin list, configerrors, toggle/layers output, on/off screenshots
- `tests/evidence/phase5/` — live state switches, plugin transitions, glass targeting
- Test harness: `tests/nested/with-nested-hyprland.sh`, `tests/nested/test-plugin.sh`, `tests/nested/plugin-test.lua`

## Known limits

- The nested Wayland backend is smoke evidence only: VRR, tearing, direct scanout, real GPU output and multi-monitor behavior are **not** proven by it.
- ScrollOverview remains unpinned for 0.57.2; retest after Hyprland or ScrollOverview updates.
- ScrollOverview's overview UI is not integrated with a glass engine; its config uses `blur = false`.
- Synthetic key-press injection into Hyprland global binds is unavailable; `Mod+O` registration and the dispatcher call were verified, not a physical key event.
