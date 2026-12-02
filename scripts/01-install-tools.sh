#!/bin/bash
# Run as root:  wsl -d Ubuntu-26.04 -u root -- bash /mnt/d/archer-r5-openwrt/scripts/01-install-tools.sh
set -e
export DEBIAN_FRONTEND=noninteractive
echo "Acquire::ForceIPv4 \"true\";" > /etc/apt/apt.conf.d/99force-ipv4
apt-get update -qq
apt-get install -y -qq binwalk device-tree-compiler squashfs-tools xxd libssl-dev build-essential \
  pipx python3-pip wget curl unzip 7zip jq lz4 zstd mtd-utils binutils-multiarch \
  binutils-aarch64-linux-gnu binutils-arm-linux-gnueabi cargo rustc pkg-config \
  liblzma-dev libbz2-dev zlib1g-dev libfontconfig1-dev libssl-dev 2>&1 | tail -5 || true
echo "--- versions"
dpkg -l binwalk device-tree-compiler squashfs-tools libssl-dev 2>/dev/null | awk '/^ii/{print $2, $3}'
