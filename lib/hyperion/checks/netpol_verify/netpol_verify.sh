#!/usr/bin/env bash
set -euo pipefail

check_netpol_verify() {
  local kubeconfig probe_name="hyperion-netpol-probe" ping_failed=0 dns_ok=0
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  export KUBECONFIG="${kubeconfig}"

  trap 'kubectl delete pod "${probe_name}" -n default --ignore-not-found --wait=false >/dev/null 2>&1 || true' EXIT

  kubectl run "${probe_name}" -n default --image=busybox:1.36 --restart=Never --command -- sleep 60 >/dev/null
  kubectl wait pod/"${probe_name}" -n default --for=condition=Ready --timeout=60s >/dev/null

  if ! kubectl exec -n default "${probe_name}" -- ping -c 1 -W 2 1.1.1.1 >/dev/null 2>&1; then
    ping_failed=1
    _hyperion_log "INFO" "PASS: raw ICMP egress blocked by default-deny."
  else
    _hyperion_log "ERROR" "FAIL: raw ICMP egress succeeded."
  fi

  if kubectl exec -n default "${probe_name}" -- nslookup kubernetes.default >/dev/null 2>&1; then
    dns_ok=1
    _hyperion_log "INFO" "PASS: CoreDNS resolved kubernetes.default."
  else
    _hyperion_log "ERROR" "FAIL: CoreDNS failed to resolve kubernetes.default."
  fi

  if [[ "${ping_failed}" -eq 1 && "${dns_ok}" -eq 1 ]]; then
    _hyperion_state_set "check:netpol_verify" "ok" "egress blocked, coredns ok"
    return 0
  fi

  _hyperion_state_set "check:netpol_verify" "fail" "ping_blocked=${ping_failed} dns_ok=${dns_ok}"
  return 1
}