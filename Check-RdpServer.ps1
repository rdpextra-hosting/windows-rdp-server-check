<#
.SYNOPSIS
    Read-only health check for a Windows RDP server or VPS.

.DESCRIPTION
    Prints CPU, RAM, disk, virtualization support, RDP port, Network Level
    Authentication, firewall rules for RDP and Windows Update status.
    It changes nothing on the server. Run it in PowerShell after you log in.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\Check-RdpServer.ps1
#>

$ErrorActionPreference = 'SilentlyContinue'

function Write-Row($name, $value, $ok = $null) {
    $mark = if ($ok -eq $true) { '[OK]  ' } elseif ($ok -eq $false) { '[WARN]' } else { '      ' }
    '{0} {1,-28} {2}' -f $mark, $name, $value
}

"`n=== System ==="
$os  = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$ramGB  = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$freeGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
Write-Row 'Windows' $os.Caption
Write-Row 'CPU' $cpu.Name
Write-Row 'Cores / threads' ("{0} / {1}" -f $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors)
Write-Row 'RAM total / free (GB)' ("{0} / {1}" -f $ramGB, $freeGB) ($freeGB -ge 1)

"`n=== Disks ==="
Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
    $size = [math]::Round($_.Size / 1GB, 1)
    $free = [math]::Round($_.FreeSpace / 1GB, 1)
    Write-Row ("Drive {0} free / size (GB)" -f $_.DeviceID) ("{0} / {1}" -f $free, $size) ($free -ge 5)
}

"`n=== Virtualization (needed for Android emulators) ==="
$vt = $cpu.VirtualizationFirmwareEnabled
$hv = (Get-CimInstance Win32_ComputerSystem).HypervisorPresent
Write-Row 'Hypervisor detected' $hv
if ($vt) {
    Write-Row 'VT-x / AMD-V exposed' $vt $true
} elseif ($hv) {
    # Windows hides the VT flag whenever a hypervisor runs, so it cannot be read here
    Write-Row 'VT-x / AMD-V exposed' 'unknown (hidden by hypervisor)'
    '       On a VPS: ask your provider if nested virtualization is on. On a physical PC: Hyper-V or Memory Integrity is on.'
} else {
    Write-Row 'VT-x / AMD-V exposed' $vt $false
    '       Turn on VT-x/AMD-V in the BIOS, or ask your provider for nested virtualization.'
}

"`n=== Remote Desktop ==="
$ts  = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$rdp = Get-ItemProperty $ts
$tcp = Get-ItemProperty "$ts\WinStations\RDP-Tcp"
Write-Row 'RDP enabled' ($rdp.fDenyTSConnections -eq 0) ($rdp.fDenyTSConnections -eq 0)
Write-Row 'RDP port' $tcp.PortNumber
Write-Row 'Network Level Auth (NLA)' ($tcp.UserAuthentication -eq 1) ($tcp.UserAuthentication -eq 1)

$rules = Get-NetFirewallRule -DisplayGroup 'Remote Desktop' | Where-Object Enabled -eq 'True'
$open  = $rules | Get-NetFirewallAddressFilter | Where-Object { $_.RemoteAddress -contains 'Any' }
Write-Row 'Firewall RDP rules enabled' (@($rules).Count)
Write-Row 'RDP open to any IP' ([bool]$open) (-not $open)
if ($open) { '       Tip: limit RDP to your own IP in Windows Defender Firewall if you always connect from one place.' }

"`n=== Updates ==="
$wu = Get-Service wuauserv
Write-Row 'Windows Update service' $wu.StartType ($wu.StartType -ne 'Disabled')
$last = Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 1
if ($last.InstalledOn) {
    $days = (New-TimeSpan $last.InstalledOn (Get-Date)).Days
    Write-Row 'Last update installed' ("{0:yyyy-MM-dd} ({1} days ago)" -f $last.InstalledOn, $days) ($days -le 45)
}
"`nDone. Nothing was changed on this server.`n"
