#!/usr/bin/env bash
set -euo pipefail

# Register the sender's forced-command public key on the receiving host.
# Uses existing YAML/CLI values when set; prompts only when missing or still a placeholder.
engine_aegis_register_key() {
  local admin_user="${1:-}"
  local target_host="${2:-$(_hyperion_cfg '.aegis_export.ssh_push.host')}"
  local drop_user="${3:-$(_hyperion_cfg '.aegis_export.ssh_push.user')}"
  local key_file="${4:-$(_hyperion_cfg '.aegis_export.ssh_push.key_file')}"
  local forced_cmd="${5:-$(_hyperion_cfg '.aegis_export.ssh_push.forced_command')}"

  if [[ -z "${target_host}" || "${target_host}" == "null" || "${target_host}" == "auto" || "${target_host}" == REPLACE_* ]]; then
    read -r -p "Enter receiver host/IP: " target_host
  fi

  if [[ -z "${admin_user}" ]]; then
    read -r -p "Enter admin SSH user on ${target_host}: " admin_user
  fi

  if [[ -z "${target_host}" || -z "${admin_user}" ]]; then
    _hyperion_log "ERROR" "Receiver host and admin user are required."
    return 1
  fi

  local pub_file="${key_file}.pub"
  if [[ ! -f "${pub_file}" ]]; then
    _hyperion_log "ERROR" "Public key missing: ${pub_file}. Run 'hyperion aegis_key' first."
    return 1
  fi

  local pub_key auth_line
  pub_key=$(cat "${pub_file}")
  auth_line="command=\"${forced_cmd}\",no-port-forwarding,no-X11-forwarding,no-agent-forwarding,no-pty ${pub_key}"

  _hyperion_log "INFO" "Registering forced-command key for ${drop_user}@${target_host} via ${admin_user}..."

  ssh "${admin_user}@${target_host}" "
    set -euo pipefail
    sudo mkdir -p /home/${drop_user}/.ssh
    sudo chmod 0700 /home/${drop_user}/.ssh
    sudo touch /home/${drop_user}/.ssh/authorized_keys
    if ! sudo grep -Fq '${pub_key}' /home/${drop_user}/.ssh/authorized_keys; then
      printf '%s\n' '${auth_line}' | sudo tee -a /home/${drop_user}/.ssh/authorized_keys >/dev/null
    fi
    sudo chown -R ${drop_user}:${drop_user} /home/${drop_user}/.ssh
    sudo chmod 0600 /home/${drop_user}/.ssh/authorized_keys
    echo '[OK] Key installed in /home/${drop_user}/.ssh/authorized_keys'
  "
}