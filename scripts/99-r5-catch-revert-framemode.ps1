# After a power cycle: catch SSH as early as possible and remove the ath11k frame_mode option
# (so the NEXT boot is safe), then keep watching whether this boot reaches Wi-Fi.
$r = 'fe80::R5-LINK-LOCAL%8'
$o = @('-6','-i',"$env:USERPROFILE\.ssh\id_ed25519_r5",'-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=3')
$log = 'D:\archer-r5-openwrt\notes\r5-framemode2-hang.log'
$start = Get-Date
"watching from $(Get-Date -Format HH:mm:ss)" | Tee-Object $log
while (((Get-Date) - $start).TotalSeconds -lt 480) {
  if ((ping -6 -n 1 -w 600 $r) -match 'Reply from') {
    $out = ssh @o "root@$r" 'sed -i "/^options ath11k /d" /etc/modules.conf; sync; echo REVERTED; cut -d. -f1 /proc/uptime; cat /sys/module/ath11k/parameters/frame_mode 2>/dev/null' 2>$null
    if ($out -match 'REVERTED') {
      $t = [int]((Get-Date) - $start).TotalSeconds
      "[$t s] option removed (next boot = frame_mode 1). uptime=$($out[1]) current frame_mode=$($out[2])" | Tee-Object -Append $log
      Start-Sleep 60
      ssh @o "root@$r" 'uptime; iw dev | grep -E "Interface|channel"; grep MemAvailable /proc/meminfo; dmesg | grep -iE "ath11k|wcss|q6v5|oom|panic|BUG|watchdog" | tail -40' 2>$null | Tee-Object -Append $log
      exit 0
    }
  }
  Start-Sleep -Milliseconds 300
}
"timeout: no SSH in 480 s" | Tee-Object -Append $log; exit 1
