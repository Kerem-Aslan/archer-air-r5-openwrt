# Find the R5 on the Ethernet link (normal boot OR OpenWrt failsafe) via IPv6 link-local,
# remove the ath11k frame_mode option and reboot. No admin rights needed.
$if = 8
$o = @('-6','-i',"$env:USERPROFILE\.ssh\id_ed25519_r5",'-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=3')
$log = 'D:\archer-r5-openwrt\notes\r5-framemode2-recovery.log'
function L($s) { $l = "[{0}] {1}" -f (Get-Date -Format HH:mm:ss), $s; $l | Add-Content $log; $l }
$fix = 'if grep -q failsafe /proc/cmdline 2>/dev/null || [ -e /tmp/.failsafe ] || ! grep -q " /overlay " /proc/mounts; then mount_root >/dev/null 2>&1; fi; ' +
       'sed -i "/^options ath11k /d" /etc/modules.conf; sync; echo REVERTED; grep -c "options ath11k" /etc/modules.conf; cut -d. -f1 /proc/uptime; (sleep 2; reboot -f) >/dev/null 2>&1 &'
L "watching (normal boot or failsafe)"
$start = Get-Date; $tried = @{}
while (((Get-Date) - $start).TotalSeconds -lt 900) {
  ping -6 -n 1 -w 300 "ff02::1%$if" | Out-Null
  $cands = @('fe80::R5-LINK-LOCAL') + (Get-NetNeighbor -InterfaceIndex $if -AddressFamily IPv6 -ErrorAction SilentlyContinue |
           Where-Object { $_.LinkLayerAddress -like 'XX-XX-XX*' -and $_.State -ne 'Unreachable' -and $_.State -ne 'Incomplete' } | ForEach-Object IPAddress)
  foreach ($a in ($cands | Select-Object -Unique)) {
    if ((ping -6 -n 1 -w 400 "$a%$if") -match 'Reply from') {
      if (-not $tried[$a]) { L "R5 answers at $a"; $tried[$a] = 1 }
      foreach ($k in @($o, ($o + @('-o','PubkeyAuthentication=no','-o','PasswordAuthentication=no','-o','KbdInteractiveAuthentication=no')))) {
        $out = ssh @k "root@$a%$if" $fix 2>&1
        if ($out -match 'REVERTED') { L ("DONE: " + ($out -join ' | ')); exit 0 }
      }
    }
  }
  Start-Sleep -Milliseconds 500
}
L "timeout 900 s"; exit 1
