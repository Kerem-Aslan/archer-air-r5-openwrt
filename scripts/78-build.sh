#!/bin/bash
# Build OpenWrt for the Archer Air R5 v1 (WSL-native tree ~/openwrt, branch r5-port)
cd ~/openwrt
cat > .config <<'CFG'
CONFIG_TARGET_qualcommax=y
CONFIG_TARGET_qualcommax_ipq50xx=y
CONFIG_TARGET_qualcommax_ipq50xx_DEVICE_tplink_archer-air-r5-v1=y
CONFIG_PACKAGE_luci=y
CFG
make defconfig >/dev/null
grep -E "DEVICE_tplink_archer-air-r5|PACKAGE_ipq-wifi-tplink_archer-air|PACKAGE_kmod-dsa-rtl8365mb=|PACKAGE_luci=" .config
# WSL: keep Windows paths (with spaces) out of PATH for the OpenWrt build
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
make -j16 download > ~/r5work/build-download.log 2>&1 || { echo DOWNLOAD_FAIL; tail -20 ~/r5work/build-download.log; exit 1; }
make -j16 > ~/r5work/build.log 2>&1 || { echo BUILD_FAIL_RETRY_V; make -j1 V=s >> ~/r5work/build-v.log 2>&1; echo BUILD_FAIL; tail -40 ~/r5work/build-v.log; exit 1; }
echo BUILD_OK
ls -la bin/targets/qualcommax/ipq50xx/ | grep -i air-r5
