#!/bin/bash
D=~/openwrt/build_dir/target-aarch64_cortex-a53_musl/linux-qualcommax_ipq50xx/mac80211-regular/backports-7.2/drivers/net/wireless/ath/ath11k
grep -nE "define (DP_[A-Z0-9_]+|ATH11K_NUM_POOL_TX_DESC|ATH11K_TX_COMPL_NEXT|ATH11K_NUM_POOL_TX_DESC)\s+[0-9(]" $D/dp.h | grep -iE "size|desc|ring" | head -40
grep -n "ATH11K_NUM_POOL_TX_DESC\|DP_TX_COMP_RING_SIZE" $D/*.c | head -10
ls ~/openwrt/package/kernel/mac80211/patches/ath11k/ | tail -5
