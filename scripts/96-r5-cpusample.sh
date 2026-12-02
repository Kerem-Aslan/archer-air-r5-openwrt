#!/bin/sh
# Per-CPU busy% and softirq% once per second for N seconds (default 25). Runs ON the R5.
N=${1:-25}
read_stat() { grep -E '^cpu[0-9]' /proc/stat; }
prev=$(read_stat)
i=0
while [ $i -lt $N ]; do
  sleep 1
  cur=$(read_stat)
  line=""
  for c in cpu0 cpu1; do
    set -- $(echo "$prev" | grep "^$c ")
    pu=$2 pn=$3 ps=$4 pi=$5 pw=$6 pq=$7 psq=$8
    set -- $(echo "$cur" | grep "^$c ")
    u=$2 n=$3 s=$4 id=$5 w=$6 q=$7 sq=$8
    tot=$(( (u+n+s+id+w+q+sq) - (pu+pn+ps+pi+pw+pq+psq) ))
    [ $tot -eq 0 ] && tot=1
    busy=$(( 100 - 100*(id-pi)/tot ))
    soft=$(( 100*(sq-psq)/tot ))
    line="$line $c busy=${busy}% sirq=${soft}% |"
  done
  rx=0; for f in /sys/class/net/phy*/statistics/tx_bytes; do rx=$((rx + $(cat $f))); done
  echo "$(date +%T)$line wifi_tx_bytes_all=$rx"
  prev=$cur
  i=$((i+1))
done
