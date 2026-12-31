#!/usr/bin/env bash
set -euo pipefail

# TOOL MODULE: Suricata Network IDS

tool_suricata_is_installed() {
  command -v suricata >/dev/null 2>&1
}

tool_suricata_install() {
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y suricata
  systemctl enable suricata
}