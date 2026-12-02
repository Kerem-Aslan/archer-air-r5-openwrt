#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs
cd $R
for f in $(grep -rl -a -E "fw-type|nvrammanager|upd_fm|firmware.bin" usr/lib/lua www 2>/dev/null | head -12); do echo "== $f"; strings -a $f | grep -iE "fw-type|cloud|nvrammanager|firmware\.bin|size|\.bin|ext|suffix|upd_fm|check" | sort -u | head -15; done
