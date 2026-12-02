#!/bin/bash
# Dry run of the CI patch step: apply patches/ onto the CURRENT upstream heads in throwaway worktrees.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
set -e
D=/mnt/d/archer-r5-openwrt
grep -c "GIT binary patch" $D/patches/openwrt-main/0001-*.patch $D/patches/openwrt-nss-edma/0001-*.patch
cd ~/openwrt
git fetch -q origin main; git fetch -q nss c3po-tag-8021q
for fl in main nss; do
	if [ $fl = main ]; then ref=origin/main; P=$D/patches/openwrt-main; else ref=nss/c3po-tag-8021q; P=$D/patches/openwrt-nss-edma; fi
	W=/tmp/amtest-$fl; git worktree remove --force $W 2>/dev/null || true
	git worktree add -q --detach $W $ref
	cd $W; git config user.name ci; git config user.email ci@localhost
	echo "== $fl onto $(git log -1 --format='%h %cs')"
	for p in $P/*.patch; do
		if [[ "$p" == *QCOM_CPR4* ]] && grep -q QCOM_CPR4 target/linux/qualcommax/ipq50xx/config-default; then echo "skip $(basename $p)"; continue; fi
		git am -q -3 "$p" && echo "ok   $(basename $p)" || { echo "FAIL $(basename $p)"; git am --abort; break; }
	done
	cd ~/openwrt; git worktree remove --force $W
done
