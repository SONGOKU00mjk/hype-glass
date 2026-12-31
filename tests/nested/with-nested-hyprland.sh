#!/usr/bin/env bash
# Run a command inside a disposable nested Hyprland session with isolated runtime.
# Safety: launched inside niri, where libseat cannot take the active DRM session;
# systemd env imports are disabled, startup is skipped (HYPR_RICE_NO_STARTUP=1),
# and the parent Wayland socket is only symlinked into a short ephemeral runtime.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
CONFIG="${1:?usage: with-nested-hyprland.sh <config> <command...>}"
shift
if [ "$#" -eq 0 ]; then echo "missing command" >&2; exit 2; fi
TESTDIR="$ROOT/tests/nested/run"
# AF_UNIX sun_path is 108 bytes: the runtime dir must stay short. It is ephemeral
# (/tmp, removed on exit); logs are copied back into the repo for evidence.
RUNTIME="${HYPR_RICE_NESTED_RUNTIME:-/tmp/hyr-$UID}"
LOG="$TESTDIR/hyprland.out"
rm -rf "$TESTDIR" "$RUNTIME"
mkdir -p "$TESTDIR" "$RUNTIME"
chmod 700 "$RUNTIME"
PARENT_RUNTIME="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR unset}"
PARENT_WL="${WAYLAND_DISPLAY:?WAYLAND_DISPLAY unset}"
ln -s "$PARENT_RUNTIME/$PARENT_WL" "$RUNTIME/$PARENT_WL"
: > "$LOG"
env \
  XDG_RUNTIME_DIR="$RUNTIME" \
  WAYLAND_DISPLAY="$PARENT_WL" \
  XDG_CURRENT_DESKTOP=Hyprland \
  HYPRLAND_NO_SD_VARS=1 \
  HYPRLAND_NO_SD_NOTIFY=1 \
  HYPRLAND_NO_SD_TARGET=1 \
  HYPRLAND_NO_CRASHREPORTER=1 \
  HYPR_RICE_NO_STARTUP=1 \
  Hyprland --config "$CONFIG" >"$LOG" 2>&1 &
HPID=$!
SIG=""
cleanup() {
  local rc=$?
  set +e
  if kill -0 "$HPID" 2>/dev/null; then
    if [ -n "$SIG" ]; then
      env XDG_RUNTIME_DIR="$RUNTIME" HYPRLAND_INSTANCE_SIGNATURE="$SIG" hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1 || true
    fi
    for i in $(seq 1 40); do kill -0 "$HPID" 2>/dev/null || break; sleep 0.25; done
    kill -TERM "$HPID" 2>/dev/null || true
    sleep 0.2
    kill -KILL "$HPID" 2>/dev/null || true
  fi
  wait "$HPID" 2>/dev/null || true
  find "$RUNTIME/hypr" -name hyprland.log -exec cp {} "$TESTDIR/hyprland-internal.log" \; 2>/dev/null || true
  rm -rf "$RUNTIME" 2>/dev/null || true
  if [ "$rc" -ne 0 ]; then
    echo "--- nested hyprland log tail (failure) ---" >&2
    tail -60 "$LOG" >&2 || true
  fi
  exit "$rc"
}
trap cleanup EXIT
for i in $(seq 1 100); do
  kill -0 "$HPID" 2>/dev/null || { echo "Hyprland exited early" >&2; cat "$LOG" >&2; exit 1; }
  if [ -d "$RUNTIME/hypr" ]; then
    SIG="$(find "$RUNTIME/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | head -1 || true)"
    [ -n "$SIG" ] && break
  fi
  sleep 0.2
done
[ -n "$SIG" ] || { echo "no instance signature" >&2; cat "$LOG" >&2; exit 1; }
for i in $(seq 1 100); do
  find "$RUNTIME/hypr/$SIG" -maxdepth 1 -type s -name '*.sock' -print -quit | grep -q . && break
  kill -0 "$HPID" 2>/dev/null || { echo "Hyprland exited before IPC socket" >&2; cat "$LOG" >&2; exit 1; }
  sleep 0.2
done
export HYPRLAND_INSTANCE_SIGNATURE="$SIG"
export XDG_RUNTIME_DIR="$RUNTIME"
# Wait until Hyprland's IPC actually responds (socket files can exist earlier).
READY=0
for i in $(seq 1 100); do
  kill -0 "$HPID" 2>/dev/null || { echo "Hyprland exited before IPC was ready" >&2; cat "$LOG" >&2; exit 1; }
  if timeout 2s hyprctl version >/dev/null 2>&1; then READY=1; break; fi
  sleep 0.2
done
[ "$READY" -eq 1 ] || { echo "Hyprland IPC did not become ready in time" >&2; cat "$LOG" >&2; exit 1; }
export NESTED_SIGNATURE="$SIG"
export NESTED_LOG="$LOG"
NESTED_WL=""
for s in "$RUNTIME"/wayland-*; do
  [ -L "$s" ] && continue
  [ -S "$s" ] || continue
  NESTED_WL="$(basename "$s")"
  break
done
export PARENT_WAYLAND_DISPLAY="$PARENT_WL"
export NESTED_WAYLAND_DISPLAY="$NESTED_WL"
[ -n "$NESTED_WL" ] && export WAYLAND_DISPLAY="$NESTED_WL"
echo "nested sig=$SIG pid=$HPID wayland=$NESTED_WL"
"$@"