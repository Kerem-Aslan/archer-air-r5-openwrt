#!/bin/bash
cd ~/openwrt
grep -n -A12 "define Device/FitImageLzma\|define Device/FitImage$\|define Device/UbiFit" target/linux/qualcommax/image/*.mk target/linux/qualcommax/image/Makefile 2>/dev/null | head -50
grep -n -A6 "^define Build/fit" include/image-commands.mk | head -30
grep -n "config@\|-c \$\|CONFIG\b" scripts/mkits.sh | head -20
which fdtput; ls staging_dir/host/bin 2>/dev/null | head -3
