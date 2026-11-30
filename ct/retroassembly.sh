#!/usr/bin/env bash

# Self-hosted RetroAssembly helper script (community-scripts style)
# Author: <your-github-username>
# License: MIT
# Source: https://github.com/arianrhodsandlot/retroassembly

# ------------------------------------------------------------------------------
# SELF-HOSTING: set this to the raw base URL where YOUR copy of this repo is
# served. It must contain  ct/retroassembly.sh  and  install/retroassembly-install.sh
# Examples:
#   https://raw.githubusercontent.com/YOU/proxmox-scripts/main
#   https://git.example.com/YOU/proxmox-scripts/raw/branch/main
#   http://192.168.1.10:8080            (any plain web server)
# You can also override it at runtime:  COMMUNITY_SCRIPTS_URL=... bash retroassembly.sh
# ------------------------------------------------------------------------------
export COMMUNITY_SCRIPTS_URL="${COMMUNITY_SCRIPTS_URL:-https://raw.githubusercontent.com/bluser86/proxmoxve-scripts/refs/heads/main}"

# The shared engine (build.func etc.) stays upstream; only the app scripts are yours.
_CS_CORE_URL="${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}"
_CS_ENGINE="$(curl -fsSL "${_CS_CORE_URL}/core/build.func")" || {
  echo "ERROR: could not download the community-scripts engine from ${_CS_CORE_URL}" >&2
  exit 1
}
source /dev/stdin <<<"$_CS_ENGINE"

APP="RetroAssembly"
var_tags="${var_tags:-gaming;emulator}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-4096}"
var_disk="${var_disk:-16}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
var_unprivileged="${var_unprivileged:-1}"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/retroassembly ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if check_for_gh_release "retroassembly" "arianrhodsandlot/retroassembly"; then
    msg_info "Stopping Service"
    systemctl stop retroassembly
    msg_ok "Stopped Service"

    NODE_VERSION="24" NODE_MODULE="pnpm" setup_nodejs

    CLEAN_INSTALL=1 CLEAN_INSTALL_KEEP="data .env" fetch_and_deploy_gh_release "retroassembly" "arianrhodsandlot/retroassembly" "tarball" "latest" "/opt/retroassembly"

    msg_info "Rebuilding ${APP}"
    cd /opt/retroassembly
    export CI=true
    export NODE_OPTIONS="--max-old-space-size=3072"
    $STD pnpm install --frozen-lockfile
    $STD pnpm run build
    msg_ok "Rebuilt ${APP}"

    msg_info "Starting Service"
    systemctl start retroassembly
    msg_ok "Started Service"
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW} Access it using the following URL:${CL}"
echo -e "${TAB}${GATEWAY}${BGN}http://${IP}:8000${CL}"
