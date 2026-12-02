#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
cat usr/lib/switch_led/switch_led.sh | grep -vE "^\s*#|^\s*$" | head -60
echo "### strings switch_led"; strings -a usr/bin/switch_led | grep -iE "port|phy|eth|wan|lan|ssdk|proc|rtl|gpio|led|link|speed" | head -50
