$ErrorActionPreference = 'Stop'

Write-Output "Probe Windows: $([Environment]::OSVersion.VersionString); PowerShell $($PSVersionTable.PSVersion)"

try {
    $users = @(Get-LocalUser -ErrorAction Stop)
    Write-Output "local_accounts_source=available; count=$($users.Count)"
}
catch {
    Write-Output "local_accounts_source=unavailable; $($_.Exception.Message)"
    $users = @()
}

try {
    $profiles = @(Get-CimInstance -ClassName Win32_NetworkLoginProfile -ErrorAction Stop)
    $matched = 0
    foreach ($user in $users) {
        $acceptedNames = @($user.Name, "$env:COMPUTERNAME\$($user.Name)")
        if ($profiles | Where-Object { $acceptedNames -contains $_.Name }) {
            $matched++
        }
    }
    Write-Output "login_profile_source=available; associated_accounts=$matched; total_accounts=$($users.Count)"
    Write-Output 'Null login values require the implementation to distinguish confirmed never from unavailable.'
}
catch {
    Write-Output "login_profile_source=unavailable; $($_.Exception.Message)"
}

try {
    $physicalDisks = @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop)
    $logicalDisks = @(Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction Stop)
    $partitions = @(Get-CimInstance -ClassName Win32_DiskPartition -ErrorAction Stop)
    Write-Output "physical_disk_source=available; disks=$($physicalDisks.Count); partitions=$($partitions.Count)"
    Write-Output "logical_volume_source=available; volumes=$($logicalDisks.Count)"
    Write-Output 'Storage rows include capacities in bytes when the native provider supplies them.'
}
catch {
    Write-Output "storage_sources=unavailable; $($_.Exception.Message)"
}
