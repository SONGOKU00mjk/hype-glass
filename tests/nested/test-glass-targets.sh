#!/usr/bin/env bash
# Targeted live checks for Phase 5 glass targeting + Mod+O registration.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
BIN="$ROOT/config/bin/hypr-rice"
EVID="$ROOT/tests/evidence/phase5/glass-targets"
mkdir -p "$EVID"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
cleanup_restore() {
  set +e
  hyprctl dispatch 'hl.dsp.window.kill({ window = "class:foot" })' >/dev/null 2>&1 || true
  hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-opaque" })' >/dev/null 2>&1 || true
  [[ "$("$BIN" game current 2>/dev/null || true)" == on ]] && "$BIN" game toggle >/dev/null 2>&1 || true
  return 0
}
trap cleanup_restore EXIT
hyprctl binds > "$EVID/binds.txt"
grep -qi 'Toggle overview' "$EVID/binds.txt" || fail 'Mod+O Toggle overview bind not registered'
grep -n 'Toggle overview' "$EVID/binds.txt" || true

echo '=== tiled foot (class foot) should be whitelisted for glass ==='
hyprctl dispatch "hl.dsp.exec_cmd(\"foot -c $ROOT/tests/nested/foot-test.ini -a foot -T Phase5TiledFoot -e sleep 60\")" | tee "$EVID/spawn-foot.txt"
sleep 1.5
hyprctl clients > "$EVID/clients-foot.txt"
grep -Fq 'class: foot' "$EVID/clients-foot.txt" || fail 'tiled foot window not found'
grep -Fq 'floating: 0' "$EVID/clients-foot.txt" || fail 'foot window is not tiled'
hyprctl -j hyprglass status > "$EVID/hyprglass-status-foot.json" 2>&1 || true
hyprctl hyprglass stats > "$EVID/stats-foot.txt"
cat "$EVID/hyprglass-status-foot.json"
grep -Fq '"windows": {"enabled": false, "active": true' "$EVID/hyprglass-status-foot.json" || fail 'tiled foot not tagged for glass'
grep -Eq 'WAYLAND-1[[:space:]]+[0-9]+[[:space:]]+[1-9][0-9]*' "$EVID/stats-foot.txt" || fail 'no window glass draws for tiled foot'
hyprctl dispatch 'hl.dsp.window.kill({ window = "class:foot" })' | tee "$EVID/kill-foot.txt"
sleep 0.5

echo '=== tiled non-foot should stay opaque (no glass draws) ==='
hyprctl hyprglass stats reset > "$EVID/stats-reset.txt" 2>&1 || true
hyprctl dispatch "hl.dsp.exec_cmd(\"foot -c $ROOT/tests/nested/foot-test.ini -a hypr-rice-opaque -T Phase5Opaque -e sleep 60\")" | tee "$EVID/spawn-opaque.txt"
sleep 1.5
hyprctl clients > "$EVID/clients-opaque.txt"
grep -Fq 'class: hypr-rice-opaque' "$EVID/clients-opaque.txt" || fail 'opaque test window not found'
grep -Fq 'floating: 0' "$EVID/clients-opaque.txt" || fail 'opaque test window is not tiled'
hyprctl -j hyprglass status > "$EVID/hyprglass-status-opaque.json" 2>&1 || true
hyprctl hyprglass stats > "$EVID/stats-opaque.txt"
cat "$EVID/hyprglass-status-opaque.json"; cat "$EVID/stats-opaque.txt"
grep -Fq '"windows": {"enabled": false, "active": false' "$EVID/hyprglass-status-opaque.json" || fail 'tiled non-foot wrongly activated window glass'
grep -Eq 'WAYLAND-1[[:space:]]+[0-9]+[[:space:]]+0[[:space:]]' "$EVID/stats-opaque.txt" || fail 'tiled non-foot had window glass draws'
hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-opaque" })' | tee "$EVID/kill-opaque.txt"
sleep 0.4

echo '=== game mode disables HyprGlass layers; off restores ==='
"$BIN" game toggle > "$EVID/game-on.txt"
hyprctl -j hyprglass status > "$EVID/hyprglass-status-game-on.json" 2>&1 || true
grep -Fq '"layers": {"enabled": false, "active": false' "$EVID/hyprglass-status-game-on.json" || fail 'game mode did not disable hyprglass layers'
"$BIN" game toggle > "$EVID/game-off.txt"
hyprctl -j hyprglass status > "$EVID/hyprglass-status-game-off.json" 2>&1 || true
grep -Fq '"layers": {"enabled": true, "active": true' "$EVID/hyprglass-status-game-off.json" || fail 'game mode off did not restore hyprglass layers'
hyprctl configerrors | tee "$EVID/configerrors.txt" | sed '/^[[:space:]]*$/d' | grep -q . && fail 'configerrors not empty' || true
"$BIN" status | tee "$EVID/status.txt"
grep -q '(in sync)' "$EVID/status.txt" || fail 'final state not in sync'
echo '=== GLASS TARGETS TEST PASSED ==='