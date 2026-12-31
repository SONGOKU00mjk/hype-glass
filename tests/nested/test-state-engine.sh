#!/usr/bin/env bash
# Live Phase 5 state-engine verification inside a disposable nested Hyprland.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
BIN="$ROOT/config/bin/hypr-rice"
EVID="$ROOT/tests/evidence/phase5"
mkdir -p "$EVID"
RESTORED=0
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
record_live() {
  local tag="$1"
  {
    echo "== live: $tag =="
    echo '-- status --'; "$BIN" status || true
    echo '-- configerrors --'; hyprctl configerrors || true
    echo '-- plugin list --'; hyprctl plugin list || true
    echo '-- getoption general.col.active_border --'; hyprctl getoption general.col.active_border 2>&1 || true
    echo '-- getoption general.col.inactive_border --'; hyprctl getoption general.col.inactive_border 2>&1 || true
    echo '-- getoption decoration.shadow.enabled --'; hyprctl getoption decoration.shadow.enabled 2>&1 || true
    echo '-- getoption decoration.rounding --'; hyprctl getoption decoration.rounding 2>&1 || true
    echo '-- getoption general.border_size --'; hyprctl getoption general.border_size 2>&1 || true
    echo '-- getoption animations.enabled --'; hyprctl getoption animations.enabled 2>&1 || true
    echo '-- repl animations.enabled --'; hyprctl repl 'hl.get_config("animations.enabled")' 2>&1 || true
    echo '-- animations grep --'; hyprctl animations 2>&1 | grep -E 'name: (windows|windowsMove|layers|fade|workspaces|border|zoomFactor)$|bezier:|speed:|style:|enabled:' | head -60 || true
  } > "$EVID/live-$tag.txt" 2>&1
  cat "$EVID/live-$tag.txt"
}
assert_clean() {
  local tag="$1" out
  out="$(hyprctl configerrors 2>&1 | sed '/^[[:space:]]*$/d')"
  printf '%s\n' "$out" > "$EVID/configerrors-$tag.txt"
  [[ -z "$out" ]] || { printf '%s\n' "$out" >&2; fail "configerrors not empty after $tag"; }
}
assert_sync() {
  local tag="$1"
  "$BIN" status > "$EVID/status-$tag.txt"
  grep -q '(in sync)' "$EVID/status-$tag.txt" || { cat "$EVID/status-$tag.txt" >&2; fail "current not in sync after $tag"; }
}
assert_state_file() {
  local tag="$1" line="$2"
  grep -Fq -- "$line" "$ROOT/config/hypr/rice/current/state.lua" || fail "missing '$line' in generated state after $tag"
}
plugin_names() { hyprctl plugin list 2>/dev/null | awk '/^Plugin / { printf "%s%s", sep, $2; sep = "," }'; }
assert_plugins() {
  local tag="$1" expected="$2" got
  got="$(plugin_names)"
  [[ "$got" == "$expected" ]] || fail "plugins after $tag: expected '$expected', got '$got'"
}
assert_anim_contains() {
  local tag="$1" needle="$2"
  hyprctl animations > "$EVID/animations-$tag.txt"
  grep -Fq -- "$needle" "$EVID/animations-$tag.txt" || fail "animations after $tag missing '$needle'"
}
assert_getoption_contains() {
  local tag="$1" option="$2" needle="$3" out
  out="$(hyprctl getoption "$option" 2>&1 || true)"
  printf '%s\n' "$out" > "$EVID/option-${tag}-$(echo "$option" | tr '.' '_').txt"
  printf '%s' "$out" | grep -Fqi -- "$needle" || { printf '%s\n' "$out" >&2; fail "getoption $option after $tag missing '$needle'"; }
}
restore_defaults() {
  set +e
  [[ "$RESTORED" -eq 1 ]] && return 0
  RESTORED=1
  hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-test" })' >/dev/null 2>&1 || true
  [[ "$("$BIN" game current 2>/dev/null || true)" == on ]] && "$BIN" game toggle >/dev/null 2>&1 || true
  [[ "$("$BIN" glass current 2>/dev/null || true)" != hyprglass ]] && "$BIN" glass set hyprglass >/dev/null 2>&1 || true
  "$BIN" animation set fluid >/dev/null 2>&1 || true
  "$BIN" theme set violet-bloom >/dev/null 2>&1 || true
  "$BIN" wallpaper set "$HOME/Pictures/Wallpapers/91.png" >/dev/null 2>&1 || true
  return 0
}
trap restore_defaults EXIT

