#!/usr/bin/env bash
set -euo pipefail

check_cluster_health() {
  local kubeconfig ingress_ns cert_ns
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  ingress_ns=$(_hyperion_cfg '.ingress.namespace')
  cert_ns=$(_hyperion_cfg '.cert_manager.namespace')
  export KUBECONFIG="${kubeconfig}"

  kubectl get nodes -o wide
  kubectl -n kube-system get pods -l k8s-app=calico-node
  kubectl -n kube-system get pods -l k8s-app=kube-dns
  kubectl -n metallb-system get ipaddresspools.metallb.io
  kubectl -n "${ingress_ns}" get svc ingress-nginx-controller
  kubectl -n "${cert_ns}" get pods

  _hyperion_state_set "check:cluster_health" "ok" "all core resources queried"
  _hyperion_log "INFO" "Cluster health check complete."
}