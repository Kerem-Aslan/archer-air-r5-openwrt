#!/bin/bash
# Live progress of the NSS build (build7). Ctrl+C to stop watching (the build keeps running).
L=/home/kerem/r5work/build7.log
D=/home/kerem/r5work/build7-driver.log
K=/home/kerem/openwrt-nss/build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx
S=/home/kerem/openwrt-nss/staging_dir/target-aarch64_cortex-a53_musl/pkginfo
while true; do
	stage=$(grep -oE 'make\[[23]\] .*' "$L" 2>/dev/null | tail -1)
	pk=$(ls "$S" 2>/dev/null | wc -l)
	kern=$(ls $K/linux-*/vmlinux >/dev/null 2>&1 && echo "bitti" || echo "derleniyor/bekliyor")
	printf '%s | kernel: %s | paket: %s/~650 | %s\n' "$(date +%T)" "$kern" "$pk" "$stage"
	if grep -qE 'build done|BUILD FAILED' "$D" 2>/dev/null; then
		grep -E 'build done|BUILD FAILED' "$D"; break
	fi
	sleep 20
done
