#!/usr/bin/env bash
set -euo pipefail

# TOOL MODULE: Suricata Network IDS

tool_suricata_is_installed() {
  command -v suricata >/dev/null 2>&1
}

tool_suricata_install() {
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y suricata

  local iface
  iface=$(ip -o route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')
  iface="${iface:-eth0}"

  if [[ -f /etc/suricata/suricata.yaml ]]; then
    sed -i "s/interface: eth0/interface: ${iface}/g" /etc/suricata/suricata.yaml
  fi

  mkdir -p /var/lib/suricata/rules
  if [[ ! -s /var/lib/suricata/rules/suricata.rules ]]; then
    echo 'alert http any any -> any any (msg:"TESTMYNIDS_HTTP_HIT"; content:"testmynids.org"; http_host; sid:9000001; rev:2;)' \
      > /var/lib/suricata/rules/suricata.rules
  fi

  systemctl enable --now suricata
}