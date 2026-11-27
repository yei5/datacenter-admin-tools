function Get-DatacenterFileScan {
    param([Parameter(Mandatory = $true)][string]$Root)

    if (-not (Test-DatacenterDirectory -Path $Root)) {
        return [pscustomobject]@{
            Root = $Root
            Entries = @()
            Status = 'failed'
            OmittedCount = 0
            ErrorCount = 1
        }
    }

    $nativeResult = Get-DatacenterNativeFileScan -Root $Root -ErrorAction Stop
    $topEntries = @(
        $nativeResult.Entries |
            Sort-Object -Property @{ Expression = { [long]$_.SizeBytes }; Descending = $true } |
            Select-Object -First 10
    )

    [pscustomobject]@{
        Root = [string]$nativeResult.Root
        Entries = $topEntries
        Status = [string]$nativeResult.Status
        OmittedCount = [int]$nativeResult.OmittedCount
        ErrorCount = [int]$nativeResult.ErrorCount
    }
}

function Invoke-DatacenterFileAnalyzer {
    $root = Read-Host 'Ingrese la ubicación que desea analizar'
    $result = Get-DatacenterFileScan -Root $root
    if ($result.Status -eq 'failed') {
        Write-DatacenterError 'La ubicación no existe o no pudo analizarse.'
        return
    }
    if ($result.Entries.Count -eq 0 -and $result.Status -eq 'empty') {
        Write-DatacenterStatus -Status 'empty' -Message 'No hay archivos para mostrar.'
        return
    }

    if ($result.Entries.Count -gt 0) {
        Write-Output "Tamaño (bytes)`tNombre`tTrayectoria completa"
        foreach ($entry in $result.Entries) {
            $size = Format-DatacenterBytes -Value ([long]$entry.SizeBytes)
            Write-Output "$size`t$($entry.Name)`t$($entry.FullPath)"
        }
    }
    if ($result.Status -eq 'partial') {
        Write-DatacenterPartial "Se omitieron $($result.OmittedCount) enlaces y ocurrieron $($result.ErrorCount) errores de recorrido."
    }
}
