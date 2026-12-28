#!/usr/bin/env bash
set -euo pipefail

engine_cert_manager() {
  _hyperion_require_root
  local kubeconfig cert_ver cert_ns issuer_name run_dir tpl_file
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  cert_ver=$(_hyperion_cfg '.versions.cert_manager')
  cert_ns=$(_hyperion_cfg '.cert_manager.namespace')
  issuer_name=$(_hyperion_cfg '.cert_manager.issuer_name')
  run_dir=$(_hyperion_cfg '.paths.run_dir')
  tpl_file="${HYPERION_ROOT}/config/templates/cert-manager/cluster-issuer.yml.tpl"
  mkdir -p "${run_dir}"

  export KUBECONFIG="${kubeconfig}"
  kubectl apply -f "https://github.com/cert-manager/cert-manager/releases/download/${cert_ver}/cert-manager.yaml"
  kubectl -n "${cert_ns}" rollout status deployment/cert-manager-webhook --timeout=180s

  ISSUER_NAME="${issuer_name}" \
    _hyperion_render_tpl "${tpl_file}" "${run_dir}/cluster-issuer.yml"
  kubectl apply -f "${run_dir}/cluster-issuer.yml"

  _hyperion_state_set "cert-manager" "ok"
  _hyperion_log "INFO" "Cert-Manager ${cert_ver} and ${issuer_name} ready."
}