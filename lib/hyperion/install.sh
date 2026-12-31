#!/usr/bin/env bash
set -euo pipefail

hyperion_install() {
  _hyperion_require_root
  local motd_src motd_dest systemd_src systemd_dest

  motd_src="${HYPERION_ROOT}/config/templates/motd/99-hyperion"
  motd_dest=$(_hyperion_cfg '.paths.motd_dest')
  systemd_src="${HYPERION_ROOT}/config/templates/systemd/hyperion-watch.service.tpl"
  systemd_dest=$(_hyperion_cfg '.paths.systemd_dest')

  install -m 0755 "${motd_src}" "${motd_dest}"
  chmod 0755 "${HYPERION_ROOT}/bin/hyperion"
  ln -sf "${HYPERION_ROOT}/bin/hyperion" /usr/local/bin/hyperion
  HYPERION_BIN="${HYPERION_ROOT}/bin/hyperion" \
  HYPERION_ROOT="${HYPERION_ROOT}" \
    _hyperion_render_tpl "${systemd_src}" "${systemd_dest}"

  systemctl daemon-reload
  systemctl enable hyperion-watch.service
  local push_enabled push_host push_user push_key suricata_tpl suricata_dest
  push_enabled=$(_hyperion_cfg '.aegis_export.ssh_push.enabled')
  push_host=$(_hyperion_cfg '.aegis_export.ssh_push.host')
  push_user=$(_hyperion_cfg '.aegis_export.ssh_push.user')
  push_key=$(_hyperion_cfg '.aegis_export.ssh_push.key_file')
  suricata_tpl="${HYPERION_ROOT}/config/templates/systemd/hyperion-suricata-push.service.tpl"
  suricata_dest="/etc/systemd/system/hyperion-suricata-push.service"

  if [[ "${push_enabled}" == "true" && -f "${suricata_tpl}" && "${push_host}" != REPLACE_* && -n "${push_host}" ]]; then
    mkdir -p /var/lib/hyperion/exports/aegis
    touch /var/lib/hyperion/exports/aegis/suricata_alerts.jsonl

    KEY_FILE="${push_key}" \
    PUSH_USER="${push_user}" \
    PUSH_HOST="${push_host}" \
      _hyperion_render_tpl "${suricata_tpl}" "${suricata_dest}"
    systemctl daemon-reload
    systemctl enable --now hyperion-suricata-push.service
    _hyperion_log "INFO" "Installed and enabled hyperion-suricata-push.service."
  else
    _hyperion_log "WARN" "Skipping hyperion-suricata-push.service (ssh_push disabled or host still placeholder)."
  fi
  _hyperion_state_set "install" "ok"
  _hyperion_log "INFO" "Installed MOTD banner and systemd unit."
}