#!/bin/bash
# Create a mac80211 patch that shrinks ath11k DP ring sizes for 256 MiB boards (R5 test build #5)
set -e
B=~/openwrt/build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx/mac80211-regular/backports-7.2
T=$(mktemp -d); mkdir -p $T/a/drivers/net/wireless/ath/ath11k $T/b/drivers/net/wireless/ath/ath11k
F=drivers/net/wireless/ath/ath11k/dp.h
cp $B/$F $T/a/$F; cp $B/$F $T/b/$F
python3 -I - $T/b/$F <<'PY'
import sys,re
p=sys.argv[1]; s=open(p).read()
new = {
 "DP_TX_COMP_RING_SIZE": "8192",
 "DP_REO_DST_RING_SIZE": "1024",
 "DP_REO_STATUS_RING_SIZE": "512",
 "DP_RXDMA_BUF_RING_SIZE": "1024",
 "DP_RXDMA_REFILL_RING_SIZE": "1024",
 "DP_RXDMA_ERR_DST_RING_SIZE": "512",
 "DP_RXDMA_MON_STATUS_RING_SIZE": "256",
 "DP_RXDMA_MONITOR_BUF_RING_SIZE": "512",
 "DP_RXDMA_MONITOR_DST_RING_SIZE": "512",
 "DP_RXDMA_MONITOR_DESC_RING_SIZE": "512",
}
for k,v in new.items():
    s, n = re.subn(r"(#define %s\s+)\d+" % k, r"\g<1>%s" % v, s)
    assert n == 1, k
open(p,"w").write(s); print("dp.h patched:", ", ".join(f"{k}={v}" for k,v in new.items()))
PY
P=~/openwrt/package/kernel/mac80211/patches/ath11k/990-ath11k-r5-256m-lowmem-ring-sizes.patch
{ printf 'From: r5-port\nSubject: [PATCH] ath11k: smaller DP rings for 256 MiB IPQ5018 boards (Archer Air R5 test)\n\nDefault ring sizes allocate ~38 MiB of RX/monitor buffers per radio, which\nexhausts a 256 MiB IPQ5018 + QCN6122 board. Use QSDK-like low-memory sizes.\n---\n'; (cd $T && diff -u a/$F b/$F || true); } > $P
grep -c "^[-+]#define" $P; rm -rf $T
cd ~/openwrt && git add $P && git -c user.name=r5-port -c user.email=r5-port@localhost commit -q -m "mac80211: ath11k: low-memory DP rings (R5 test)" && git format-patch -1 -o /mnt/d/archer-r5-openwrt/port/ >/dev/null && echo committed
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
make -j16 package/kernel/mac80211/{clean,compile} > ~/r5work/build5.log 2>&1 || { echo MAC80211_FAIL; tail -30 ~/r5work/build5.log; exit 1; }
grep -h "define DP_RXDMA_BUF_RING_SIZE\|define DP_TX_COMP_RING_SIZE" $B/$F
make -j16 >> ~/r5work/build5.log 2>&1 && echo BUILD5_OK || { echo BUILD5_FAIL; tail -30 ~/r5work/build5.log; exit 1; }
O=bin/targets/qualcommax/ipq50xx; P5=openwrt-qualcommax-ipq50xx-tplink_archer-air-r5-v1
mkdir -p /mnt/d/archer-r5-openwrt/images/openwrt-build5-lowmem && cp -f $O/$P5-* /mnt/d/archer-r5-openwrt/images/openwrt-build5-lowmem/
sha256sum $O/$P5-squashfs-sysupgrade.bin
