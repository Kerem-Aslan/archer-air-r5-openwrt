#!/bin/bash
# A-17: dump .data structures of nvrammanager: fw-type table @0x468b4, md5 salt @0x468d0, keys
B=${B:-$HOME/r5work/A-work/rootfs122/usr/bin/nvrammanager}
off() { echo $(( $1 - 0x20000 )); }   # .data: vaddr 0x46798 <-> file off 0x26798
echo "### fw-type table @0x468b4 (name*, flag, handler*) x N"; xxd -s $(off 0x468a0) -l 0x40 $B
echo "### 0x468d0 salt + key strings"; xxd -s $(off 0x468d0) -l 0x20 $B
dd if=$B bs=1 skip=$(off 0x468e0) count=300 status=none | tr -d '\0'; echo
dd if=$B bs=1 skip=$(off 0x469ac) count=400 status=none | tr -d '\0'; echo
echo "### .data 0x46798.. full"; xxd -s 0x26798 -l 0x588 $B | head -100
