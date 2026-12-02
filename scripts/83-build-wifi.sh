#!/bin/bash
# Build #2: same port with Wi-Fi enabled (q6v5_wcss, wifi, wifi1 -> okay)
set -e
cd ~/openwrt
D=target/linux/qualcommax/dts/ipq5018-archer-air-r5-v1.dts
dtc -I dtb -O dts ~/r5work/verify/r5.dtb 2>/dev/null | grep -B2 -A3 "wifi@c000000\|remoteproc@" | grep -E "status|@" | head -6
python3 -I - "$D" <<'PY'
import sys,re
p=sys.argv[1]; s=open(p).read()
n=0
for node in ("&q6v5_wcss {", "&wifi {", "&wifi1 {"):
    i=s.index(node); j=s.index('status = "disabled";', i)
    assert j - i < 80, node
    s=s[:j]+'status = "okay";'+s[j+len('status = "disabled";'):]; n+=1
s=s.replace(" * Like MR80X v2 / RAX3000Q in OpenWrt main, Wi-Fi starts DISABLED on this\n * 256 MiB board to avoid OOM during the first boots. Enable q6v5_wcss, wifi\n * and wifi1 (status = \"okay\") for Wi-Fi testing.\n",
            " * Wi-Fi ENABLED (test build #2). OpenWrt main keeps Wi-Fi disabled on other\n * 256 MiB IPQ5018 boards (OOM); watch free memory.\n")
open(p,"w").write(s); print("enabled", n)
PY
git -c user.name=r5-port -c user.email=r5-port@localhost commit -q -am "ipq50xx: archer-air-r5-v1: enable Wi-Fi (test)"
git format-patch -1 -o /mnt/d/archer-r5-openwrt/port/ >/dev/null
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
make -j16 target/linux/install > ~/r5work/build2.log 2>&1 && echo BUILD2_OK || { echo BUILD2_FAIL; tail -30 ~/r5work/build2.log; exit 1; }
O=bin/targets/qualcommax/ipq50xx; ls -la --time-style=+%H:%M $O | grep air-r5
