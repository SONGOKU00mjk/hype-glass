#!/usr/bin/env bash
# Terminal showcase used for repository screenshots (no personal data).
set -u
: "${XDG_CONFIG_HOME:=$HOME/.config}"
RICE="${HYPR_RICE_CONFIG_DIR:-$XDG_CONFIG_HOME/hypr}/rice"
theme_id="$(cat "$RICE/state/theme" 2>/dev/null || echo violet-bloom)"
glass_id="$(cat "$RICE/state/glass" 2>/dev/null || echo hyprglass)"
anim_id="$(cat "$RICE/state/animation" 2>/dev/null || echo fluid)"
theme_name="$(awk -F '\t' -v id="$theme_id" '$1 == id { print $2; exit }' "$RICE/themes/index.tsv" 2>/dev/null || echo "$theme_id")"
esc=$'\033'
r="${esc}[0m"
c() { printf '%s[%sm' "$esc" "$1"; }

title='H Y P R   G L A S S   ·   H Y P R L A N D'
inner=$(( ${#title} + 2 ))
rule=''
for ((k = 0; k < inner; k++)); do rule+='─'; done
printf '%s\n' "${esc}[1;35m"
printf '    ╭%s╮\n' "$rule"
printf '    │ %s │\n' "$title"
printf '    ╰%s╯\n' "$rule"
printf '%s\n' "$r"
row() { printf '  %s%-10s%s %s\n' "$(c '1;36')" "$1" "$r" "$2"; }
row 'WM'        'Hyprland 0.57.2 · Lua · scrolling'
row 'Layout'    'scrolling · 0.5 columns · 8px gaps'
row 'Theme'     "$theme_name ($theme_id)"
row 'Glass'     "$glass_id · frosted blur + refraction"
row 'Motion'    "$anim_id · spring curves"
row 'Bar'       'waybar · capsule islands'
row 'Notify'    'mako · solid surfaces'
row 'Term'      'kitty + foot · glass terminals'
row 'Launcher'  'foto · glass popup'
row 'Switch'    'Super+Shift+T/A/X theme · motion · glass'
row 'Keys'      'Super+O overview · Super+F full width'
echo
printf '  %s\n' 'terminal palette'
for i in 0 1 2 3 4 5 6 7; do printf '%s[4%dm   ' "$esc" "$i"; done; printf '%s\n' "$r"
for i in 8 9 10 11 12 13 14 15; do printf '%s[%dm   ' "$esc" "$((100 + i - 8))"; done; printf '%s\n' "$r"
echo
printf '  %s\n' '“glass under content, motion on top.”'
