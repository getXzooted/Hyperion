#!/usr/bin/env bash
set -euo pipefail

engine_update() {
  _hyperion_require_root
  local branch="${1:-$(_hyperion_cfg '.flux.branch')}"
  branch="${branch:-main}"

  if [[ ! -d "${HYPERION_ROOT}/.git" ]]; then
    _hyperion_log "ERROR" "${HYPERION_ROOT} is not a git repository."
    return 1
  fi

  _hyperion_log "INFO" "Updating Hyperion in ${HYPERION_ROOT} (branch: ${branch})..."

  git -C "${HYPERION_ROOT}" fetch origin "${branch}"
  git -C "${HYPERION_ROOT}" checkout "${branch}"
  git -C "${HYPERION_ROOT}" pull --ff-only origin "${branch}"

  chmod +x "${HYPERION_ROOT}/bin/hyperion" "${HYPERION_ROOT}/config/templates/motd/99-hyperion"
  ln -sf "${HYPERION_ROOT}/bin/hyperion" /usr/local/bin/hyperion

  _hyperion_state_set "update" "ok" "updated branch ${branch}"
  _hyperion_log "INFO" "Hyperion updated to $(git -C "${HYPERION_ROOT}" rev-parse --short HEAD)."
}