#!/usr/bin/env bash
# Deterministic Foto stand-in for hypr-rice menu tests (repo-only).
set -euo pipefail
case "${FAKE_FOTO_MODE:-esc}" in
  select)
    printf '%s\n' "${FAKE_FOTO_SELECT:-}"
    ;;
  preview-esc)
    if [[ -n "${FAKE_FOTO_BACKEND:-}" && -n "${FAKE_FOTO_PREVIEW:-}" ]]; then
      HYPR_RICE_MENU="${HYPR_RICE_MENU:-theme}" FOTO_RETV=1 FOTO_INFO="$FAKE_FOTO_PREVIEW" "$FAKE_FOTO_BACKEND" >/dev/null 2>&1 || true
    fi
    ;;
  cheatsheet)
    cat >/dev/null || true
    if [[ "${FAKE_FOTO_SELECT:-}" == "game:select" ]]; then
      :
    fi
    ;;
  *) : ;;
esac