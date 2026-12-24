#!/bin/sh
# Test the R5 boot guard (preinit hook and /etc/init.d/r5-bootok) against
# U-Boot environment images in files: healthy, bad CRC, erased (0xFF), unreadable.
# Nothing here opens an MTD device.
#
# usage: test-boot-guard.sh <fw_printenv> [guard] [bootok]
#   fw_printenv: U-Boot's own tool (tools/env/fw_printenv) built for this host
#     from the version OpenWrt packages. Debian's libubootenv is a different
#     program and does not behave the same.
# TEST_SH="busybox ash" runs the scripts in BusyBox ash instead of sh.

here=$(cd "$(dirname "$0")" && pwd)
tool=$(readlink -f "$1")
guard=${2:-$here/../port/clean/05_tplink_r5_boot_guard}
bootok=${3:-$here/../port/clean/r5-bootok}
TEST_SH=${TEST_SH:-sh}

[ "$(id -u)" != 0 ] || { echo "run as a normal user (root can read a mode 000 file)" >&2; exit 2; }
[ -x "$tool" ] || { echo "usage: $0 <fw_printenv> [guard] [bootok]" >&2; exit 2; }

T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
mkdir "$T/bin" "$T/dev" "$T/tmp"
ln -s "$tool" "$T/bin/fw_printenv"
ln -s "$tool" "$T/bin/fw_setenv"
env=$T/dev/mtd7
echo 'mtd7: 00080000 00020000 "0:APPSBLENV"' > "$T/mtd"
echo "$env 0x0 0x40000 0x20000" > "$T/fw_env.config"

# Only the paths are redirected; the logic is the shipped one. The environment
# is a plain file here, so the character device test becomes a file test.
sed -e "s,/proc/mtd,$T/mtd,g" -e "s,/dev/kmsg,$T/kmsg,g" -e "s,/dev/\$mtd,$T/dev/\$mtd,g" \
	-e "s,/tmp/r5,$T/tmp/r5,g" -e 's,\[ -c ,[ -f ,g' "$guard" > "$T/guard"
cp "$bootok" "$T/bootok"

cat > "$T/run-guard" <<EOF
PATH=$T/bin:\$PATH
board_name() { echo tplink,archer-air-r5-v1; }
boot_hook_add() { :; }
sync() { :; }
reboot() { echo reboot >> $T/reboot; }
. $T/guard
r5_boot_guard
EOF

# r5-bootok uses the default /etc/fw_env.config; point it at the file.
cat > "$T/run-bootok" <<EOF
PATH=$T/bin:\$PATH
board_name() { echo tplink,archer-air-r5-v1; }
sleep() { :; }
logger() { shift 2; echo "\$*" >> $T/log; }
ip() { echo "default via 192.0.2.1 dev br-lan"; }
fw_printenv() { command fw_printenv -c $T/fw_env.config "\$@"; }
fw_setenv() { command fw_setenv -c $T/fw_env.config "\$@"; }
. $T/bootok
boot
wait
EOF

make_env() { # <r5_bootcount or ""> <tp_boot_idx>
	{
		echo "bootcmd=bootipq"
		echo "machid=8040002"
		echo "tp_boot_idx=$2"
		[ -z "$1" ] || echo "r5_bootcount=$1"
	} > "$T/env.txt"
	mkenvimage -s 0x40000 -o "$env" "$T/env.txt" || exit 2
}

flip_byte() { # in the unused tail: every variable is still there, the CRC is not
	printf 'X' | dd of="$env" bs=1 seek=200000 conv=notrunc 2>/dev/null
}

erase_env() {
	head -c 262144 /dev/zero | tr '\000' '\377' > "$env"
}

run() { # <guard|bootok> [mode of the environment file during the run]
	rm -f "$T/reboot" "$T/log" "$T/kmsg"
	cp "$env" "$T/before"
	[ -z "$2" ] || chmod "$2" "$env"
	timeout 20 $TEST_SH "$T/run-$1" > "$T/out" 2>&1 || echo "note: $1 exited with $?"
	chmod 644 "$env"
}

get() { "$T/bin/fw_printenv" -c "$T/fw_env.config" -n "$1" 2>&1; }

fail=0
ok() { # <name> <test expression...>
	name=$1; shift
	if "$@"; then echo "ok    $name"; else echo "FAIL  $name"; fail=$((fail + 1)); fi
}
same() { cmp -s "$T/before" "$env"; }
untouched() { # <name>
	if same; then echo "ok    $1: environment byte-identical"; return; fi
	echo "FAIL  $1: environment rewritten, bootcmd is now '$(get bootcmd | cut -c1-60)'"
	fail=$((fail + 1))
}

# healthy environment: the guard still does its job
make_env "" 0; run guard
ok "guard, healthy, no counter: counts 1"        [ "$(get r5_bootcount)" = 1 ]
ok "guard, healthy: bootcmd kept"                [ "$(get bootcmd)" = bootipq ]
ok "guard, healthy: no reboot"                   [ ! -e "$T/reboot" ]
make_env 3 0; run guard
ok "guard, healthy, 3 unfinished: slot 0 -> 1"   [ "$(get tp_boot_idx)" = 1 ]
ok "guard, healthy, 3 unfinished: counter 0"     [ "$(get r5_bootcount)" = 0 ]
ok "guard, healthy, 3 unfinished: reboots"       [ -e "$T/reboot" ]
make_env 3 1; run guard
ok "guard, healthy, 3 unfinished: slot 1 -> 0"   [ "$(get tp_boot_idx)" = 0 ]
make_env 2 0; run bootok
ok "bootok, healthy: counter reset"              [ "$(get r5_bootcount)" = 0 ]
ok "bootok, healthy: bootcmd kept"               [ "$(get bootcmd)" = bootipq ]
ok "bootok, healthy: logs the good boot"         grep -q "marked good" "$T/log"
make_env 0 0; run bootok
untouched "bootok, healthy, counter already 0"

# broken environment: nobody may write
for s in guard bootok; do
	make_env 2 0; flip_byte; run $s
	untouched "$s, bad CRC"
	make_env 3 0; flip_byte; run $s
	untouched "$s, bad CRC, 3 unfinished"
	ok "$s, bad CRC, 3 unfinished: no reboot"    [ ! -e "$T/reboot" ]
	erase_env; run $s
	untouched "$s, erased (0xFF)"
	make_env 2 0; run $s 000
	untouched "$s, unreadable"
	ok "$s, unreadable: does not claim success"  sh -c "! grep -qs 'marked good\|boot count' $T/log $T/kmsg"
	make_env 2 0; flip_byte; run $s
	ok "$s, bad CRC: says why it did nothing"    grep -qs "Bad CRC" "$T/kmsg" "$T/log"
	ok "$s, bad CRC: does not claim success"     sh -c "! grep -qs 'marked good' $T/log"
done

echo
[ $fail -eq 0 ] && echo "all passed ($TEST_SH)" || echo "$fail failed ($TEST_SH)"
[ $fail -eq 0 ]
