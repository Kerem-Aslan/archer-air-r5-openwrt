#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
grep -rIl -i "air_r5" . 2>/dev/null | grep -v "^./www" | head -20
echo "### binaries mentioning board_air_r5"; grep -rl -a "board_air_r5\|BOARD_AIR_R5" usr sbin bin lib 2>/dev/null | head
for f in $(grep -rIl -i "air_r5" etc lib usr/lib 2>/dev/null | grep -iE "led|gpio|button|board|switch" | head -5); do echo "##### $f"; head -80 $f; done
