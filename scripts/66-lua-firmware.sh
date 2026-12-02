#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
ls usr/lib/lua/luci/controller/admin/ | grep -iE "firm|upgr|system"; ls usr/lib/lua/luci/model/ | grep -iE "fmup|firm"
for f in usr/lib/lua/luci/controller/admin/firmware.lua usr/lib/lua/luci/model/fmup.lua; do echo "== $f"; strings -a $f | grep -vE "^.{0,2}$" | head -80 | tr '\n' '|'; echo; done
