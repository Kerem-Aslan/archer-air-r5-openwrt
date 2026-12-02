#!/bin/bash
# Clone OpenWrt main into WSL-native fs and prepare feeds (no device interaction)
set -e
sudo_needed=0
cd ~ && [ -d openwrt ] || git clone -q https://github.com/openwrt/openwrt.git openwrt
cd openwrt && git log -1 --format='%H %cd'
./scripts/feeds update -a >/dev/null 2>&1 && ./scripts/feeds install -a >/dev/null 2>&1 && echo FEEDS_OK
