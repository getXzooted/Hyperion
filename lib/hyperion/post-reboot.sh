#!/usr/bin/env bash
set -euo pipefail

sudo /opt/hyperion/bin/hyperion k3s
sudo /opt/hyperion/bin/hyperion calico
sudo /opt/hyperion/bin/hyperion metallb
sudo /opt/hyperion/bin/hyperion ingress
sudo /opt/hyperion/bin/hyperion cert_manager
sudo /opt/hyperion/bin/hyperion flux          # skips cleanly if no token file yet

# 1. Confirm K3s, Calico, CoreDNS, MetalLB, Ingress-Nginx, and Cert-Manager are up
sudo /opt/hyperion/bin/hyperion check cluster_health

# 2. Prove zero-trust works (raw ping egress blocked, CoreDNS still resolves)
sudo /opt/hyperion/bin/hyperion check netpol_verify

# 3. Cut a health snapshot and verify its checksum
sudo /opt/hyperion/bin/hyperion aegis_export
sha256sum -c /var/lib/hyperion/exports/aegis/hyperion_snapshot.sha256

# 4. Inspect the rolling state and audit trail
sudo /opt/hyperion/bin/hyperion status
tail -n 10 /var/lib/hyperion/events.jsonl