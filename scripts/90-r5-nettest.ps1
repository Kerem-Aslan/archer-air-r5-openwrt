# Archer Air R5 - LAN diagnosis over the Ethernet cable (run as Administrator).
# Temporarily disables Wi-Fi, adds static IPs on "Ethernet", probes OpenWrt (192.168.1.1)
# and stock (192.168.0.1), then removes the IPs and re-enables Wi-Fi. Results -> notes\net-test.log
# Only ping / ARP / IPv6 neighbor discovery / TCP connect probes are sent; nothing is changed on the router.
$ErrorActionPreference = 'Continue'
$log = 'D:\archer-r5-openwrt\notes\net-test.log'
$eth = 'Ethernet'; $wifi = 'Wi-Fi'
function W($s) { $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $s; $line | Tee-Object -FilePath $log -Append }
Remove-Item $log -ErrorAction SilentlyContinue
W "start"
$added = @()
try {
    W "disabling Wi-Fi"; Disable-NetAdapter -Name $wifi -Confirm:$false
    Start-Sleep 3
    $a = Get-NetAdapter -Name $eth; W ("Ethernet status={0} speed={1}" -f $a.Status, $a.LinkSpeed)
    W ("Ethernet IPv4 now: " + ((Get-NetIPAddress -InterfaceAlias $eth -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress -join ','))
    foreach ($ip in '192.168.1.100', '192.168.0.100') {
        New-NetIPAddress -InterfaceAlias $eth -IPAddress $ip -PrefixLength 24 -ErrorAction SilentlyContinue | Out-Null; $added += $ip
    }
    Start-Sleep 4
    foreach ($t in '192.168.1.1', '192.168.0.1') {
        $p = Test-Connection $t -Count 4 -Quiet -TimeoutSeconds 1
        $n = Get-NetNeighbor -InterfaceAlias $eth -IPAddress $t -ErrorAction SilentlyContinue
        W ("ping {0}: {1} | ARP: {2} {3}" -f $t, $p, $n.LinkLayerAddress, $n.State)
        foreach ($port in 22, 23, 80, 443, 20001) {
            $c = New-Object Net.Sockets.TcpClient
            $ok = $c.ConnectAsync($t, $port).Wait(1500) -and $c.Connected; $c.Close()
            if ($ok) { W ("  tcp {0}:{1} OPEN" -f $t, $port) }
        }
    }
    W "IPv6 link-local probe (ff02::1 on Ethernet)"
    $idx = (Get-NetAdapter -Name $eth).ifIndex
    ping -n 3 "ff02::1%$idx" | Out-Null
    Get-NetNeighbor -InterfaceAlias $eth -AddressFamily IPv6 -ErrorAction SilentlyContinue |
        Where-Object { $_.State -in 'Reachable','Stale','Delay','Probe' -and $_.LinkLayerAddress -notmatch '^(00-00-00-00-00-00|33-33)' } |
        ForEach-Object { W ("  v6 neighbor {0} {1} {2}" -f $_.IPAddress, $_.LinkLayerAddress, $_.State) }
    Get-NetIPAddress -InterfaceAlias $eth -AddressFamily IPv6 -ErrorAction SilentlyContinue |
        Where-Object { $_.PrefixOrigin -eq 'RouterAdvertisement' } | ForEach-Object { W ("  IPv6 from router advert: {0}" -f $_.IPAddress) }
    Get-NetNeighbor -InterfaceAlias $eth -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.State -ne 'Unreachable' -and $_.LinkLayerAddress -notmatch '^(00-00-00-00-00-00|FF-FF|01-00-5E)' } |
        ForEach-Object { W ("  v4 neighbor {0} {1} {2}" -f $_.IPAddress, $_.LinkLayerAddress, $_.State) }
}
finally {
    foreach ($ip in $added) { Remove-NetIPAddress -InterfaceAlias $eth -IPAddress $ip -Confirm:$false -ErrorAction SilentlyContinue }
    W "re-enabling Wi-Fi"; Enable-NetAdapter -Name $wifi -Confirm:$false
    W "done"
}
