#!/usr/bin/env bash
source <(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/build.func)
# Copyright (c) 2021-2026 tteck
# Author: tteck (tteckster)
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://jellyfin.org/

APP="Jellyfin"
var_tags="${var_tags:-media}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-2048}"
var_disk="${var_disk:-16}"
var_os="${var_os:-ubuntu}"
var_version="${var_version:-24.04}"
var_unprivileged="${var_unprivileged:-1}"
var_gpu="${var_gpu:-yes}"

# Jellyfin version to install - modified for 10.10.7
JELLYFIN_VERSION="10.10.7"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources
  if [[ ! -d /usr/lib/jellyfin ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if ! grep -qEi 'ubuntu' /etc/os-release; then
    msg_info "Updating Intel Dependencies"
    rm -f ~/.intel-* || true
    fetch_and_deploy_gh_release "intel-igc-core-2" "intel/intel-graphics-compiler" "binary" "latest" "" "intel-igc-core-2_*_amd64.deb"
    fetch_and_deploy_gh_release "intel-igc-opencl-2" "intel/intel-graphics-compiler" "binary" "latest" "" "intel-igc-opencl-2_*_amd64.deb"
    fetch_and_deploy_gh_release "intel-libgdgmm12" "intel/compute-runtime" "binary" "latest" "" "libigdgmm12_*_amd64.deb"
    fetch_and_deploy_gh_release "intel-opencl-icd" "intel/compute-runtime" "binary" "latest" "" "intel-opencl-icd_*_amd64.deb"
    msg_ok "Updated Intel Dependencies"
  fi

  msg_info "Updating Jellyfin"
  if ! dpkg -s libjemalloc2 >/dev/null 2>&1; then
    $STD apt install -y libjemalloc2
  fi
  if [[ ! -f /usr/lib/libjemalloc.so ]]; then
    ln -sf /usr/lib/x86_64-linux-gnu/libjemalloc.so.2 /usr/lib/libjemalloc.so
  fi
  $STD apt update
  $STD apt -y upgrade
  $STD apt -y --with-new-pkgs upgrade jellyfin jellyfin-server
  msg_ok "Updated Jellyfin"
  msg_ok "Updated successfully!"
  exit
}

function install_specific_jellyfin_version() {
  msg_info "Installing Jellyfin version ${JELLYFIN_VERSION}"
  
  # Add Jellyfin repository
  $STD apt install -y apt-transport-https gnupg
  wget -O - https://repo.jellyfin.org/jellyfin_team.gpg.key | $STD apt-key add -
  echo "deb [arch=$(dpkg --print-architecture)] https://repo.jellyfin.org/$( awk -F'=' '/^ID=/{ print $NF }' /etc/os-release ) $( awk -F'=' '/^VERSION_CODENAME=/{ print $NF }' /etc/os-release ) main" | $STD tee /etc/apt/sources.list.d/jellyfin.list
  
  # Update package list
  $STD apt update
  
  # Install specific version
  $STD apt install -y jellyfin=${JELLYFIN_VERSION}* jellyfin-server=${JELLYFIN_VERSION}* jellyfin-web=${JELLYFIN_VERSION}*
  
  # Hold the packages at this version to prevent automatic upgrades
  $STD apt-mark hold jellyfin jellyfin-server jellyfin-web
  
  msg_ok "Jellyfin ${JELLYFIN_VERSION} installed successfully"
}

start
build_container

# Modified installation section
install_specific_jellyfin_version

description

msg_ok "Completed successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW} Access it using the following URL:${CL}"
echo -e "${TAB}${GATEWAY}${BGN}http://${IP}:8096${CL}"
