#!/usr/bin/env bash
set -euo pipefail

# TOOL MODULE: One-Way SSH Snapshot Exporter (wraps existing engine)

tool_aegis_export_is_installed() {
  local key_file
  key_file="$(_hyperion_cfg '.aegis_export.ssh_push.key_file')"
  [[ -f "${key_file}" && -f "${HYPERION_ROOT}/lib/hyperion/engines/aegis_export/aegis_export.sh" ]]
}

tool_aegis_export_install() {
  local setup_script="${HYPERION_ROOT}/lib/hyperion/engines/aegis_export/setup_drop_key.sh"
  if [[ ! -f "${setup_script}" ]]; then
    _hyperion_log "ERROR" "Missing ${setup_script}"
    return 1
  fi
  # shellcheck source=/dev/null
  source "${setup_script}"
  engine_aegis_setup_key
  _hyperion_log "INFO" "Next step: run 'sudo hyperion ssh-register' to pin and register the key on the receiver."
}
