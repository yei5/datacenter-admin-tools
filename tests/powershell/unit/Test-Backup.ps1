$ErrorActionPreference = 'Stop'
$global:FakeUsbRoot = $null
$global:FakeUsbConfirmed = $true
$global:FakeUsbFreeBytes = [long]1000000000

. (Join-Path $PSScriptRoot '../../../powershell/utils/Validation.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/utils/Formatting.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/utils/Errors.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/os/FileAnalyzer.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/os/Backup.ps1')

function Get-DatacenterNativeUsbVolumes {
    return @(
        [pscustomobject]@{
            VolumeRoot = $global:FakeUsbRoot
            Confirmed = $global:FakeUsbConfirmed
            FreeBytes = $global:FakeUsbFreeBytes
        }
    )
}

. (Join-Path $PSScriptRoot '../../../powershell/modules/Backup.ps1')

$fixture = Join-Path ([IO.Path]::GetTempPath()) ("datacenter-backup-" + [guid]::NewGuid().ToString('N'))
$source = Join-Path $fixture 'source'
$destination = Join-Path $fixture 'destination'
$conflictDestination = Join-Path $fixture 'conflict'
$nestedDestination = Join-Path $source 'nested'
New-Item -ItemType Directory -Path (Join-Path $source 'folder') -Force | Out-Null
New-Item -ItemType Directory -Path $destination -Force | Out-Null
New-Item -ItemType Directory -Path $conflictDestination -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $source 'á,comma.txt'), 'contenido Unicode')
[IO.File]::WriteAllText((Join-Path $source 'same.txt'), 'root copy')
[IO.File]::WriteAllText((Join-Path $source 'folder\same.txt'), 'nested copy')
[IO.File]::WriteAllText((Join-Path $source 'hidden.txt'), 'hidden')
[IO.File]::SetAttributes((Join-Path $source 'hidden.txt'), [IO.FileAttributes]::Hidden)
$global:FakeUsbRoot = [IO.Path]::GetPathRoot($destination)

