$ErrorActionPreference = 'Stop'

function Get-DatacenterNativeStorage {
    return @(
        [pscustomobject]@{ Identifier = '/dev/sda1'; TotalBytes = 1000; FreeBytes = 600; Status = 'complete' }
        [pscustomobject]@{ Identifier = '/dev/sdb'; TotalBytes = 2000; FreeBytes = $null; Status = 'unavailable' }
        [pscustomobject]@{ Identifier = '/dev/sdc'; TotalBytes = -1; FreeBytes = 0; Status = 'complete' }
    )
}

. (Join-Path $PSScriptRoot '../../../powershell/modules/Storage.ps1')

$results = @(Get-DatacenterStorage)
if ($results.Count -ne 3) {
    throw "Expected three storage results; got $($results.Count)."
}
if ($results[0].TotalBytes -ne 1000 -or $results[0].FreeBytes -ne 600 -or $results[0].Status -ne 'complete') {
    throw 'Mounted volume bytes were not preserved.'
}
if ($results[1].TotalBytes -ne 2000 -or $null -ne $results[1].FreeBytes -or $results[1].Status -ne 'unavailable') {
    throw 'Device without a volume did not retain known capacity.'
}
if ($null -ne $results[2].TotalBytes -or $results[2].Status -ne 'unavailable') {
    throw 'Invalid capacity was not marked unavailable.'
}

Write-Output 'Storage module fixtures passed.'
