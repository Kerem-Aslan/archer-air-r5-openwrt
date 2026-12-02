#!/bin/bash
# A-10: list Lua model/controller files related to upgrade; dump their strings (Lua 5.1 bytecode)
R=${R:-~/r5work/A-work/rootfs122}; cd $R
ls -la usr/lib/lua/luci/model/ | grep -iE "fmup|upgrade|firm|nvram|cloud|slp" 
for f in usr/lib/lua/luci/model/fmup.lua usr/lib/lua/luci/controller/admin/firmware.lua usr/lib/lua/luci/controller/upgrade.lua; do
  echo "######## $f"; head -c 12 $f | xxd; strings -n 3 $f | grep -vE '^\s*$' | awk 'length<200' 
done
