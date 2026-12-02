#!/bin/bash
E=$(find /mnt/d/archer-r5-openwrt/encrypted/v1.2.2 -iname '*.bin' | head -1)
python3 -I /mnt/d/archer-r5-openwrt/scripts/A-22-md5hunt.py "$E" ~/r5work/decrypted/r5-v1.2.2.dec
E=$(find /mnt/d/archer-r5-openwrt/encrypted/v1.1.6 -iname '*.bin' | head -1)
python3 -I /mnt/d/archer-r5-openwrt/scripts/A-22-md5hunt.py "$E" ~/r5work/decrypted/r5-v1.1.6.dec
