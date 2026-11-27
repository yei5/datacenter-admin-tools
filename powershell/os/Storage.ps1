function Get-DatacenterNativeStorage {
    $volumes = @(Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction Stop)
    foreach ($volume in $volumes) {
        $totalBytes = $null
        $freeBytes = $null
        $status = 'complete'
        if ($null -ne $volume.Size) {
            $parsed = 0L
            if ([long]::TryParse([string]$volume.Size, [ref]$parsed) -and $parsed -ge 0) {
                $totalBytes = $parsed
            }
        }
        if ($null -ne $volume.FreeSpace) {
            $parsed = 0L
            if ([long]::TryParse([string]$volume.FreeSpace, [ref]$parsed) -and $parsed -ge 0) {
                $freeBytes = $parsed
            }
        }
        if ($null -eq $totalBytes -or $null -eq $freeBytes -or $freeBytes -gt $totalBytes) {
            $status = 'unavailable'
            if ($null -eq $totalBytes -or $freeBytes -gt $totalBytes) {
                $totalBytes = $null
            }
            $freeBytes = $null
        }

        [pscustomobject]@{
            Identifier = [string]$volume.DeviceID
            TotalBytes = $totalBytes
            FreeBytes = $freeBytes
            Status = $status
        }
    }

    $disks = @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop)
    foreach ($disk in $disks) {
        $relatedVolumes = @()
        try {
            $partitions = @(Get-CimAssociatedInstance -InputObject $disk -Association Win32_DiskDriveToDiskPartition -ErrorAction Stop)
            foreach ($partition in $partitions) {
                $relatedVolumes += @(Get-CimAssociatedInstance -InputObject $partition -Association Win32_LogicalDiskToPartition -ErrorAction Stop)
            }
        }
        catch {
            $relatedVolumes = @()
        }
        if ($relatedVolumes.Count -gt 0) {
            continue
        }

        $diskBytes = $null
        $parsedDiskBytes = 0L
        if ($null -ne $disk.Size -and [long]::TryParse([string]$disk.Size, [ref]$parsedDiskBytes) -and $parsedDiskBytes -ge 0) {
            $diskBytes = $parsedDiskBytes
        }
        [pscustomobject]@{
            Identifier = [string]$disk.DeviceID
            TotalBytes = $diskBytes
            FreeBytes = $null
            Status = 'unavailable'
        }
    }
}
