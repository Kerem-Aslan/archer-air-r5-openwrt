#!/bin/bash
# Copy encrypted firmwares into WSL-native workdir (fast FS)
set -e
W=~/r5work; mkdir -p $W/encrypted $W/decrypted $W/extracted
cp -u /mnt/d/archer-r5-openwrt/encrypted/v1.2.2/*.bin $W/encrypted/r5-v1.2.2.bin
cp -u "/mnt/d/archer-r5-openwrt/encrypted/v1.1.6/Archer Air R5(EU)_V1_20240508/"*.bin $W/encrypted/r5-v1.1.6.bin
cp -u /mnt/d/archer-r5-openwrt/encrypted/old/*230308/*.bin $W/encrypted/r5-v1.0.0.bin
sha256sum $W/encrypted/*.bin
