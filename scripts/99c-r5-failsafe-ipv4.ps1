# R5 in OpenWrt failsafe (192.168.1.1, no password). Needs 192.168.1.10/24 on the PC's Ethernet.
# Mounts overlay, removes the ath11k frame_mode option, reboots.
$o = @('-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=4','-o','PubkeyAuthentication=no','-b','192.168.1.10')
$log = 'D:\archer-r5-openwrt\notes\r5-framemode2-recovery.log'
function L($s) { $l = "[{0}] {1}" -f (Get-Date -Format HH:mm:ss), $s; $l | Add-Content $log; $l }
$fix = 'mount_root >/dev/null 2>&1; grep " /overlay " /proc/mounts | head -1; echo "before: $(grep -c "options ath11k" /etc/modules.conf)"; ' +
       'sed -i "/^options ath11k /d" /etc/modules.conf; sync; echo "after: $(grep -c "options ath11k" /etc/modules.conf)"; echo REVERTED; (sleep 2; reboot -f) >/dev/null 2>&1 &'
L "waiting for 192.168.1.10 on Ethernet and R5 failsafe at 192.168.1.1"
$start = Get-Date
while (((Get-Date) - $start).TotalSeconds -lt 1200) {
  if (Get-NetIPAddress -InterfaceAlias Ethernet -IPAddress 192.168.1.10 -ErrorAction SilentlyContinue) {
    $out = ssh @o root@192.168.1.1 $fix 2>&1
    if ($out -match 'REVERTED') { L ("DONE: " + (($out | Where-Object { $_ -notmatch 'Permanently added' }) -join ' | ')); exit 0 }
    elseif ($out) { L ("ssh: " + ($out | Select-Object -Last 1)) ; Start-Sleep 3 }
  }
  Start-Sleep 2
}
L "timeout"; exit 1
