#!/usr/bin/env bash
# install.sh — idempotent installer for the Hypr Glass rice.
# Copies config/hypr -> ~/.config/hypr, config/bin -> ~/.local/bin,
# prebuilt plugins -> ~/.local/lib/hypr-rice, and wires kitty to the rice theme.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="$ROOT/config/hypr"
BIN_SRC="$ROOT/config/bin"
PLUGIN_SRC_ROOT="$ROOT/tests/plugins"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
TARGET_CONFIG="$CONFIG_HOME/hypr"
BIN_DIR="$HOME/.local/bin"
PLUGIN_DEST="${HYPR_RICE_PLUGIN_DIR:-$HOME/.local/lib/hypr-rice}"
KITTY_DIR="$CONFIG_HOME/kitty"
KITTY_CONF="$KITTY_DIR/kitty.conf"
KITTY_THEME="$KITTY_DIR/theme.conf"
BACKUP_ROOT="$STATE_HOME/hypr-rice/backups"

DRY_RUN=0
NO_PACKAGES=0
NO_RELOAD=0
ASSUME_YES=0
REPLACE_NIRI=0
PLUGIN_CHANGED=0

log() { printf '[install] %s\n' "$*" >&2; }
die() { printf '[install] ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Installs the Hypr Glass rice for the current user:
  config/hypr        -> ~/.config/hypr (existing state values preserved)
  config/bin/*       -> ~/.local/bin
  prebuilt plugins   -> ~/.local/lib/hypr-rice
  kitty include      -> ~/.config/kitty/kitty.conf (idempotent)

Options:
  --dry-run       Print actions and validate config rendering; change nothing
  --no-packages   Skip package checks/install attempts (warn only)
  --no-reload     Do not run hyprctl reload or signal running apps
  -y, --yes       Install missing packages without prompting
  --replace-niri  Opt-in: back up and remove niri user configs/session entry
  -h, --help      Show this help

Every existing rice file is backed up under
  ${XDG_STATE_HOME:-$HOME/.local/state}/hypr-rice/backups/<timestamp>/
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --no-packages) NO_PACKAGES=1 ;;
    --no-reload) NO_RELOAD=1 ;;
    -y|--yes) ASSUME_YES=1 ;;
    --replace-niri) REPLACE_NIRI=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (see --help)" ;;
  esac
  shift
done

[[ -d "$CONFIG_SRC" ]] || die "missing $CONFIG_SRC (run from the repo)"
[[ -f "$BIN_SRC/hypr-rice" && -f "$BIN_SRC/hypr-rice-menu" ]] || die "missing config/bin scripts"

# ---- Package checks -------------------------------------------------------
declare -A CMD_PKG=(
  [Hyprland]=hyprland
  [hyprctl]=hyprland
  [waybar]=waybar
  [mako]=mako
  [foot]=foot
  [kitty]=kitty
  [grim]=grim
  [slurp]=slurp
  [cliphist]=cliphist
  [wl-copy]=wl-clipboard
  [notify-send]=libnotify
  [playerctl]=playerctl
  [brightnessctl]=brightnessctl
  [wpctl]=wireplumber
)

missing_pkgs=()
for cmd in "${!CMD_PKG[@]}"; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    pkg="${CMD_PKG[$cmd]}"
    seen=0
    for existing in "${missing_pkgs[@]:-}"; do
      [[ "$existing" == "$pkg" ]] && { seen=1; break; }
    done
    if (( seen == 0 )); then missing_pkgs+=("$pkg"); fi
  fi
done
if (( ${#missing_pkgs[@]} > 0 )); then
  mapfile -t missing_pkgs < <(printf '%s\n' "${missing_pkgs[@]}" | sort -u)
  log "Missing packages/commands: ${missing_pkgs[*]}"
  if (( NO_PACKAGES )); then
    log "--no-packages set: continuing with missing commands."
  elif (( DRY_RUN )); then
    log "(dry-run) would install with paru/pacman: ${missing_pkgs[*]}"
  else
    do_install=0
    if (( ASSUME_YES )); then
      do_install=1
    elif [[ -t 0 ]]; then
      read -r -p "[install] Install missing packages now? [y/N] " answer || true
      [[ "${answer:-}" =~ ^[Yy]$ ]] && do_install=1
    fi
    if (( do_install )); then
      if command -v paru >/dev/null 2>&1; then
        paru -S --needed "${missing_pkgs[@]}"
      elif command -v pacman >/dev/null 2>&1; then
        if (( EUID == 0 )); then
          pacman -S --needed "${missing_pkgs[@]}"
        elif command -v sudo >/dev/null 2>&1; then
          sudo pacman -S --needed "${missing_pkgs[@]}"
        else
          die "sudo or root is required to install packages with pacman"
        fi
      else
        die "no paru/pacman found; install manually: ${missing_pkgs[*]}"
      fi
    else
      die "missing required packages: ${missing_pkgs[*]} (re-run with --yes / --no-packages)"
    fi
  fi
fi
for cmd in foto wally; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    log "Warning: '$cmd' is not on PATH (expected at ~/.local/bin/$cmd); install it separately."
  fi
done

# ---- Backup + staging -----------------------------------------------------
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/${TS}-$$"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/hypr-rice-install.XXXXXX")"
trap 'rm -rf -- "$STAGE"' EXIT

backup_existing() {
  local any=0 f
  if [[ -d "$TARGET_CONFIG" ]]; then
    mkdir -p "$BACKUP_DIR"
    cp -a "$TARGET_CONFIG" "$BACKUP_DIR/hypr"
    any=1
  fi
  if [[ -f "$BIN_DIR/hypr-rice" || -f "$BIN_DIR/hypr-rice-menu" ]]; then
    mkdir -p "$BACKUP_DIR/bin"
    [[ -f "$BIN_DIR/hypr-rice" ]] && cp -a "$BIN_DIR/hypr-rice" "$BACKUP_DIR/bin/"
    [[ -f "$BIN_DIR/hypr-rice-menu" ]] && cp -a "$BIN_DIR/hypr-rice-menu" "$BACKUP_DIR/bin/"
    any=1
  fi
  if [[ -f "$KITTY_CONF" || -f "$KITTY_THEME" ]]; then
    mkdir -p "$BACKUP_DIR/kitty"
    [[ -f "$KITTY_CONF" ]] && cp -a "$KITTY_CONF" "$BACKUP_DIR/kitty/kitty.conf"
    [[ -f "$KITTY_THEME" ]] && cp -a "$KITTY_THEME" "$BACKUP_DIR/kitty/theme.conf"
    any=1
  fi
  for f in hyprglass.so libhyprliquid.so scrolloverview.so; do
    if [[ -f "$PLUGIN_DEST/$f" ]]; then
      mkdir -p "$BACKUP_DIR/plugins"
      cp -a "$PLUGIN_DEST/$f" "$BACKUP_DIR/plugins/$f"
      any=1
    fi
  done
  if (( any )); then log "Backed up existing files to $BACKUP_DIR"; else log "No existing rice files to back up."; fi
}

if (( DRY_RUN )); then
  log "(dry-run) would back up existing config/bin/kitty/plugins into $BACKUP_DIR"
else
  backup_existing
fi

# Preserve user-selected state values (theme/animation/glass/game/wallpaper).
mkdir -p "$STAGE/preserved-state"
for key in theme animation glass game-mode wallpaper; do
  old="$TARGET_CONFIG/rice/state/$key"
  [[ -f "$old" ]] && cp -a "$old" "$STAGE/preserved-state/$key"
done
cp -a "$CONFIG_SRC" "$STAGE/hypr"
for key in theme animation glass game-mode wallpaper; do
  if [[ -f "$STAGE/preserved-state/$key" ]]; then
    cp -a "$STAGE/preserved-state/$key" "$STAGE/hypr/rice/state/$key"
  fi
done
if (( DRY_RUN )); then
  log "(dry-run) would render rice/current from state"
else
  HYPR_RICE_CONFIG_DIR="$STAGE/hypr" "$BIN_SRC/hypr-rice" render >/dev/null || die "state render failed; nothing installed"
fi

rollback() {
  set +e
  local f tmp
  log "Rolling back from $BACKUP_DIR"
  if [[ -d "$BACKUP_DIR/hypr" ]]; then
    rm -rf -- "$TARGET_CONFIG"
    cp -a "$BACKUP_DIR/hypr" "$TARGET_CONFIG"
  else
    rm -rf -- "$TARGET_CONFIG"
  fi
  if [[ -d "$BACKUP_DIR/bin" ]]; then
    mkdir -p "$BIN_DIR"
    [[ -f "$BACKUP_DIR/bin/hypr-rice" ]] && cp -a "$BACKUP_DIR/bin/hypr-rice" "$BIN_DIR/hypr-rice"
    [[ -f "$BACKUP_DIR/bin/hypr-rice-menu" ]] && cp -a "$BACKUP_DIR/bin/hypr-rice-menu" "$BIN_DIR/hypr-rice-menu"
  else
    rm -f -- "$BIN_DIR/hypr-rice" "$BIN_DIR/hypr-rice-menu"
  fi
  if [[ -d "$BACKUP_DIR/kitty" ]]; then
    mkdir -p "$KITTY_DIR"
    if [[ -f "$BACKUP_DIR/kitty/kitty.conf" ]]; then cp -a "$BACKUP_DIR/kitty/kitty.conf" "$KITTY_CONF"; else rm -f -- "$KITTY_CONF"; fi
    if [[ -f "$BACKUP_DIR/kitty/theme.conf" ]]; then cp -a "$BACKUP_DIR/kitty/theme.conf" "$KITTY_THEME"; else rm -f -- "$KITTY_THEME"; fi
  else
    rm -f -- "$KITTY_CONF" "$KITTY_THEME"
  fi
  for f in hyprglass.so libhyprliquid.so scrolloverview.so; do
    if [[ -f "$BACKUP_DIR/plugins/$f" ]]; then
      mkdir -p "$PLUGIN_DEST"
      tmp="$PLUGIN_DEST/.${f}.rollback.$$"
      cp -a "$BACKUP_DIR/plugins/$f" "$tmp"
      mv -f -- "$tmp" "$PLUGIN_DEST/$f"
    else
      rm -f -- "$PLUGIN_DEST/$f"
    fi
  done
  if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
  fi
}

# ---- Deploy config --------------------------------------------------------
if (( DRY_RUN )); then
  log "(dry-run) would replace $TARGET_CONFIG with the staged config"
else
  mkdir -p "$CONFIG_HOME"
  if [[ -e "$TARGET_CONFIG" ]]; then
    mv "$TARGET_CONFIG" "$STAGE/previous-hypr"
  fi
  if ! mv "$STAGE/hypr" "$TARGET_CONFIG"; then
    if [[ -e "$STAGE/previous-hypr" ]]; then mv "$STAGE/previous-hypr" "$TARGET_CONFIG"; fi
    die "could not deploy $TARGET_CONFIG"
  fi
  log "Installed config to $TARGET_CONFIG"
fi

# ---- Deploy binaries ------------------------------------------------------
if (( DRY_RUN )); then
  log "(dry-run) would install hypr-rice, hypr-rice-menu into $BIN_DIR"
else
  mkdir -p "$BIN_DIR"
  cp -a "$BIN_SRC/hypr-rice" "$BIN_DIR/hypr-rice"
  cp -a "$BIN_SRC/hypr-rice-menu" "$BIN_DIR/hypr-rice-menu"
  chmod +x "$BIN_DIR/hypr-rice" "$BIN_DIR/hypr-rice-menu"
  log "Installed binaries into $BIN_DIR"
fi

# ---- Deploy prebuilt plugins ----------------------------------------------
install_plugin() {
  local dest_name="$1" src="$2" build_hint="$3" dest="$PLUGIN_DEST/$1" tmp
  if [[ ! -f "$src" ]]; then
    log "Warning: plugin artifact not found: $src"
    log "  Build it: $build_hint"
    return 0
  fi
  if (( DRY_RUN )); then
    log "(dry-run) would install $dest_name -> $PLUGIN_DEST/$dest_name"
    return 0
  fi
  mkdir -p "$PLUGIN_DEST"
  if [[ -f "$dest" ]] && cmp -s -- "$src" "$dest"; then
    log "Plugin $dest is already up to date; skipped overwrite (safe while Hyprland has it mapped)"
    return 0
  fi
  # Never truncate a library Hyprland may have mapped: write a temp file and
  # atomically rename it into place so a running session keeps its old inode.
  tmp="$PLUGIN_DEST/.${dest_name}.tmp.$$"
  cp -a -- "$src" "$tmp"
  chmod 755 "$tmp"
  mv -f -- "$tmp" "$dest"
  PLUGIN_CHANGED=1
  log "Installed plugin $dest (restart the Hyprland session to load a changed plugin)"
}
install_plugin "hyprglass.so" "$PLUGIN_SRC_ROOT/hyprglass/hyprglass.so" "(cd tests/plugins/hyprglass && make)"
install_plugin "libhyprliquid.so" "$PLUGIN_SRC_ROOT/hyprliquid/build/Release/libhyprliquid.so" "(cd tests/plugins/hyprliquid && make release)"
install_plugin "scrolloverview.so" "$PLUGIN_SRC_ROOT/scroll-overview/scrolloverview.so" "(cd tests/plugins/scroll-overview && make all)"

# ---- Kitty integration ----------------------------------------------------
if (( DRY_RUN )); then
  log "(dry-run) would ensure kitty include and theme.conf stub in $KITTY_DIR"
else
  mkdir -p "$KITTY_DIR"
  include_line='include ~/.config/hypr/kitty/kitty.conf'
  if [[ -f "$KITTY_CONF" ]]; then
    if ! grep -Fq "$include_line" "$KITTY_CONF"; then
      printf '\n# Hypr Glass rice palette/opacity (generated from rice/current/kitty.conf)\n%s\n' "$include_line" >> "$KITTY_CONF"
      log "Added Hypr Glass include to $KITTY_CONF"
    else
      log "Kitty include already present in $KITTY_CONF"
    fi
  else
    printf '# Kitty — Hypr Glass rice\n%s\n' "$include_line" > "$KITTY_CONF"
    log "Created $KITTY_CONF"
  fi
  if [[ ! -e "$KITTY_THEME" ]]; then
    printf '# Managed by the Hypr Glass rice: palette/opacity lives in ~/.config/hypr/kitty/kitty.conf\n' > "$KITTY_THEME"
    log "Created $KITTY_THEME stub"
  fi
fi

# ---- Optional niri cleanup ------------------------------------------------
if (( REPLACE_NIRI )); then
  for target in "$CONFIG_HOME/niri" "$DATA_HOME/wayland-sessions/niri.desktop"; do
    if [[ -e "$target" ]]; then
      if (( DRY_RUN )); then
        log "(dry-run) would back up and remove $target"
      else
        mkdir -p "$BACKUP_DIR/niri-removed"
        cp -a "$target" "$BACKUP_DIR/niri-removed/"
        rm -rf -- "$target"
        log "Removed $target (backed up in $BACKUP_DIR/niri-removed)"
      fi
    fi
  done
  system_session='/usr/share/wayland-sessions/niri.desktop'
  if [[ -e "$system_session" ]]; then
    if (( DRY_RUN )); then
      log "(dry-run) system niri session still present: $system_session"
    elif [[ -w '/usr/share/wayland-sessions' ]]; then
      rm -f -- "$system_session"
      log "Removed $system_session"
    else
      log "System niri session remains: $system_session"
      log "  Remove it manually with: sudo rm -f $system_session"
    fi
  fi
fi

# ---- Live reload ----------------------------------------------------------
reload_live() {
  if (( NO_RELOAD )); then
    log "Skipping live Hyprland reload (--no-reload)."
    return 0
  fi
  if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || ! command -v hyprctl >/dev/null 2>&1 || ! hyprctl version >/dev/null 2>&1; then
    log "No live Hyprland session detected; config installed. Reload Hyprland manually to apply."
    return 0
  fi
  if (( DRY_RUN )); then
    log "(dry-run) would reload Hyprland and check configerrors"
    return 0
  fi
  log "Reloading Hyprland..."
  if ! hyprctl reload >/dev/null 2>&1; then
    log "hyprctl reload failed"
    return 1
  fi
  sleep 0.5
  local errors
  errors="$(hyprctl configerrors 2>&1 | sed '/^[[:space:]]*$/d')" || true
  if [[ -n "$errors" ]]; then
    printf '%s\n' "$errors" >&2
    log "configerrors reported after reload"
    return 1
  fi
  if command -v pgrep >/dev/null 2>&1 && pgrep -x waybar >/dev/null 2>&1; then
    pkill -SIGUSR2 -x waybar >/dev/null 2>&1 || true
  fi
  if command -v makoctl >/dev/null 2>&1 && pgrep -x mako >/dev/null 2>&1; then
    makoctl reload >/dev/null 2>&1 || true
  fi
  return 0
}

if (( PLUGIN_CHANGED )); then
  log "Plugin binaries changed; skipping live reload so the running session keeps its old plugin mappings."
  log "Restart Hyprland (or log out/in) to load the updated plugins."
elif ! reload_live; then
  if (( DRY_RUN )); then
    die "dry-run reload validation failed"
  fi
  rollback
  die "install failed during live reload; restored backup $BACKUP_DIR"
fi

if (( DRY_RUN )); then
  log "Dry run complete; no user files were changed."
  exit 0
fi

log "Hypr Glass rice installed."
log "  config:  $TARGET_CONFIG"
log "  binaries: $BIN_DIR/hypr-rice, $BIN_DIR/hypr-rice-menu"
log "  plugins: $PLUGIN_DEST"
if [[ -d "$BACKUP_DIR" ]]; then log "  backup:  $BACKUP_DIR"; fi
log "Check state with: ~/.local/bin/hypr-rice status"
