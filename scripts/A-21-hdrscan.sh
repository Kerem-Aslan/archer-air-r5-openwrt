#!/bin/bash
# A-21: run header scan over all encrypted/decrypted R5 images (read-only)
find /mnt/d/archer-r5-openwrt/encrypted -iname '*.bin' -print0 | xargs -0 python3 -I /mnt/d/archer-r5-openwrt/scripts/A-21-hdrscan.py
python3 -I /mnt/d/archer-r5-openwrt/scripts/A-21-hdrscan.py ~/r5work/decrypted/*.dec
