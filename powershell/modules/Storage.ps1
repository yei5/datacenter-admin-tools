function Get-DatacenterStorage {
    foreach ($item in @(Get-DatacenterNativeStorage -ErrorAction Stop)) {
        $total = $item.TotalBytes
        $free = $item.FreeBytes
        $status = [string]$item.Status

        if ($null -ne $total -and ([long]$total -lt 0)) {
            $total = $null
            $free = $null
            $status = 'unavailable'
        }
        if ($null -ne $free -and
            ($null -eq $total -or [long]$free -lt 0 -or [long]$free -gt [long]$total)) {
            $free = $null
            $status = 'unavailable'
        }

        [pscustomobject]@{
            Identifier = [string]$item.Identifier
            TotalBytes = $total
            FreeBytes = $free
            Status = $status
        }
    }
}

function Invoke-DatacenterStorage {
    try {
        $items = @(Get-DatacenterStorage)
    }
    catch {
        Write-DatacenterError "No se pudo consultar el almacenamiento: $($_.Exception.Message)"
        return
    }

    if ($items.Count -eq 0) {
        Write-DatacenterUnavailable 'No se encontraron filesystems ni dispositivos.'
        return
    }

    Write-Output "Dispositivo`tTamaño total (bytes)`tEspacio libre (bytes)`tEstado"
    foreach ($item in $items) {
        $totalText = 'No disponible'
        $freeText = 'No disponible'
        if ($null -ne $item.TotalBytes) {
            $totalText = Format-DatacenterBytes -Value ([long]$item.TotalBytes)
        }
        if ($null -ne $item.FreeBytes) {
            $freeText = Format-DatacenterBytes -Value ([long]$item.FreeBytes)
        }
        Write-Output "$($item.Identifier)`t$totalText`t$freeText`t$($item.Status)"
    }
}
