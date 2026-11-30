#!/usr/bin/env bash

# Self-hosted RetroAssembly helper script (community-scripts style)
# Author: <your-github-username>
# License: MIT
# Source: https://github.com/arianrhodsandlot/retroassembly

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt install -y \
  build-essential \
  python3 \
  git
msg_ok "Installed Dependencies"

NODE_VERSION="24" NODE_MODULE="pnpm" setup_nodejs

fetch_and_deploy_gh_release "retroassembly" "arianrhodsandlot/retroassembly" "tarball" "latest" "/opt/retroassembly"

msg_info "Building RetroAssembly"
cd /opt/retroassembly
export CI=true
export NODE_OPTIONS="--max-old-space-size=3072"
$STD pnpm install --frozen-lockfile
$STD pnpm run build
mkdir -p /opt/retroassembly/data
cat <<EOF >/opt/retroassembly/.env
NODE_ENV=production
PORT=8000
# Optional runtime settings (prefix: RETROASSEMBLY_RUN_TIME_), e.g.:
# RETROASSEMBLY_RUN_TIME_MAX_ROM_COUNT=1000
EOF
msg_ok "Built RetroAssembly"

msg_info "Creating Service"
cat <<EOF >/etc/systemd/system/retroassembly.service
[Unit]
Description=RetroAssembly - browser-based retro game cabinet
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/retroassembly
EnvironmentFile=/opt/retroassembly/.env
ExecStart=$(command -v pnpm) start
Restart=always
RestartSec=5
User=root

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now retroassembly
msg_ok "Created Service"

motd_ssh
customize
cleanup_lxc
