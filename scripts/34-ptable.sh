#!/bin/bash
P=~/r5work/extracted/v1.2.2/rootfs-ubifs/etc/partition_config
tr -d '\0' < $P/partition-table | tr '\t' ' ' | sed 's/  */ /g'
