#!/bin/bash
for v in 1.2.2 1.1.6; do echo "===== v$v"; python3 -I /mnt/d/archer-r5-openwrt/scripts/A-25-fwup-ptn.py ~/r5work/decrypted/r5-v$v.dec; done
