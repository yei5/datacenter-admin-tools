function Get-DatacenterMemory {
    $native = Get-DatacenterNativeMemory -ErrorAction Stop
    $physical = $native.PhysicalAvailableBytes
    $total = $native.SwapTotalBytes
    $used = $native.SwapUsedBytes
    $status = [string]$native.Status
    $percent = $null

    if ($null -ne $physical -and [long]$physical -lt 0) {
        $physical = $null
        $status = 'partial'
    }
    if ($null -ne $total -and [long]$total -lt 0) {
        $total = $null
        $used = $null
        $status = 'partial'
    }
    if ($null -ne $used -and
        ($null -eq $total -or [long]$used -lt 0 -or [long]$used -gt [long]$total)) {
        $used = $null
        $status = 'partial'
    }
    if ($null -ne $total -and [long]$total -eq 0) {
        if ($null -ne $used -and [long]$used -ne 0) {
            $used = $null
            $status = 'partial'
        }
    }
    elseif ($null -ne $total -and $null -ne $used) {
        $percent = [double]$used * 100.0 / [double]$total
        if ($percent -lt 0 -or $percent -gt 100) {
            $percent = $null
            $used = $null
            $status = 'partial'
        }
    }

    if ($null -eq $physical -and ($null -eq $total -or $null -eq $used)) {
        $status = 'unavailable'
    }
    elseif (($null -eq $physical -or $null -eq $total -or $null -eq $used) -and $status -eq 'complete') {
        $status = 'partial'
    }

    [pscustomobject]@{
        PhysicalAvailableBytes = $physical
        SwapTotalBytes = $total
        SwapUsedBytes = $used
        SwapUsedPercent = $percent
        Status = $status
    }
}

function Invoke-DatacenterMemory {
    try {
        $memory = Get-DatacenterMemory
    }
    catch {
        Write-DatacenterError "No se pudo consultar la memoria: $($_.Exception.Message)"
        return
    }

    $physicalText = 'No disponible'
    $usedText = 'No disponible'
    $percentText = 'No aplicable'
    if ($null -ne $memory.PhysicalAvailableBytes) {
        $physicalText = Format-DatacenterBytes -Value ([long]$memory.PhysicalAvailableBytes)
    }
    if ($null -ne $memory.SwapUsedBytes) {
        $usedText = Format-DatacenterBytes -Value ([long]$memory.SwapUsedBytes)
    }
    if ($null -ne $memory.SwapUsedPercent) {
        $percentText = (Format-DatacenterPercent -Value ([double]$memory.SwapUsedPercent)) + '%'
    }

    Write-Output "Memoria física disponible (bytes): $physicalText"
    if ($memory.SwapTotalBytes -eq 0) {
        Write-Output 'Swap: No disponible'
        Write-Output 'Porcentaje de uso: No aplicable'
    }
    else {
        Write-Output "Swap utilizado (bytes): $usedText"
        Write-Output "Porcentaje de uso: $percentText"
    }
    if ($memory.Status -ne 'complete') {
        Write-DatacenterPartial 'Algunos datos de memoria o swap no estuvieron disponibles.'
    }
}
