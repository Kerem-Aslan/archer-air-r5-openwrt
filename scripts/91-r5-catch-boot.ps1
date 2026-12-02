# Wait for the R5 (build4) to answer SSH right after a power cycle; grab diagnostics,
# switch U-Boot back to slot 0 (build1, Wi-Fi off) and reboot. Output -> notes\r5-build4-boot.log
$r = 'fe80::R5-LINK-LOCAL%8'
$log = 'D:\archer-r5-openwrt\notes\r5-build4-boot.log'
$o = @('-6','-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=3','-o','ServerAliveInterval=3','-o','ServerAliveCountMax=3')
$remote = 'echo "=== $(cat /proc/uptime)"; free; grep -E "MemTotal|MemFree|MemAvailable|Slab|CmaFree" /proc/meminfo; fw_printenv; ' +
          'fw_setenv tp_boot_idx 0 && echo "SET_IDX0_OK"; fw_printenv tp_boot_idx; sync; ' +
          'dmesg | tail -150; echo "=== logread"; logread | tail -80; ' +
          'echo "=== rebooting to slot 0"; (sleep 2; reboot -f) >/dev/null 2>&1 &'
$start = Get-Date
"watching from $(Get-Date -Format HH:mm:ss)"
while (((Get-Date) - $start).TotalSeconds -lt 240) {
    $p = ping -6 -n 1 -w 700 $r | Select-String 'Reply from'
    if ($p) {
        $t = [int]((Get-Date) - $start).TotalSeconds
        "[$t s] R5 answers ping, trying SSH"
        $out = ssh @o "root@$r" $remote 2>&1 | Where-Object { $_ -notmatch 'Permanently added' }
        if ($out -match 'SET_IDX0_OK') {
            $out | Set-Content -Path $log -Encoding UTF8
            "[$t s] DONE: diagnostics saved, tp_boot_idx=0 set, R5 rebooting into build1"
            exit 0
        } elseif ($out) { "[$t s] ssh output without success: " + (($out | Select-Object -First 3) -join ' / ') }
    }
    Start-Sleep -Milliseconds 300
}
"timeout: R5 never answered SSH in 240 s"
exit 1
