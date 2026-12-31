#!/usr/bin/env bash
set -euo pipefail

# ENGINE: Profile-Driven Tool Provisioner
# Reads a YAML profile manifest and idempotently runs each listed tool module.
# Supports --dry-run to preview actions without modifying the system.

_provision_run_tool() {
  local tool="${1}"
  local dry_run="${2:-false}"
  local tools_dir="${TOOLS_DIR:-${HYPERION_ROOT}/lib/hyperion/tools}"
  local tool_script="${tools_dir}/${tool}/${tool}.sh"

  if [[ ! -f "${tool_script}" ]]; then
    _hyperion_log "ERROR" "Tool module missing: ${tool_script}"
    return 1
  fi

  # shellcheck source=/dev/null
  source "${tool_script}"

  if declare -F "tool_${tool}_is_installed" >/dev/null 2>&1; then
    if "tool_${tool}_is_installed"; then
      _hyperion_log "INFO" "[SKIP] ${tool} is already installed."
      return 0
    fi
  fi

  if ! declare -F "tool_${tool}_install" >/dev/null 2>&1; then
    _hyperion_log "ERROR" "Tool '${tool}' does not define tool_${tool}_install()."
    return 1
  fi

  if [[ "${dry_run}" == "true" ]]; then
    _hyperion_log "INFO" "[DRY-RUN] Would install tool: ${tool} (${tool_script})"
    return 0
  fi

  _hyperion_log "INFO" "[STEP] Installing ${tool}..."
  "tool_${tool}_install"
  _hyperion_log "INFO" "[OK] ${tool} installed."
}

engine_provision() {
  local profile=""
  local dry_run="false"

  while [[ $# -gt 0 ]]; do
    case "${1}" in
      --dry-run|-n)
        dry_run="true"
        shift
        ;;
      *)
        profile="${1}"
        shift
        ;;
    esac
  done

  if [[ "${dry_run}" != "true" ]]; then
    _hyperion_require_root
  fi

  if [[ -z "${profile}" ]]; then
    profile="$(_hyperion_cfg '.profile')"
  fi

  if [[ -z "${profile}" || "${profile}" == "null" ]]; then
    _hyperion_log "ERROR" "No profile specified. Pass one ('hyperion provision <profile>') or set '.profile' in hyperion.yml."
    return 1
  fi

  local profiles_dir="${PROFILES_DIR:-${HYPERION_ROOT}/config/profiles}"
  local profile_file="${profiles_dir}/${profile}.yml"

  if [[ ! -f "${profile_file}" ]]; then
    _hyperion_log "ERROR" "Profile manifest not found: ${profile_file}"
    return 1
  fi

  _hyperion_log "INFO" "Provisioning profile '${profile}' (dry_run=${dry_run})..."

  local tool
  local count=0
  while IFS= read -r tool; do
    [[ -z "${tool}" ]] && continue
    count=$((count + 1))
    _provision_run_tool "${tool}" "${dry_run}"
  done < <(yq -r '.tools[]? // empty' "${profile_file}")

  if [[ "${count}" -eq 0 ]]; then
    _hyperion_log "WARN" "Profile '${profile}' listed no tools in ${profile_file}."
  fi

  if [[ "${dry_run}" != "true" ]]; then
    _hyperion_state_set "provision:${profile}" "ok" "processed ${count} tool(s)"
  fi

  _hyperion_log "INFO" "Profile '${profile}' complete (${count} tool(s))."
}