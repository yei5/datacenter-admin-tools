function Get-DatacenterNativeMemory {
    $physicalAvailableBytes = $null
    $swapTotalBytes = $null
    $swapUsedBytes = $null
    $physicalAvailable = $false
    $pagefileAvailable = $false

    try {
        $memoryCounter = Get-CimInstance -ClassName Win32_PerfRawData_PerfOS_Memory -ErrorAction Stop
        $availableBytes = 0L
        if ([long]::TryParse([string]$memoryCounter.AvailableBytes, [ref]$availableBytes) -and $availableBytes -ge 0) {
            $physicalAvailableBytes = $availableBytes
            $physicalAvailable = $true
        }
    }
    catch {
        $physicalAvailable = $false
    }

    try {
        $pageFiles = @(Get-CimInstance -ClassName Win32_PageFileUsage -ErrorAction Stop)
        $totalMegabytes = 0L
        $usedMegabytes = 0L
        $validPageFiles = $true
        foreach ($pageFile in $pageFiles) {
            $allocated = 0L
            $used = 0L
            if (-not [long]::TryParse([string]$pageFile.AllocatedBaseSize, [ref]$allocated) -or
                -not [long]::TryParse([string]$pageFile.CurrentUsage, [ref]$used) -or
                $allocated -lt 0 -or $used -lt 0) {
                $validPageFiles = $false
                break
            }
            $totalMegabytes += $allocated
            $usedMegabytes += $used
        }
        if ($validPageFiles) {
            $swapTotalBytes = $totalMegabytes * 1MB
            $swapUsedBytes = $usedMegabytes * 1MB
            $pagefileAvailable = $true
        }
    }
    catch {
        $pagefileAvailable = $false
    }

    $status = 'unavailable'
    if ($physicalAvailable -and $pagefileAvailable) {
        $status = 'complete'
    }
    elseif ($physicalAvailable -or $pagefileAvailable) {
        $status = 'partial'
    }

    [pscustomobject]@{
        PhysicalAvailableBytes = $physicalAvailableBytes
        SwapTotalBytes = $swapTotalBytes
        SwapUsedBytes = $swapUsedBytes
        Status = $status
    }
}