echo '=== initial boot ==='
record_live initial
assert_clean initial
assert_sync initial
assert_plugins initial hyprglass
assert_getoption_contains initial general.col.active_border b98cff
assert_getoption_contains initial general.col.inactive_border 57489c
assert_getoption_contains initial decoration.rounding 14
assert_getoption_contains initial general.border_size 2
assert_anim_contains initial fluid_ease

echo '=== theme: tokyo-night then revert violet-bloom ==='
"$BIN" theme set tokyo-night | tee "$EVID/theme-set-tokyo-night.txt"
[[ "$("$BIN" theme current)" == tokyo-night ]] || fail 'theme current not tokyo-night'
[[ "$("$BIN" wallpaper current)" == "$HOME/Pictures/Wallpapers/13.png" ]] || fail 'theme did not set wallpaper 13.png'
assert_state_file theme-tokyo '-- hypr-rice state: theme=tokyo-night'
assert_state_file theme-tokyo '-- hypr-rice state: wallpaper=/home/goku/Pictures/Wallpapers/13.png'
assert_clean theme-tokyo
assert_sync theme-tokyo
assert_getoption_contains theme-tokyo general.col.active_border 7aa2f7
assert_getoption_contains theme-tokyo general.col.inactive_border 414868
record_live theme-tokyo
"$BIN" theme set violet-bloom | tee "$EVID/theme-revert-violet-bloom.txt"
[[ "$("$BIN" theme current)" == violet-bloom ]] || fail 'theme revert failed'
[[ "$("$BIN" wallpaper current)" == "$HOME/Pictures/Wallpapers/91.png" ]] || fail 'theme revert wallpaper failed'
assert_clean theme-revert
assert_sync theme-revert
assert_getoption_contains theme-revert general.col.active_border b98cff

echo '=== animation: minimal, showoff, revert fluid ==='
for a in minimal showoff fluid; do
  "$BIN" animation set "$a" | tee "$EVID/animation-set-$a.txt"
  [[ "$("$BIN" animation current)" == "$a" ]] || fail "animation current not $a"
  assert_state_file "animation-$a" "-- hypr-rice state: animation=$a"
  assert_clean "animation-$a"
  assert_sync "animation-$a"
  assert_anim_contains "animation-$a" "${a}_ease"
done
record_live animation-reverted

echo '=== glass: hyprliquid, off, hyprglass (one at a time) ==='
"$BIN" glass set hyprliquid | tee "$EVID/glass-set-hyprliquid.txt"
[[ "$("$BIN" glass current)" == hyprliquid ]] || fail 'glass current not hyprliquid'
assert_state_file glass-hyprliquid '-- hypr-rice state: glass=hyprliquid'
assert_clean glass-hyprliquid
assert_sync glass-hyprliquid
assert_plugins glass-hyprliquid hyprliquid
record_live glass-hyprliquid
"$BIN" glass set off | tee "$EVID/glass-set-off.txt"
[[ "$("$BIN" glass current)" == off ]] || fail 'glass current not off'
assert_state_file glass-off '-- hypr-rice state: glass=off'
assert_clean glass-off
assert_sync glass-off
assert_plugins glass-off ''
record_live glass-off
"$BIN" glass set hyprglass | tee "$EVID/glass-set-hyprglass.txt"
[[ "$("$BIN" glass current)" == hyprglass ]] || fail 'glass current not hyprglass'
assert_state_file glass-hyprglass '-- hypr-rice state: glass=hyprglass'
assert_clean glass-hyprglass
assert_sync glass-hyprglass
assert_plugins glass-hyprglass hyprglass
hyprctl -j hyprglass status > "$EVID/hyprglass-status-after-switch.json" 2>&1 || true
grep -Fq '"versionCheck": "match"' "$EVID/hyprglass-status-after-switch.json" || fail 'hyprglass status versionCheck not match'

