[Unit]
Description=Hyperion Realtime Suricata Alert Streamer to Aegis
After=network-online.target vector.service
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/env bash -c 'tail -n0 -F /var/lib/hyperion/exports/aegis/suricata_alerts.jsonl | while IFS= read -r line; do [[ -n "$line" ]] || continue; printf "%s\n" "$line" | ssh -i ${KEY_FILE} -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=5 ${PUSH_USER}@${PUSH_HOST} alerts || echo "[WARN] SSH alert push failed (exit $?)" >&2; done'
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target