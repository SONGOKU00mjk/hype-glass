#!/usr/bin/env bash
# Waybar custom module: visible game-mode badge.
set -euo pipefail
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
state="$CONFIG_HOME/hypr/rice/state/game-mode"
if [[ "$(cat "$state" 2>/dev/null || true)" == on ]]; then
  printf '{"text":"󰓏 GAME","class":"on","tooltip":"Game mode active"}\n'
else
  printf '{"text":""}\n'
fi