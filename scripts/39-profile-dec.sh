#!/bin/bash
ls ~/r5work/B-work/dec/ ~/r5work/B-work/dec116/ 2>/dev/null
P=$(ls ~/r5work/B-work/dec/*profile* 2>/dev/null | head -1); echo "== $P"
grep -iE "gmac|switch|port|eth|phy|wan|lan|rtl|8367|8221|led|usb|button|wps|ssh|tddp|telnet|mem|wifi|band|radio|ifname" "$P" | head -80
