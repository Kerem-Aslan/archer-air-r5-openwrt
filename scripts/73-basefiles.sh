#!/bin/bash
cd ~/openwrt/target/linux/qualcommax/ipq50xx/base-files
grep -n -B2 -A8 "archer-ax55" etc/board.d/01_leds etc/board.d/02_network | head -60
grep -rn "archer-ax55" . | cut -c1-140
