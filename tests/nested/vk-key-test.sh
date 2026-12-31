#!/usr/bin/env bash
# Disposable window for hardware-free wtype key injection checks.
set -euo pipefail
IFS= read -r line || true
printf '%s' "${line:-}" > "${VK_OUT:?VK_OUT not set}"
sleep 300
