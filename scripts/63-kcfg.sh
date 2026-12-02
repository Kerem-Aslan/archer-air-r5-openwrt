#!/bin/bash
cd ~/r5work/gpl/GPL_air_r5
K=Iplatform/build/product_configs/air_r5/kernel-generic.config
grep -E "UBIFS|SQUASHFS|CONFIG_MTD_UBI_BLOCK|OVERLAY|CRYPTO_(LZO|DEFLATE|XZ|ZSTD)" $K | head -30
grep -E "^CONFIG_.*(ROOTFS|UBIFS|SQUASH)" Iplatform/build/product_configs/air_r5/basic.config | head
