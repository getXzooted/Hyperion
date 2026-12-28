#!/usr/bin/env bash
set -euo pipefail

engine_calico() {
  _hyperion_require_root
  local kubeconfig calico_ver control_ip run_dir tpl_dir
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  calico_ver=$(_hyperion_cfg '.versions.calico')
  control_ip=$(_hyperion_node_ip)
  run_dir=$(_hyperion_cfg '.paths.run_dir')
  tpl_dir="${HYPERION_ROOT}/config/templates/calico"
  mkdir -p "${run_dir}"

  export KUBECONFIG="${kubeconfig}"
  local pod_cidr
  pod_cidr=$(_hyperion_cfg '.cluster.pod_cidr')
  curl -sfL "https://raw.githubusercontent.com/projectcalico/calico/${calico_ver}/manifests/calico.yaml" \
    | sed "s|192.168.0.0/16|${pod_cidr}|g" \
    | _hyperion_atomic_write "${run_dir}/calico.yaml"

  kubectl apply -f "${run_dir}/calico.yaml"
  kubectl -n kube-system rollout status daemonset/calico-node --timeout=300s
  CONTROL_PLANE_IP="${control_ip}" \
  POD_CIDR="${pod_cidr}" \
  SERVICE_CIDR="${service_cidr}" \
    _hyperion_render_tpl "${tpl_dir}/01-allow-coredns-api.yml" "${run_dir}/01-allow-coredns-api.yml"
  cp "${tpl_dir}/00-default-deny.yml" "${run_dir}/00-default-deny.yml"

  kubectl apply -f "${run_dir}/01-allow-coredns-api.yml"
  kubectl apply -f "${run_dir}/00-default-deny.yml"

  _hyperion_state_set "calico" "ok"
  _hyperion_log "INFO" "Calico ${calico_ver} and zero-trust policies applied."
}