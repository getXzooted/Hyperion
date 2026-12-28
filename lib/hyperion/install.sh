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
  HYPERION_BIN="${HYPERION_ROOT}/bin/hyperion" \
  HYPERION_ROOT="${HYPERION_ROOT}" \
    _hyperion_render_tpl "${systemd_src}" "${systemd_dest}"

  systemctl daemon-reload
  systemctl enable hyperion-watch.service
  _hyperion_state_set "install" "ok"
  _hyperion_log "INFO" "Installed MOTD banner and systemd unit."
}