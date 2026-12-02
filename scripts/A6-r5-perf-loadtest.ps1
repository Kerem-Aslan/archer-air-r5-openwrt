# Wi-Fi download load from the PC (via R5-OpenWrt) + perf profile and CPU sampling on the R5.
param([string]$Tag = 'perf', [int]$Seconds = 20, [int]$Streams = 6, [switch]$NoPerf)
$r = 'fe80::R5-LINK-LOCAL%8'
$o = @('-6','-i',"$env:USERPROFILE\.ssh\id_ed25519_r5",'-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=5')
$log = "D:\archer-r5-openwrt\notes\r5-loadtest-$Tag.log"
$wifiIp = (Get-NetIPAddress -InterfaceAlias Wi-Fi -AddressFamily IPv4).IPAddress
Get-Content D:\archer-r5-openwrt\scripts\96-r5-cpusample.sh -Raw | ForEach-Object { $_ -replace "`r","" } | ssh @o "root@$r" 'cat > /tmp/cpus.sh' 2>$null
$perfCmd = if ($NoPerf) { "sh /tmp/cpus.sh $($Seconds+2)" } else { "perf record -a -g -F 499 -o /tmp/perf.data -- sleep $Seconds >/dev/null 2>&1 & sh /tmp/cpus.sh $($Seconds+2); wait" }
$mon = Start-Job { param($o,$r,$c) ssh @o "root@$r" $c 2>$null } -ArgumentList (,$o),$r,$perfCmd
Start-Sleep 2
$jobs = 1..$Streams | ForEach-Object { Start-Job { param($s,$ip) & curl.exe -4 --interface $ip -s -o NUL --max-time $s -w '%{size_download}' 'https://proof.ovh.net/files/10Gb.dat' } -ArgumentList $Seconds,$wifiIp }
$jobs | Wait-Job | Out-Null
$bytes = ($jobs | Receive-Job | ForEach-Object { [double]$_ } | Measure-Object -Sum).Sum
$mbit = [math]::Round($bytes * 8 / $Seconds / 1e6)
$cpu = $mon | Wait-Job | Receive-Job
$out = @("== $Tag streams=$Streams total=$mbit Mbit/s (PC download over R5 Wi-Fi, src $wifiIp)") + $cpu
if (-not $NoPerf) {
  $out += "== perf top symbols (self)"
  $out += ssh @o "root@$r" 'perf report -i /tmp/perf.data --stdio --no-children --sort sym --percent-limit 0.7 2>/dev/null | grep -vE "^#|^$" | grep "%" | head -45; rm -f /tmp/perf.data' 2>$null
}
$out | Set-Content $log
$out
