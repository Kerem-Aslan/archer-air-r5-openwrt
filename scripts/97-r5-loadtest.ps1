# Download test over Wi-Fi from the PC (parallel streams) while sampling R5 CPU load.
param([int]$Streams = 6, [int]$Seconds = 20, [string]$Tag = 'test')
$r = 'fe80::R5-LINK-LOCAL%8'
$o = @('-6','-i',"$env:USERPROFILE\.ssh\id_ed25519_r5",'-o','BatchMode=yes','-o','StrictHostKeyChecking=no','-o','UserKnownHostsFile=NUL','-o','ConnectTimeout=5')
$log = "D:\archer-r5-openwrt\notes\r5-loadtest-$Tag.log"
Get-Content D:\archer-r5-openwrt\scripts\96-r5-cpusample.sh -Raw | ForEach-Object { $_ -replace "`r","" } | ssh @o "root@$r" 'cat > /tmp/cpus.sh'
$mon = Start-Job { param($o,$r,$n) ssh @o "root@$r" "sh /tmp/cpus.sh $n" 2>$null } -ArgumentList (,$o),$r,($Seconds+4)
Start-Sleep 2
$jobs = 1..$Streams | ForEach-Object {
  Start-Job { param($s) & curl.exe -4 --interface 192.168.1.6 -s -o NUL --max-time $s -w '%{size_download}' 'https://proof.ovh.net/files/10Gb.dat' } -ArgumentList $Seconds
}
$jobs | Wait-Job | Out-Null
$bytes = ($jobs | Receive-Job | ForEach-Object { [double]$_ } | Measure-Object -Sum).Sum
$mbit = [math]::Round($bytes * 8 / $Seconds / 1e6)
$cpu = $mon | Wait-Job | Receive-Job
$out = @("== $Tag  streams=$Streams  total=$mbit Mbit/s (PC download over Wi-Fi)") + $cpu
$out | Set-Content $log
$out


