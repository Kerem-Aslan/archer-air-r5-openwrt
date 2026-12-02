#!/bin/bash
cd ~/openwrt; nproc; free -g | head -2; df -h ~ | tail -1
grep -n -iE "archer-ax55|mr80x|PKG_SOURCE|PKG_MIRROR|define generate-ipq-wifi-package|board-\$|\.ipq5018|qcn6122" package/firmware/ipq-wifi/Makefile | head -30
ls package/firmware/ipq-wifi/ | head; ls package/firmware/ipq-wifi/src 2>/dev/null | grep -iE "ax55|mr80x" 
