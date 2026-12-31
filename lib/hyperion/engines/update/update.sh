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

  local cfg_file="${HYPERION_ROOT}/config/hyperion.yml"
  local saved_host=""
  if [[ -f "${cfg_file}" ]]; then
    saved_host=$(yq -r '.aegis_export.ssh_push.host // ""' "${cfg_file}")
  fi

  _hyperion_log "INFO" "Updating Hyperion in ${HYPERION_ROOT} (branch: ${branch})..."

  git -C "${HYPERION_ROOT}" fetch origin "${branch}"
  git -C "${HYPERION_ROOT}" checkout "${branch}"
  git -C "${HYPERION_ROOT}" pull --ff-only origin "${branch}"

  if [[ -n "${saved_host}" && "${saved_host}" != REPLACE_* && -f "${cfg_file}" ]]; then
    local current_host
    current_host=$(yq -r '.aegis_export.ssh_push.host // ""' "${cfg_file}")
    if [[ -z "${current_host}" || "${current_host}" == REPLACE_* ]]; then
      yq -i ".aegis_export.ssh_push.host = \"${saved_host}\"" "${cfg_file}"
      _hyperion_log "INFO" "Preserved existing ssh_push.host (${saved_host})."
    fi
  fi

  chmod +x "${HYPERION_ROOT}/bin/hyperion" "${HYPERION_ROOT}/config/templates/motd/99-hyperion"
  ln -sf "${HYPERION_ROOT}/bin/hyperion" /usr/local/bin/hyperion

  _hyperion_state_set "update" "ok" "updated branch ${branch}"
  _hyperion_log "INFO" "Hyperion updated to $(git -C "${HYPERION_ROOT}" rev-parse --short HEAD)."
}