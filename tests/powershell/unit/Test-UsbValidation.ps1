$ErrorActionPreference = 'Stop'
$global:UsbFixtureVolumes = @()

. (Join-Path $PSScriptRoot '../../../powershell/utils/Validation.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/utils/Formatting.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/utils/Errors.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/os/FileAnalyzer.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/os/Backup.ps1')

function Get-DatacenterNativeUsbVolumes {
    return $global:UsbFixtureVolumes
}

. (Join-Path $PSScriptRoot '../../../powershell/modules/Backup.ps1')

$fixture = Join-Path ([IO.Path]::GetTempPath()) ("datacenter-usb-validation-" + [guid]::NewGuid().ToString('N'))
$source = Join-Path $fixture 'source'
$destination = Join-Path $fixture 'destination'
New-Item -ItemType Directory -Path $source -Force | Out-Null
New-Item -ItemType Directory -Path $destination -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $source 'source.txt'), 'source')
[IO.File]::WriteAllText((Join-Path $destination 'existing.txt'), 'preserve')
$before = @(Get-ChildItem -LiteralPath $destination -Force | ForEach-Object { "$($_.Name):$($_.Length)" })

try {
    $global:UsbFixtureVolumes = @()
    $missingResult = Start-DatacenterBackup -Source $source -Destination $destination
    if ($missingResult.Status -ne 'failed' -or
        ($missingResult.Errors -join ' ') -notmatch 'USB|extraíble|elegible') {
        throw 'Missing USB metadata was not rejected with an understandable error.'
    }

    $global:UsbFixtureVolumes = @(
        [pscustomobject]@{ VolumeRoot = [IO.Path]::GetPathRoot($destination); Confirmed = $true; FreeBytes = [long]1000000 },
        [pscustomobject]@{ VolumeRoot = [IO.Path]::GetPathRoot($destination); Confirmed = $true; FreeBytes = [long]1000000 }
    )
    $ambiguousResult = Start-DatacenterBackup -Source $source -Destination $destination
    if ($ambiguousResult.Status -ne 'failed') {
        throw 'Ambiguous USB identity was not rejected.'
    }

    $global:UsbFixtureVolumes = @(
        [pscustomobject]@{ VolumeRoot = [IO.Path]::GetPathRoot($destination); Confirmed = $false; FreeBytes = [long]1000000 }
    )
    $unconfirmedResult = Start-DatacenterBackup -Source $source -Destination $destination
    if ($unconfirmedResult.Status -ne 'failed') {
        throw 'Unconfirmed USB-to-volume association was not rejected.'
    }

    $after = @(Get-ChildItem -LiteralPath $destination -Force | ForEach-Object { "$($_.Name):$($_.Length)" })
    if (($before -join '|') -ne ($after -join '|') -or
        [IO.File]::ReadAllText((Join-Path $destination 'existing.txt')) -ne 'preserve') {
        throw 'Rejected USB metadata created or modified destination files.'
    }
}
finally {
    if (Test-Path -LiteralPath $fixture) {
        Remove-Item -LiteralPath $fixture -Recurse -Force
    }
}

Write-Output 'USB validation rejection fixtures passed.'
