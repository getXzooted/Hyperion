#!/usr/bin/env bash
set -euo pipefail

engine_bootstrap() {
  _hyperion_require_root
  local target_host cmdline_file="/boot/firmware/cmdline.txt"
  target_host=$(_hyperion_cfg '.nodes.control_plane.hostname')

  hostnamectl set-hostname "${target_host}"
  apt-get update -qq
  apt-get install -y -qq curl jq yq iptables nftables gettext-base ca-certificates

  # Disable swap for Kubernetes stability
  if swapon --show | grep -q .; then
    swapoff -a
    sed -i.bak '/swap/d' /etc/fstab
  fi

  # Enable cgroups v2 memory accounting on Raspberry Pi OS Lite
  if [[ -f "${cmdline_file}" ]] && ! grep -q "cgroup_enable=memory" "${cmdline_file}"; then
    sed -i '1 s/$/ cgroup_enable=cpuset cgroup_enable=memory cgroup_memory=1/' "${cmdline_file}"
    _hyperion_log "WARN" "Added cgroup flags to ${cmdline_file}. Reboot before running k3s."
  fi

  cat <<'EOF' | _hyperion_atomic_write /etc/sysctl.d/99-hyperion.conf
net.ipv4.ip_forward = 1
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
EOF
  sysctl --system >/dev/null

  _hyperion_state_set "bootstrap" "ok"
  _hyperion_log "INFO" "Bootstrap complete on ${target_host}."
}