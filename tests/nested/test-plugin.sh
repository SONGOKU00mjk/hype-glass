#!/usr/bin/env bash
# Live Phase 4 smoke test for one plugin inside the disposable nested session.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
PLUGIN_NAME="${1:?plugin name}"
SO="${2:?plugin so path}"
EVID="$ROOT/tests/evidence/phase4/$PLUGIN_NAME"
rm -rf "$EVID"
mkdir -p "$EVID"
run() { echo "+ $*"; "$@"; }
echo "== version"; hyprctl version | head -2 | tee "$EVID/version.txt"
echo "== monitors (must be nested WAYLAND output)"; hyprctl monitors | tee "$EVID/monitors.txt" | head -12
echo "== plugin list loaded"; hyprctl plugin list | tee "$EVID/plugin-list-loaded.txt"
echo "== configerrors"; hyprctl configerrors | tee "$EVID/configerrors.txt"
echo "== log plugin lines"; grep -iE "hyprglass|hyprliquid|scrolloverview|hyprland-scroll" "$NESTED_LOG" | tail -30 | tee "$EVID/log-lines.txt" || true

if [ "$PLUGIN_NAME" = "hyprglass" ]; then
  echo "== hyprglass stats before window"; hyprctl hyprglass stats | tee "$EVID/stats-before.txt"
  echo "== spawn floating test foot"
  hyprctl dispatch 'hl.dsp.exec_cmd("foot -a hypr-rice-test -T GlassTest -e sleep 60", { float = true })' | tee "$EVID/spawn.txt"
  sleep 1.5
  hyprctl clients | tee "$EVID/clients.txt" | grep -E '^(Window|\s+class:|\s+title:|\s+floating:|\s+mapped:)' || true
  echo "== hyprglass stats with window"; hyprctl hyprglass stats | tee "$EVID/stats-window.txt"
  echo "== hyprglass status json"; hyprctl -j hyprglass status | tee "$EVID/status-window.json" | head -c 2000; echo
  echo "== screenshot"; grim "$EVID/glass-window.png" 2>"$EVID/grim.err" && ls -l "$EVID/glass-window.png" || { cat "$EVID/grim.err"; true; }
  echo "== disable glass globally"; hyprctl eval 'hl.plugin.hyprglass.config({ enabled = false })' | tee "$EVID/disable.txt"
  sleep 0.6
  hyprctl hyprglass stats | tee "$EVID/stats-disabled.txt"
  echo "== re-enable then unload"; hyprctl eval 'hl.plugin.hyprglass.config({ enabled = true })' >/dev/null 2>&1 || true
  hyprctl plugin unload "$SO" | tee "$EVID/unload.txt"
  sleep 0.4
  echo "== plugin list after unload"; hyprctl plugin list | tee "$EVID/plugin-list-after.txt"
  hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-test" })' >/dev/null 2>&1 || true
fi

if [ "$PLUGIN_NAME" = "hyprliquid" ]; then
  echo "== spawn floating test foot (liquid_glass rule)"
  hyprctl dispatch "hl.dsp.exec_cmd(\"foot -c $ROOT/tests/nested/foot-test.ini -a hypr-rice-test -T LiquidTest -e sleep 60\", { float = true })" | tee "$EVID/spawn.txt"
  sleep 1.5
  hyprctl clients | tee "$EVID/clients.txt" | grep -E '^(Window|\s+class:|\s+title:|\s+floating:|\s+mapped:)' || true
  echo "== configerrors"; hyprctl configerrors | tee "$EVID/configerrors-after.txt"
  echo "== screenshot glass on"; grim "$EVID/liquid-on.png" 2>"$EVID/grim.err" && ls -l "$EVID/liquid-on.png" || { cat "$EVID/grim.err"; true; }
  echo "== disable hyprliquid"; hyprctl eval 'hl.config({ plugin = { hyprliquid = { enabled = false } } })' | tee "$EVID/disable.txt"
  sleep 0.6
  echo "== screenshot glass off"; grim "$EVID/liquid-off.png" 2>"$EVID/grim-off.err" && ls -l "$EVID/liquid-off.png" || { cat "$EVID/grim-off.err"; true; }
  hyprctl eval 'hl.config({ plugin = { hyprliquid = { enabled = true } } })' >/dev/null 2>&1 || true
  echo "== unload hyprliquid"; hyprctl plugin unload "$SO" | tee "$EVID/unload.txt"
  sleep 0.4
  echo "== plugin list after unload"; hyprctl plugin list | tee "$EVID/plugin-list-after.txt"
  hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-test" })' >/dev/null 2>&1 || true
fi

if [ "$PLUGIN_NAME" = "scroll-overview" ]; then
  echo "== spawn floating test foot"
  hyprctl dispatch 'hl.dsp.exec_cmd("foot -a hypr-rice-test -T OverviewTest -e sleep 60", { float = true })' | tee "$EVID/spawn.txt"
  sleep 1.2
  echo "== overview toggle on (dispatch)"; hyprctl dispatch 'hl.plugin.scrolloverview.overview("toggle all")' | tee "$EVID/toggle-on.txt"
  sleep 1.5
  echo "== submap/plugin state"; { hyprctl submap 2>&1 || true; hyprctl repl 'hl.get_current_submap()' 2>&1 || true; hyprctl repl 'type(hl.plugin.scrolloverview)' 2>&1 || true; } | tee "$EVID/submap-overview.txt"
  echo "== layers"; hyprctl layers | tee "$EVID/layers-overview.txt"
  echo "== screenshot overview"; grim "$EVID/overview-on.png" 2>"$EVID/grim.err" && ls -l "$EVID/overview-on.png" || { cat "$EVID/grim.err"; true; }
  echo "== configerrors"; hyprctl configerrors | tee "$EVID/configerrors-after.txt"
  echo "== overview toggle off (dispatch)"; hyprctl dispatch 'hl.plugin.scrolloverview.overview("toggle all")' | tee "$EVID/toggle-off.txt"
  sleep 1.0
  echo "== screenshot after close"; grim "$EVID/overview-off.png" 2>"$EVID/grim-off.err" && ls -l "$EVID/overview-off.png" || { cat "$EVID/grim-off.err"; true; }
  echo "== unload scrolloverview"; hyprctl plugin unload "$SO" | tee "$EVID/unload.txt"
  sleep 0.4
  echo "== plugin list after unload"; hyprctl plugin list | tee "$EVID/plugin-list-after.txt"
  hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-test" })' >/dev/null 2>&1 || true
fi

echo "== log errors after test"; grep -iE 'err|fail|crash|wrong|mismatch|not found|could not|cannot' "$NESTED_LOG" | tail -40 | tee "$EVID/log-errors.txt" || true
echo "== TEST SCRIPT DONE"