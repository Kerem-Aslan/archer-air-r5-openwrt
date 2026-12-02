# After flashing build5: wait for SSH, sample memory every 5 s for ~3 min.
# If MemAvailable < 20 MB twice in a row -> set tp_boot_idx 0 (build1) and reboot.
# Log -> notes\r5-build5-watch.log
$r = 'fe80::R5-LINK-LOCAL%8'
$log = 'D:\archer-r5-openwrt\notes\r5-build5-watch.log'
$o = @('-6','-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=4')
function R($cmd) { ssh @o "root@$r" $cmd 2>$null }
function W($s) { $l = "[{0}] {1}" -f (Get-Date -Format HH:mm:ss), $s; $l | Add-Content $log; $l }
Remove-Item $log -ErrorAction SilentlyContinue
$start = Get-Date; $up = $false
while (((Get-Date) - $start).TotalSeconds -lt 300) {
    $u = R 'cat /proc/uptime'
    if ($u) { $up = $true; break }
    Start-Sleep 3
}
if (-not $up) { W "R5 did not answer SSH within 300 s"; exit 2 }
W ("R5 up, slot: " + (R 'grep -o ubi.mtd=rootfs[_1]* /proc/cmdline'))
$low = 0
for ($i = 0; $i -lt 36; $i++) {
    $m = R 'grep -E ^MemAvailable /proc/meminfo; cat /proc/uptime; iw dev | grep -c Interface'
    if (-not $m) { W "no answer (sample $i)"; $low++ } else {
        $avail = [int](($m[0] -split '\s+')[1]) / 1024
        W ("uptime {0}s  MemAvailable {1:N1} MB  wifi-ifaces {2}" -f (($m[1] -split ' ')[0]), $avail, $m[2])
        if ($avail -lt 20) { $low++ } else { $low = 0 }
    }
    if ($low -ge 2) {
        W "LOW MEMORY -> saving dmesg, switching to build1 (tp_boot_idx 0) and rebooting"
        R 'dmesg | tail -80; free' | Add-Content $log
        R 'fw_setenv tp_boot_idx 0 && sync && (sleep 1; reboot -f) >/dev/null 2>&1 &' | Out-Null
        exit 1
    }
    Start-Sleep 5
}
W "stable for 3 minutes"
R 'free; iw dev; dmesg | grep -iE ath11k | tail -25' | Add-Content $log
exit 0
