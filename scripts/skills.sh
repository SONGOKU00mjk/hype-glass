#!/usr/bin/env bash
# Run the Skills CLI with a project-local cache. The host-level npm cache can be
# read-only, and keeping downloads here makes skill discovery reproducible.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_VERSION="${SKILLS_VERSION:-1.13.1}"

export npm_config_cache="$ROOT/.npm-cache"
export npm_config_update_notifier=false
export npm_config_fund=false
export npm_config_audit=false

exec npx --yes "skills@${SKILLS_VERSION}" "$@"
