#!/bin/bash
R=~/r5work/extracted/v1.2.2/rootfs-ubifs; cd $R
echo "### lib/switch"; ls lib/switch; grep -nE "eth[0-9]|wan|lan|port|ssdk_sh|phy" lib/switch/core.sh | head -40
echo "### iplatform.config switch/eth/led/gpio/model"; grep -iE "ETH|SWITCH|PHY|LED|GPIO|BUTTON|WPS|RESET|PORT|NAND|FLASH|MODEL|PRODUCT|RAM|MEM|DUAL|BOOT|TELNET|DROPBEAR|SSH" etc/iplatform.config | grep -v "is not set" | head -70
