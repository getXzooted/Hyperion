#!/usr/bin/env bash
set -euo pipefail

engine_metallb() {
  _hyperion_require_root
  local kubeconfig metallb_ver pool_name addr_range adv_name run_dir tpl_file
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  metallb_ver=$(_hyperion_cfg '.versions.metallb')
  pool_name=$(_hyperion_cfg '.metallb.pool_name')
  addr_range=$(_hyperion_cfg '.metallb.address_range')
  adv_name=$(_hyperion_cfg '.metallb.advertisement_name')
  run_dir=$(_hyperion_cfg '.paths.run_dir')
  tpl_file="${HYPERION_ROOT}/config/templates/metallb/pool.yml.tpl"
  mkdir -p "${run_dir}"

  export KUBECONFIG="${kubeconfig}"
  kubectl apply -f "https://raw.githubusercontent.com/metallb/metallb/${metallb_ver}/config/manifests/metallb-native.yaml"
  kubectl -n metallb-system rollout status deployment/controller --timeout=180s

  POOL_NAME="${pool_name}" \
  ADDRESS_RANGE="${addr_range}" \
  ADVERTISEMENT_NAME="${adv_name}" \
    _hyperion_render_tpl "${tpl_file}" "${run_dir}/metallb-pool.yml"

  kubectl apply -f "${run_dir}/metallb-pool.yml"
  _hyperion_state_set "metallb" "ok"
  _hyperion_log "INFO" "MetalLB ${metallb_ver} configured (${addr_range})."
}