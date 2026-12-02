#!/bin/bash
# Builds (does NOT flash) the Step-1 and Step-2 test images and validates them offline.
set -e
export PATH="$HOME/.local/bin:$PATH"
S=/mnt/d/archer-r5-openwrt/scripts; W=~/r5work/images; rm -rf $W; mkdir -p $W; cd $W
pad() { python3 -I -c "import sys;d=open(sys.argv[1],'rb').read();n=(-len(d))%0x20000;open(sys.argv[2],'wb').write(d+b'\xff'*n)" "$1" "$2"; }
cut_rec() { python3 -I -c "import sys,struct;d=open(sys.argv[1],'rb').read();n=sys.argv[2].encode()
o=0
while True:
  p=0x1014+o;nm=d[p:p+32].split(b'\0')[0];b,nx,s=struct.unpack('>III',d[p+32:p+44])
  if nm==n: open(sys.argv[3],'wb').write(d[0x1014+b:0x1014+b+s]);break
  o=nx" "$1" "$2" "$3"; }

### Step 1: stock 1.2.2 payload, only the container changes (fw-type Proud + salted MD5)
D122=~/r5work/decrypted/r5-v1.2.2.dec
pad <(tail -c +$((0x125b+1)) $D122) ubi-122.img
cut_rec $D122 support-list sl-122.bin; cut_rec $D122 soft-version sv-122.bin
python3 -I $S/r5fwup.py build --ubi ubi-122.img --support-bin sl-122.bin --softver-bin sv-122.bin --fw-type Proud -o step1-r5-stock122-proud.bin
# cross-check: OpenWrt's mercusys-fwup.py must produce the identical bytes
python3 -I ~/openwrt/scripts/mercusys-fwup.py ubi-122.img -o xcheck.bin --fw-type Proud \
   --support "$(python3 -I -c "import sys;print(open('sl-122.bin','rb').read().decode().replace(chr(10),'\\n'),end='')")" \
   --soft-ver "$(python3 -I -c "print(open('sv-122.bin','rb').read().decode().split('soft_ver:',1)[1].rstrip(chr(10)).replace(chr(10),'\\n'),end='')")" >/dev/null 2>&1 || true
cmp step1-r5-stock122-proud.bin xcheck.bin && echo "XCHECK: identical to mercusys-fwup.py" || echo "XCHECK: differs (soft-version text formatting) - see sizes: $(stat -c%s step1-r5-stock122-proud.bin) vs $(stat -c%s xcheck.bin 2>/dev/null)"

### Step 2: stock 1.1.6 + telnetd (root shell on LAN), squashfs-xz as 1.1.6 uses natively
D116=~/r5work/decrypted/r5-v1.1.6.dec
mkdir -p s2 && cd s2
pad <(tail -c +$((0x1218+1)) $D116) ubi-116.img
ubireader_extract_images -o vols ubi-116.img >/dev/null
cp vols/*/*kernel.ubifs kernel.itb
unsquashfs -q -no-xattrs -d root vols/*/*ubi_rootfs.ubifs >/dev/null 2>&1 || true
python3 -I - root/etc/rc.local <<'PY'
import sys; p=sys.argv[1]; s=open(p).read()
add = "# r5-step2: root shell on LAN for analysis (remove by flashing official firmware)\n/usr/sbin/telnetd -l /bin/sh &\n"
assert "exit 0" in s and "telnetd -l" not in s
i = s.rfind("exit 0"); open(p,"w").write(s[:i] + add + s[i:]); print("rc.local patched")
PY
mksquashfs root rootfs.sqsh -comp xz -b 256K -noappend -all-root -no-xattrs >/dev/null
cat > ubinize.cfg <<'CFG'
[kernel]
mode=ubi
image=kernel.itb
vol_id=0
vol_type=static
vol_name=kernel
[ubi_rootfs]
mode=ubi
image=rootfs.sqsh
vol_id=1
vol_type=dynamic
vol_name=ubi_rootfs
CFG
ubinize -m 2048 -p 128KiB -s 2048 -O 2048 -o ubi-116-telnet.img ubinize.cfg
cd ..; cut_rec $D116 support-list sl-116.bin; cut_rec $D116 soft-version sv-116.bin
python3 -I $S/r5fwup.py build --ubi s2/ubi-116-telnet.img --support-bin sl-116.bin --softver-bin sv-116.bin --fw-type Proud -o step2-r5-stock116-telnet.bin

### Validate both
for f in step1-r5-stock122-proud.bin step2-r5-stock116-telnet.bin; do python3 -I $S/r5fwup.py validate $f --extract-ubi $f.ubi || true; ubireader_display_info $f.ubi 2>/dev/null | grep -E "Volume Name|vol_type" | tr -s ' \t' ' ' | tr '\n' ' '; echo; done
sha256sum step*.bin
mkdir -p /mnt/d/archer-r5-openwrt/images && cp -f step1-r5-stock122-proud.bin step2-r5-stock116-telnet.bin /mnt/d/archer-r5-openwrt/images/
