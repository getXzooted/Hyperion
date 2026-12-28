#!/usr/bin/env bash
set -euo pipefail

engine_ingress() {
  _hyperion_require_root
  local kubeconfig ingress_ver ingress_ns ingress_class run_dir tpl_file
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  ingress_ver=$(_hyperion_cfg '.versions.ingress_nginx')
  ingress_ns=$(_hyperion_cfg '.ingress.namespace')
  ingress_class=$(_hyperion_cfg '.ingress.class_name')
  run_dir=$(_hyperion_cfg '.paths.run_dir')
  tpl_file="${HYPERION_ROOT}/config/templates/ingress/values.yml.tpl"
  mkdir -p "${run_dir}"

  export KUBECONFIG="${kubeconfig}"
  kubectl apply -f "https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-${ingress_ver}/deploy/static/provider/cloud/deploy.yaml"
  kubectl -n "${ingress_ns}" rollout status deployment/ingress-nginx-controller --timeout=180s

  INGRESS_NAMESPACE="${ingress_ns}" \
  INGRESS_CLASS="${ingress_class}" \
    _hyperion_render_tpl "${tpl_file}" "${run_dir}/ingress-config.yml"
  kubectl apply -f "${run_dir}/ingress-config.yml"

  _hyperion_state_set "ingress" "ok"
  _hyperion_log "INFO" "Ingress-Nginx ${ingress_ver} deployed."
}