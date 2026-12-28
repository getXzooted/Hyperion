#!/usr/bin/env bash
set -euo pipefail

engine_flux() {
  _hyperion_require_root
  local kubeconfig owner repo branch cluster_path token_file
  kubeconfig=$(_hyperion_cfg '.cluster.kubeconfig')
  owner=$(_hyperion_cfg '.flux.repo_owner')
  repo=$(_hyperion_cfg '.flux.repo_name')
  branch=$(_hyperion_cfg '.flux.branch')
  cluster_path=$(_hyperion_cfg '.flux.cluster_path')
  token_file=$(_hyperion_cfg '.flux.token_file')

  if ! command -v flux >/dev/null 2>&1; then
    curl -s https://fluxcd.io/install.sh | bash
  fi

  if [[ ! -f "${token_file}" ]]; then
    _hyperion_log "WARN" "Token file missing (${token_file}); skipping Flux bootstrap."
    _hyperion_state_set "flux" "skipped"
    return 0
  fi

  export KUBECONFIG="${kubeconfig}"
  flux bootstrap github \
    --owner="${owner}" \
    --repository="${repo}" \
    --branch="${branch}" \
    --path="${cluster_path}" \
    --token-auth < "${token_file}"

  _hyperion_state_set "flux" "ok"
  _hyperion_log "INFO" "FluxCD bootstrapped against ${owner}/${repo}@${branch}."
}