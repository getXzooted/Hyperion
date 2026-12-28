[Unit]
Description=Project Hyperion Cluster State Watcher
After=network-online.target k3s.service
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=${HYPERION_BIN} check cluster_health
Environment=HYPERION_ROOT=${HYPERION_ROOT}
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target