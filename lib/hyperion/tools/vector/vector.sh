#!/usr/bin/env bash
set -euo pipefail

# TOOL MODULE: Vector Log Aggregator & Shipper

tool_vector_is_installed() {
  command -v vector >/dev/null 2>&1
}

tool_vector_install() {
  curl --proto '=https' --tlsv1.2 -sSfL https://sh.vector.dev | bash -s -- -y --prefix /usr/local
  mkdir -p /etc/vector
  systemctl enable vector 2>/dev/null || true
}