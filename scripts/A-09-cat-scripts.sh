#!/bin/bash
# A-09: print upgrade-related shell/lua scripts from the clean v1.2.2 rootfs
R=~/r5work/A-work/rootfs122; cd $R
for f in "$@"; do echo "################ $f"; file -b $f | head -1; cat $f; echo; done
