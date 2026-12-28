#!/usr/bin/env bash
set -euo pipefail

engine_aegis_export() {
  local kubeconfig output_dir snapshot_file checksum_file events_file max_events
  local cluster_name node_name timestamp node_ready pod_total pod_not_ready
  local netpol_count recent_events temp_temp cpu_load mem_avail_kb disk_pct

  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  output_dir=$(_hyperion_cfg '.aegis_export.output_dir')
  snapshot_file=$(_hyperion_cfg '.aegis_export.snapshot_file')
  checksum_file=$(_hyperion_cfg '.aegis_export.checksum_file')
  events_file=$(_hyperion_cfg '.paths.events_file')
  max_events=$(_hyperion_cfg '.aegis_export.max_events')
  cluster_name=$(_hyperion_cfg '.cluster.name')
  node_name=$(_hyperion_cfg '.nodes.control_plane.hostname')
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  mkdir -p "${output_dir}"
  export KUBECONFIG="${kubeconfig}"

  # Host vitals (Pi 5 / CM5 safe)
  temp_temp="unknown"
  if [[ -r /sys/class/thermal/thermal_zone0/temp ]]; then
    temp_temp=$(awk '{printf "%.1f", $1/1000}' /sys/class/thermal/thermal_zone0/temp)
  fi
  cpu_load=$(awk '{print $1}' /proc/loadavg)
  mem_avail_kb=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
  disk_pct=$(df -P / | awk 'NR==2 {gsub(/%/, "", $5); print $5}')

  # Cluster posture (sanitized summary only, no secrets or env dumps)
  node_ready=$(kubectl get nodes -o json | jq -r '[.items[] | .status.conditions[] | select(.type=="Ready" and .status=="True")] | length')
  pod_total=$(kubectl get pods -A -o json | jq -r '.items | length')
  pod_not_ready=$(kubectl get pods -A -o json | jq -r '[.items[] | select(.status.phase != "Running" and .status.phase != "Succeeded")] | length')
  netpol_count=$(kubectl get globalnetworkpolicies.projectcalico.org -o json 2>/dev/null | jq -r '.items | length' || echo "0")

  recent_events="[]"
  if [[ -f "${events_file}" ]]; then
    recent_events=$(tail -n "${max_events}" "${events_file}" | jq -sc '.')
  fi

  jq -n \
    --arg schema "hyperion.aegis.v1" \
    --arg exported_at "${timestamp}" \
    --arg cluster "${cluster_name}" \
    --arg node "${node_name}" \
    --arg cpu_temp_c "${temp_temp}" \
    --arg load_1m "${cpu_load}" \
    --argjson mem_avail_kb "${mem_avail_kb}" \
    --argjson root_disk_pct "${disk_pct}" \
    --argjson nodes_ready "${node_ready}" \
    --argjson pods_total "${pod_total}" \
    --argjson pods_not_ready "${pod_not_ready}" \
    --argjson global_netpol_count "${netpol_count}" \
    --argjson recent_events "${recent_events}" \
    '{
      schema: $schema,
      exported_at: $exported_at,
      cluster: $cluster,
      node: $node,
      host: {
        cpu_temp_c: $cpu_temp_c,
        load_1m: $load_1m,
        mem_avail_kb: $mem_avail_kb,
        root_disk_pct: $root_disk_pct
      },
      k3s: {
        nodes_ready: $nodes_ready,
        pods_total: $pods_total,
        pods_not_ready: $pods_not_ready,
        global_netpol_count: $global_netpol_count
      },
      recent_events: $recent_events
    }' | _hyperion_atomic_write "${snapshot_file}"

  (cd "${output_dir}" && sha256sum "$(basename "${snapshot_file}")") | _hyperion_atomic_write "${checksum_file}"

  local push_enabled push_host push_user push_key
  push_enabled=$(_hyperion_cfg '.aegis_export.ssh_push.enabled')
  if [[ "${push_enabled}" == "true" ]]; then
    push_host=$(_hyperion_cfg '.aegis_export.ssh_push.host')
    push_user=$(_hyperion_cfg '.aegis_export.ssh_push.user')
    push_key=$(_hyperion_cfg '.aegis_export.ssh_push.key_file')
    ssh -i "${push_key}" -o BatchMode=yes -o StrictHostKeyChecking=yes \
      "${push_user}@${push_host}" snapshot < "${snapshot_file}"
    ssh -i "${push_key}" -o BatchMode=yes -o StrictHostKeyChecking=yes \
      "${push_user}@${push_host}" checksum < "${checksum_file}"
    _hyperion_log "INFO" "Pushed snapshot one-way to ${push_user}@${push_host}."
  fi

  _hyperion_state_set "aegis_export" "ok" "snapshot exported to ${snapshot_file}"
  _hyperion_log "INFO" "Exported Aegis audit snapshot: ${snapshot_file}"
}