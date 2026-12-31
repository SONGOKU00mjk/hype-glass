#!/usr/bin/env bash
# Read-only preflight for the Hypr Glass rice.
# It reports facts and exits non-zero when a blocker needs a user decision.
set -u

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
FAILURES=0
WARNINGS=0

pass() { printf 'PASS  %s\n' "$1"; }
info() { printf 'INFO  %s\n' "$1"; }
warn() { printf 'WARN  %s\n' "$1"; WARNINGS=$((WARNINGS + 1)); }
fail() { printf 'FAIL  %s\n' "$1"; FAILURES=$((FAILURES + 1)); }

have() { command -v "$1" >/dev/null 2>&1; }

section() { printf '\n== %s ==\n' "$1"; }

section "Hyprland"
if have Hyprland && have hyprctl; then
  VERSION_OUTPUT="$(Hyprland --version 2>&1 | head -1)"
  pass "${VERSION_OUTPUT:-Hyprland is installed}"
else
  fail "Hyprland/hyprctl not found"
fi
info "Session: WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-unset} XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-unset}"
if [ "${XDG_CURRENT_DESKTOP:-}" != "Hyprland" ]; then
  warn "Not inside a Hyprland session; hyprctl reload/configerrors are unavailable here"
fi

section "Required packages and build tools"
for bin in hyprpm cmake meson make gcc g++ git cpio pkg-config; do
  if have "$bin"; then pass "$bin found at $(command -v "$bin")"; else fail "$bin is missing"; fi
done
for pkg in hyprland-protocols hyprwayland-scanner stb; do
  if pacman -Q "$pkg" >/dev/null 2>&1; then pass "package $pkg installed"; else fail "package $pkg is missing"; fi
done

section "Rice applications"
for bin in waybar mako foot foto wally cliphist grim slurp; do
  if have "$bin"; then pass "$bin found at $(command -v "$bin")"; else fail "$bin is missing"; fi
done

section "Fonts"
for family in 'JetBrainsMono Nerd Font' 'ComicShannsMono Nerd Font'; do
  MATCH="$(fc-match -f '%{family}\n' "$family" 2>/dev/null | head -1 || true)"
  if printf '%s' "$MATCH" | grep -qiF "$family"; then
    pass "$family resolves to $MATCH"
  else
    fail "$family is missing; fc-match falls back to ${MATCH:-nothing}"
  fi
done

section "Config state"
if [ -f "$HOME/.config/hypr/hyprland.lua" ]; then
  info "~/.config/hypr/hyprland.lua exists ($(wc -l < "$HOME/.config/hypr/hyprland.lua") lines). Inspect it; the current file may be a scratch test."
else
  info "No ~/.config/hypr/hyprland.lua yet; install.sh has not deployed a rice."
fi
if [ -d "$HOME/.config/niri" ]; then
  info "~/.config/niri exists and is the active user rice; leave it untouched unless the user explicitly opts in."
fi
if [ -d "$ROOT/config/hypr" ]; then
  info "Repo config tree exists at $ROOT/config/hypr"
else
  info "Repo has no config/hypr tree yet; build Phase 3 before deployment."
fi

section "Plugin compatibility pins (network; optional)"
if [ -n "${SKIP_NETWORK:-}" ]; then
  info "SKIP_NETWORK set; skipping plugin manifest checks"
elif have curl && have Hyprland; then
  COMMIT="$(Hyprland --version 2>&1 | sed -n 's/.* at commit \([0-9a-f]\{7,\}\).*/\1/p' | head -1)"
  if [ -z "$COMMIT" ]; then
    warn "Could not parse the running Hyprland commit; compare plugin pins manually"
  else
    info "Hyprland commit: $COMMIT"
    for spec in "hyprglass|https://raw.githubusercontent.com/hyprnux/hyprglass/main/hyprpm.toml" "hyprliquid|https://raw.githubusercontent.com/zaregototsukai/hyprliquid/main/hyprpm.toml" "scroll-overview|https://raw.githubusercontent.com/yayuuu/hyprland-scroll-overview/main/hyprpm.toml"; do
      NAME="${spec%%|*}"; URL="${spec#*|}"
      MANIFEST="$(curl -fsSL --max-time 15 "$URL" 2>/dev/null || true)"
      if [ -z "$MANIFEST" ]; then
        warn "$NAME: could not fetch manifest (skipped; not proof of incompatibility)"
      elif printf '%s' "$MANIFEST" | grep -q "$COMMIT"; then
        pass "$NAME has a commit pin for this Hyprland version"
      else
        warn "$NAME has no pin for this Hyprland version; build it as an explicit compatibility test"
      fi
    done
  fi
else
  warn "curl unavailable; skipping plugin manifest checks"
fi

section "Workspace skills"
if [ -d "$ROOT/.agents/skills" ]; then
  COUNT="$(find "$ROOT/.agents/skills" -mindepth 2 -maxdepth 2 -name SKILL.md | wc -l)"
  info "$COUNT project skill(s) installed under .agents/skills"
else
  warn "No project skills installed; run ./scripts/skills.sh install"
fi

printf '\n== Summary ==\n'
printf 'Failures: %s, warnings: %s\n' "$FAILURES" "$WARNINGS"
if [ "$FAILURES" -gt 0 ]; then
  printf 'Note: missing plugin/build packages block the Phase 4 plugin spike, not Phase 3 minimal config work.\n'
  printf 'Result: BLOCKED — get explicit approval before installing system packages or changing the host.\n'
  exit 1
fi
printf 'Result: OK — preflight checks passed; warnings still need judgment.\n'