echo '=== glass config feature: floating test foot tagged on ==='
hyprctl dispatch "hl.dsp.exec_cmd(\"foot -c $ROOT/tests/nested/foot-test.ini -a hypr-rice-test -T Phase5Glass -e sleep 60\", { float = true })" | tee "$EVID/glass-spawn-foot.txt"
sleep 1.5
hyprctl clients > "$EVID/glass-clients.txt"
grep -Fq 'class: hypr-rice-test' "$EVID/glass-clients.txt" || fail 'test foot window not found'
hyprctl hyprglass stats > "$EVID/glass-stats-window.txt"
hyprctl -j hyprglass status > "$EVID/hyprglass-status-window.json" 2>&1 || true
grep -Fq '"windows": {"enabled": false, "active": true' "$EVID/hyprglass-status-window.json" || fail 'hyprglass windows feature not active for tagged floating foot'
grep -Eq 'WAYLAND-1[[:space:]]+[0-9]+[[:space:]]+[1-9][0-9]*' "$EVID/glass-stats-window.txt" || fail 'hyprglass stats show no window glass draws'
cat "$EVID/hyprglass-status-window.json"; cat "$EVID/glass-stats-window.txt"
hyprctl dispatch 'hl.dsp.window.kill({ window = "class:hypr-rice-test" })' >/dev/null 2>&1 || true
sleep 0.3

echo '=== game mode on then off (restore) ==='
"$BIN" game toggle | tee "$EVID/game-toggle-on.txt"
[[ "$("$BIN" game current)" == on ]] || fail 'game mode not on'
assert_state_file game-on '-- hypr-rice state: game-mode=on'
assert_state_file game-on 'local __hypr_rice_game_on = true'
assert_clean game-on
assert_sync game-on
assert_getoption_contains game-on decoration.rounding 0
assert_getoption_contains game-on general.border_size 0
record_live game-on
"$BIN" game toggle | tee "$EVID/game-toggle-off.txt"
[[ "$("$BIN" game current)" == off ]] || fail 'game mode did not toggle off'
assert_state_file game-off '-- hypr-rice state: game-mode=off'
assert_state_file game-off 'local __hypr_rice_game_on = false'
assert_clean game-off
assert_sync game-off
assert_getoption_contains game-off decoration.rounding 14
assert_getoption_contains game-off general.border_size 2
record_live game-off

echo '=== wallpaper state change + revert ==='
"$BIN" wallpaper set "$HOME/Pictures/Wallpapers/76.png" | tee "$EVID/wallpaper-set-76.txt"
[[ "$("$BIN" wallpaper current)" == "$HOME/Pictures/Wallpapers/76.png" ]] || fail 'wallpaper current not 76.png'
assert_state_file wallpaper-76 '-- hypr-rice state: wallpaper=/home/goku/Pictures/Wallpapers/76.png'
assert_sync wallpaper-76
assert_clean wallpaper-76
"$BIN" wallpaper set "$HOME/Pictures/Wallpapers/91.png" | tee "$EVID/wallpaper-revert-91.txt"
[[ "$("$BIN" wallpaper current)" == "$HOME/Pictures/Wallpapers/91.png" ]] || fail 'wallpaper revert failed'
assert_sync wallpaper-revert

echo '=== invalid live input rejected without state change ==='
before="$(sha256sum "$ROOT/config/hypr/rice/state/theme" "$ROOT/config/hypr/rice/current/state.lua")"
if "$BIN" theme set nope >/tmp/phase5-invalid.out 2>/tmp/phase5-invalid.err; then fail 'invalid theme accepted'; fi
echo "rejected: $(cat /tmp/phase5-invalid.err)" | tee "$EVID/invalid-theme.txt"
after="$(sha256sum "$ROOT/config/hypr/rice/state/theme" "$ROOT/config/hypr/rice/current/state.lua")"
[[ "$before" == "$after" ]] || fail 'invalid theme changed state/current'

echo '=== final restore to defaults ==='
restore_defaults
assert_plugins final hyprglass
assert_clean final
assert_sync final
[[ "$("$BIN" theme current)" == violet-bloom ]] || fail 'final theme not violet-bloom'
[[ "$("$BIN" animation current)" == fluid ]] || fail 'final animation not fluid'
[[ "$("$BIN" glass current)" == hyprglass ]] || fail 'final glass not hyprglass'
[[ "$("$BIN" game current)" == off ]] || fail 'final game-mode not off'
[[ "$("$BIN" wallpaper current)" == "$HOME/Pictures/Wallpapers/91.png" ]] || fail 'final wallpaper not 91.png'
record_live final
echo '=== PHASE 5 LIVE STATE TEST PASSED ==='