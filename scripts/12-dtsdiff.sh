#!/bin/bash
W=~/r5work/extracted
grep -E "Default Configuration" $W/v1.1.6/fit-list.txt $W/v1.2.2/fit-list.txt
cd $W/v1.2.2/dts
echo "### diff mp03.3 vs mp03.3-c3"; diff fdt@mp03.3.dts fdt@mp03.3-c3.dts | grep -vE "phandle|^[0-9,c]+$|^---" | head -60
echo "### diff mp03.3-c3 (1.2.2) vs mp03.3-c3 (1.1.6)"; diff $W/v1.1.6/dts/fdt@mp03.3-c3.dts fdt@mp03.3-c3.dts | grep -vE "phandle|^[0-9,c]+$|^---" | head -40
