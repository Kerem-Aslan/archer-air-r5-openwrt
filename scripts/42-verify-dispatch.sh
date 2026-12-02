#!/bin/bash
N=~/r5work/extracted/v1.2.2/rootfs-ubifs/usr/bin/nvrammanager
echo "### fw-type table @ .data 0x468b4 (file 0x268b4)"; xxd -s 0x268b4 -l 0x1c $N
echo "### string @0x35324:"; xxd -s 0x25324 -l 8 $N
arm-linux-gnueabi-objdump -d --start-address=0x1f800 --stop-address=0x1f9b0 $N | grep -vE "^\s*$" | sed -n '1,200p' | grep -E "bl|cmp|mov|ldr r3|str|b[a-z]* " | head -70
