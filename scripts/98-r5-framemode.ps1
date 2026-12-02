# Try ath11k frame_mode=2 (Ethernet/802.3 offload). Reboot, verify Wi-Fi; auto-revert if Wi-Fi does not come up.
param([int]$Mode = 2)
$r = 'fe80::R5-LINK-LOCAL%8'
$o = @('-6','-i',"$env:USERPROFILE\.ssh\id_ed25519_r5",'-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=4')
$log = "D:\archer-r5-openwrt\notes\r5-framemode$Mode.log"
function Invoke-R5($cmd) { ssh @o "root@$r" $cmd 2>$null }
function W($s) { $l = "[{0}] {1}" -f (Get-Date -Format HH:mm:ss), $s; $l | Add-Content $log; $l }
function WaitUp($sec) { $t = Get-Date; while (((Get-Date) - $t).TotalSeconds -lt $sec) { $u = Invoke-R5 'cut -d. -f1 /proc/uptime'; if ($u -and [int]$u -lt 400) { return $true }; Start-Sleep 3 }; return $false }
function WaitWifi($sec) { $t = Get-Date; while (((Get-Date) - $t).TotalSeconds -lt $sec) { $n = Invoke-R5 'iw dev | grep -c "channel 36"'; if ([int]("0$n") -ge 1) { return $true }; Start-Sleep 5 }; return $false }
function Reboot() { Invoke-R5 'sync; (sleep 1; reboot) >/dev/null 2>&1 &' | Out-Null; Start-Sleep 25 }
Remove-Item $log -ErrorAction SilentlyContinue
W ("before: frame_mode=" + (Invoke-R5 'cat /sys/module/ath11k/parameters/frame_mode'))
Invoke-R5 "sed -i '/^options ath11k /d' /etc/modules.conf; echo 'options ath11k frame_mode=$Mode' >> /etc/modules.conf; cat /etc/modules.conf | tail -1" | ForEach-Object { W "modules.conf: $_" }
Reboot
if (-not (WaitUp 300)) { W "R5 did not come back on SSH in 300 s"; exit 3 }
W ("up; frame_mode=" + (Invoke-R5 'cat /sys/module/ath11k/parameters/frame_mode'))
if (WaitWifi 240) {
  W "5 GHz up"
  Invoke-R5 'iw dev | grep -E "Interface|channel"; grep MemAvailable /proc/meminfo; dmesg | grep -iE "ath11k.*(err|fail|warn)" | tail -10' | ForEach-Object { W $_ }
  exit 0
}
W "Wi-Fi NOT up after 240 s -> dmesg, revert, reboot"
Invoke-R5 'dmesg | grep -iE "ath11k|wcss" | tail -40' | ForEach-Object { W $_ }
Invoke-R5 "sed -i '/^options ath11k /d' /etc/modules.conf" | Out-Null
Reboot
if ((WaitUp 300) -and (WaitWifi 240)) { W "reverted, Wi-Fi back (frame_mode=$(Invoke-R5 'cat /sys/module/ath11k/parameters/frame_mode'))"; exit 1 }
W "revert: R5 or Wi-Fi not back yet"; exit 2
