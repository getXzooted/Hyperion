#!/usr/bin/env bash
set -euo pipefail

# TOOL MODULE: Vector Log Aggregator & Shipper

tool_vector_is_installed() {
  command -v vector >/dev/null 2>&1
}

tool_vector_install() {
  curl --proto '=https' --tlsv1.2 -sSfL https://sh.vector.dev | bash -s -- -y --prefix /usr/local
  mkdir -p /etc/vector /var/lib/hyperion/exports/aegis

  cat <<'EOF' > /etc/vector/vector.yaml
sources:
  suricata_eve:
    type: file
    include:
      - /var/log/suricata/eve.json
    read_from: end

transforms:
  suricata_alerts_only:
    type: filter
    inputs:
      - suricata_eve
    condition: 'parse_json!(.message).event_type == "alert"'

sinks:
  aegis_export:
    type: file
    inputs:
      - suricata_alerts_only
    path: /var/lib/hyperion/exports/aegis/suricata_alerts.jsonl
    encoding:
      codec: text
EOF

  cat <<'EOF' > /etc/systemd/system/vector.service
[Unit]
Description=Vector Suricata Alert Forwarder
After=network-online.target suricata.service
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/vector --config /etc/vector/vector.yaml
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

  systemctl daemon-reload
  systemctl enable --now vector.service
}