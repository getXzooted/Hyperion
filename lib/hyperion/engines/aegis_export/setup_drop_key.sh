#!/usr/bin/env bash
set -euo pipefail

# Provision the sender Ed25519 keypair and optionally register its forced-command
# public key on the receiving Aegis host. All defaults come from hyperion.yml.
engine_aegis_setup_key() {
  _hyperion_require_root

  local cluster_name key_file key_dir pub_file push_host push_user
  local admin_user="${1:-}"
  local forced_cmd="${2:-/usr/local/bin/aegis-ingest-hyperion}"

  cluster_name=$(_hyperion_cfg '.cluster.name')
  key_file=$(_hyperion_cfg '.aegis_export.ssh_push.key_file')
  push_host=$(_hyperion_cfg '.aegis_export.ssh_push.host')
  push_user=$(_hyperion_cfg '.aegis_export.ssh_push.user')

  key_dir=$(dirname "${key_file}")
  pub_file="${key_file}.pub"

  mkdir -p "${key_dir}"
  chmod 0700 "${key_dir}"

  if [[ ! -f "${key_file}" ]]; then
    ssh-keygen -t ed25519 -N "" -C "${cluster_name}-export" -f "${key_file}"
    chmod 0600 "${key_file}"
    _hyperion_log "INFO" "Generated export keypair: ${key_file}"
  else
    _hyperion_log "INFO" "Reusing existing export keypair: ${key_file}"
  fi

  local pub_key auth_line
  pub_key=$(cat "${pub_file}")
  auth_line="command=\"${forced_cmd}\",no-port-forwarding,no-X11-forwarding,no-agent-forwarding,no-pty ${pub_key}"

  # If an admin user is passed, register the forced-command key remotely
  if [[ -n "${admin_user}" ]]; then
    _hyperion_log "INFO" "Registering forced-command key on ${push_user}@${push_host} via ${admin_user}..."
    ssh "${admin_user}@${push_host}" "
      set -euo pipefail
      sudo mkdir -p /home/${push_user}/.ssh
      sudo chmod 0700 /home/${push_user}/.ssh
      sudo touch /home/${push_user}/.ssh/authorized_keys
      if ! sudo grep -Fq '${pub_key}' /home/${push_user}/.ssh/authorized_keys; then
        printf '%s\n' '${auth_line}' | sudo tee -a /home/${push_user}/.ssh/authorized_keys >/dev/null
      fi
      sudo chown -R ${push_user}:${push_user} /home/${push_user}/.ssh
      sudo chmod 0600 /home/${push_user}/.ssh/authorized_keys
    "
    _hyperion_log "INFO" "Registered key in /home/${push_user}/.ssh/authorized_keys"
  else
    _hyperion_log "INFO" "No admin user provided; printing authorized_keys line:"
    printf '%s\n' "${auth_line}"
  fi
}