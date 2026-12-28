#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/getXzooted/Hyperion.git"
BRANCH="main"
INSTALL_DIR="/opt/hyperion"

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Run with sudo: curl -fsSL ... | sudo bash" >&2
  exit 1
fi

apt-get update -qq
apt-get install -y -qq git curl jq yq

if [[ -d "${INSTALL_DIR}/.git" ]]; then
  echo "[INFO] Updating existing Hyperion repo in ${INSTALL_DIR}..."
  git -C "${INSTALL_DIR}" fetch origin "${BRANCH}"
  git -C "${INSTALL_DIR}" checkout "${BRANCH}"
  git -C "${INSTALL_DIR}" pull --ff-only origin "${BRANCH}"
else
  echo "[INFO] Cloning Hyperion into ${INSTALL_DIR}..."
  git clone --branch "${BRANCH}" "${REPO_URL}" "${INSTALL_DIR}"
fi

chmod +x "${INSTALL_DIR}/bin/hyperion" "${INSTALL_DIR}/config/templates/motd/99-hyperion"
ln -sf "${INSTALL_DIR}/bin/hyperion" /usr/local/bin/hyperion

"${INSTALL_DIR}/bin/hyperion" install
echo "[INFO] Hyperion installed. Run: sudo hyperion bootstrap"