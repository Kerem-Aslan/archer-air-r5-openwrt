#!/bin/bash
# A-13: ELF headers/segments of nvrammanager (v1.2.2)
B=${1:-$HOME/r5work/A-work/rootfs122/usr/bin/nvrammanager}
readelf -hlS $B | grep -vE '^\s*$' | head -80
readelf --dyn-syms $B | grep -v UND | head
