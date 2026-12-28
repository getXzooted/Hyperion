#!/usr/bin/env bash
set -euo pipefail

HYPERION_ROOT="${HYPERION_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
HYPERION_CONFIG="${HYPERION_CONFIG:-${HYPERION_ROOT}/config/hyperion.yml}"

_hyperion_cfg() {
  local query_path="${1}"
  yq -r "${query_path} // \"\"" "${HYPERION_CONFIG}"
}

_hyperion_log() {
  local level="${1}"
  local message="${2}"
  local timestamp log_file
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  log_file=$(_hyperion_cfg '.paths.log_file')
  mkdir -p "$(dirname "${log_file}")"
  printf '[%s] [%s] %s\n' "${timestamp}" "${level}" "${message}" | tee -a "${log_file}" >&2
}

_hyperion_atomic_write() {
  local target_path="${1}"
  local target_dir tmp_file
  target_dir=$(dirname "${target_path}")
  mkdir -p "${target_dir}"
  tmp_file=$(mktemp "${target_dir}/.hyperion.XXXXXX")
  cat > "${tmp_file}"
  chmod 0644 "${tmp_file}"
  mv -f "${tmp_file}" "${target_path}"
}

_hyperion_event_append() {
  local phase_name="${1}"
  local status_val="${2}"
  local detail_msg="${3:-}"
  local events_file timestamp
  events_file=$(_hyperion_cfg '.paths.events_file')
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  mkdir -p "$(dirname "${events_file}")"
  jq -cn \
    --arg ts "${timestamp}" \
    --arg phase "${phase_name}" \
    --arg status "${status_val}" \
    --arg detail "${detail_msg}" \
    '{ts: $ts, phase: $phase, status: $status, detail: $detail}' >> "${events_file}"
}

_hyperion_state_set() {
  local phase_name="${1}"
  local status_val="${2}"
  local detail_msg="${3:-}"
  local state_file cluster_name node_name timestamp
  state_file=$(_hyperion_cfg '.paths.state_file')
  cluster_name=$(_hyperion_cfg '.cluster.name')
  node_name=$(_hyperion_cfg '.nodes.control_plane.hostname')
  timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  jq -n \
    --arg cluster "${cluster_name}" \
    --arg node "${node_name}" \
    --arg last_phase "${phase_name}" \
    --arg status "${status_val}" \
    --arg updated_at "${timestamp}" \
    '{cluster: $cluster, node: $node, last_phase: $last_phase, status: $status, updated_at: $updated_at}' \
    | _hyperion_atomic_write "${state_file}"
  _hyperion_event_append "${phase_name}" "${status_val}" "${detail_msg}"
}

_hyperion_require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    _hyperion_log "ERROR" "This command requires root privileges."
    exit 1
  fi
}

_hyperion_render_tpl() {
  local template_file="${1}"
  local output_file="${2}"
  envsubst < "${template_file}" | _hyperion_atomic_write "${output_file}"
}

_hyperion_node_ip() {
  local configured_ip
  configured_ip=$(_hyperion_cfg '.nodes.control_plane.ip')
  if [[ -z "${configured_ip}" || "${configured_ip}" == "auto" ]]; then
    ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}'
  else
    echo "${configured_ip}"
  fi
}