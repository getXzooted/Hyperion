#!/usr/bin/env bash
set -euo pipefail

engine_k3s() {
  _hyperion_require_root
  local pod_cidr service_cidr node_ip

  pod_cidr=$(_hyperion_cfg '.cluster.pod_cidr')
  service_cidr=$(_hyperion_cfg '.cluster.service_cidr')
  node_ip=$(_hyperion_cfg '.nodes.control_plane.ip')

  if command -v k3s >/dev/null 2>&1 && systemctl is-active --quiet k3s; then
    _hyperion_log "INFO" "K3s is already running; skipping install."
    _hyperion_state_set "k3s" "ok"
    return 0
  fi

  curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server \
    --flannel-backend=none \
    --disable-network-policy \
    --disable=traefik \
    --disable=servicelb \
    --cluster-cidr=${pod_cidr} \
    --service-cidr=${service_cidr} \
    --node-ip=${node_ip} \
    --write-kubeconfig-mode=0640" sh -

  _hyperion_state_set "k3s" "ok"
  _hyperion_log "INFO" "K3s server installed (traefik/servicelb/flannel disabled)."
}