try {
    $result = Start-DatacenterBackup -Source $source -Destination $destination
    if ($result.Status -ne 'complete' -or $result.CopiedCount -ne 4) {
        throw "Expected a complete four-file backup; got $($result.Status)/$($result.CopiedCount)."
    }

    foreach ($relativePath in @('á,comma.txt', 'same.txt', 'folder\same.txt', 'hidden.txt')) {
        $sourceHash = (Get-FileHash -LiteralPath (Join-Path $source $relativePath) -Algorithm SHA256).Hash
        $destinationHash = (Get-FileHash -LiteralPath (Join-Path $destination $relativePath) -Algorithm SHA256).Hash
        if ($sourceHash -ne $destinationHash) {
            throw "Copied content differs for $relativePath."
        }
    }

    $catalogPath = Join-Path $destination 'catalog.csv'
    if (-not (Test-Path -LiteralPath $catalogPath -PathType Leaf)) {
        throw 'Catalog was not created in the backup root.'
    }
    $catalogBytes = [IO.File]::ReadAllBytes($catalogPath)
    if ($catalogBytes.Length -ge 3 -and $catalogBytes[0] -eq 239 -and $catalogBytes[1] -eq 187 -and $catalogBytes[2] -eq 191) {
        throw 'Catalog unexpectedly contains a UTF-8 BOM.'
    }
    $catalogText = [System.Text.UTF8Encoding]::new($false, $true).GetString($catalogBytes)
    $header = ($catalogText -split "`r`n")[0]
    if ($header -ne 'relative_path,name,last_modified_utc') {
        throw "Unexpected catalog columns: $header"
    }
    if ($catalogText -notmatch 'á,comma\.txt') {
        throw 'Catalog does not preserve non-ASCII UTF-8 text.'
    }
    $catalogEntries = @(Import-Csv -LiteralPath $catalogPath -Encoding UTF8)
    if ($catalogEntries.Count -ne 4) {
        throw "Expected four catalog rows; got $($catalogEntries.Count)."
    }
    foreach ($entry in $catalogEntries) {
        if ($entry.last_modified_utc -notmatch 'Z$') {
            throw 'Catalog timestamp is not expressed in UTC.'
        }
    }

    $specialTime = [DateTime]::SpecifyKind([DateTime]'2026-12-01T12:34:56', [DateTimeKind]::Utc)
    $specialCsv = ConvertTo-DatacenterCatalogCsv -Entries @(
        [pscustomobject]@{ RelativePath = "folder`r`nsub"; Name = 'comma,"quote'; LastModifiedUtc = $specialTime }
    )
    $expectedSpecialRow = '"folder' + "`r`n" + 'sub","comma,""quote",2026-12-01T12:34:56Z'
    if ($specialCsv -notmatch [regex]::Escape($expectedSpecialRow)) {
        throw "CSV did not escape comma, quote, and CRLF according to RFC 4180: $($specialCsv.Replace("`r", '<CR>').Replace("`n", '<LF>'))"
    }
    $roundTrip = @($specialCsv | ConvertFrom-Csv)
    if ($roundTrip.Count -ne 1 -or $roundTrip[0].relative_path -ne "folder`r`nsub" -or $roundTrip[0].name -ne 'comma,"quote') {
        throw 'CSV escaped field values did not round-trip.'
    }

    [IO.File]::WriteAllText((Join-Path $conflictDestination 'same.txt'), 'preserve me')
    $conflictResult = Start-DatacenterBackup -Source $source -Destination $conflictDestination
    if ($conflictResult.Status -ne 'failed' -or
        [IO.File]::ReadAllText((Join-Path $conflictDestination 'same.txt')) -ne 'preserve me' -or
        (Test-Path -LiteralPath (Join-Path $conflictDestination 'á,comma.txt'))) {
        throw 'Conflict did not stop the backup before modifying the destination.'
    }

    New-Item -ItemType Directory -Path $nestedDestination -Force | Out-Null
    $nestedResult = Start-DatacenterBackup -Source $source -Destination $nestedDestination
    if ($nestedResult.Status -ne 'failed' -or
        @(Get-ChildItem -LiteralPath $nestedDestination -Force).Count -ne 0) {
        throw 'Destination inside source was not rejected before copying.'
    }

    $global:FakeUsbFreeBytes = 1
    $spaceResult = Start-DatacenterBackup -Source $source -Destination $conflictDestination
    if ($spaceResult.Status -ne 'failed' -or $spaceResult.CopiedCount -ne 0) {
        throw 'Insufficient space was not rejected before copying.'
    }
    $global:FakeUsbFreeBytes = [long]1000000000

    $scanRoot = Join-Path $fixture 'scan-source'
    $scanDestination = Join-Path $fixture 'scan-destination'
    New-Item -ItemType Directory -Path $scanRoot -Force | Out-Null
    New-Item -ItemType Directory -Path $scanDestination -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $scanRoot 'real') -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $scanRoot 'real\inside.txt'), 'inside')
    New-Item -ItemType Junction -Path (Join-Path $scanRoot 'linked') -Target (Join-Path $scanRoot 'real') | Out-Null
    $global:FakeUsbRoot = [IO.Path]::GetPathRoot($scanDestination)
    $scanResult = Start-DatacenterBackup -Source $scanRoot -Destination $scanDestination
    if ($scanResult.Status -ne 'partial' -or $scanResult.OmittedCount -lt 1 -or
        (Test-Path -LiteralPath (Join-Path $scanDestination 'linked\inside.txt'))) {
        throw 'Reparse points were followed or not reported as omissions.'
    }

    $missingSourceResult = Start-DatacenterBackup -Source (Join-Path $fixture 'missing') -Destination $destination
    if ($missingSourceResult.Status -ne 'failed') {
        throw 'A missing source directory was not rejected.'
    }

    $writeDestination = Join-Path $fixture 'write-failure'
    New-Item -ItemType Directory -Path $writeDestination -Force | Out-Null
    $global:FakeUsbRoot = [IO.Path]::GetPathRoot($writeDestination)
    $originalCopy = (Get-Command Copy-DatacenterFile -CommandType Function).ScriptBlock
    function Copy-DatacenterFile {
        param([string]$SourcePath, [string]$DestinationPath)
        if ($DestinationPath.EndsWith('same.txt', [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Simulated write permission failure.'
        }
        [IO.File]::Copy($SourcePath, $DestinationPath, $false)
    }
    try {
        $writeResult = Start-DatacenterBackup -Source $source -Destination $writeDestination
        if ($writeResult.Status -ne 'partial' -or $writeResult.FailedCount -lt 1 -or $writeResult.CopiedCount -lt 1) {
            throw 'A write failure did not produce an explicit partial result.'
        }
        if (@(Import-Csv -LiteralPath (Join-Path $writeDestination 'catalog.csv') -Encoding UTF8).Count -ne $writeResult.CopiedCount) {
            throw 'Catalog entries do not correspond exactly to successful copies.'
        }
    }
    finally {
        Set-Item -Path Function:\Copy-DatacenterFile -Value $originalCopy
    }

    $failureDestination = Join-Path $fixture 'all-write-failures'
    New-Item -ItemType Directory -Path $failureDestination -Force | Out-Null
    $originalCopy = (Get-Command Copy-DatacenterFile -CommandType Function).ScriptBlock
    function Copy-DatacenterFile {
        param([string]$SourcePath, [string]$DestinationPath)
        throw 'Simulated destination permission failure.'
    }
    try {
        $failureResult = Start-DatacenterBackup -Source $source -Destination $failureDestination
        if ($failureResult.Status -ne 'failed' -or $failureResult.CopiedCount -ne 0) {
            throw 'A backup with no successful file writes was not reported as failed.'
        }
    }
    finally {
        Set-Item -Path Function:\Copy-DatacenterFile -Value $originalCopy
    }

    $catalogFailureDestination = Join-Path $fixture 'catalog-failure'
    New-Item -ItemType Directory -Path $catalogFailureDestination -Force | Out-Null
    $originalCatalogWriter = (Get-Command ConvertTo-DatacenterCatalogCsv -CommandType Function).ScriptBlock
    function ConvertTo-DatacenterCatalogCsv {
        param([object[]]$Entries)
        throw 'Simulated catalog write preparation failure.'
    }
    try {
        $catalogFailureResult = Start-DatacenterBackup -Source $source -Destination $catalogFailureDestination
        if ($catalogFailureResult.Status -eq 'complete' -or
            -not [string]::IsNullOrWhiteSpace($catalogFailureResult.CatalogPath)) {
            throw 'A catalog-generation failure was reported as complete.'
        }
    }
    finally {
        Set-Item -Path Function:\ConvertTo-DatacenterCatalogCsv -Value $originalCatalogWriter
    }
}
finally {
    if (Test-Path -LiteralPath $fixture) {
        Remove-Item -LiteralPath $fixture -Recurse -Force
    }
}

Write-Output 'Backup module fixtures passed.'
