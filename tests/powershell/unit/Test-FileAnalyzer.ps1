$ErrorActionPreference = 'Stop'
$global:ScanInvocationCount = 0
$global:DirectoryTestResult = $true
$global:FixtureStatus = 'partial'
$global:FixtureEntries = @(
    1..11 | ForEach-Object {
        [pscustomobject]@{
            Name = "file-$_"
            FullPath = "C:\fixture\file-$_"
            RelativePath = "file-$_"
            SizeBytes = [long]$_
        }
    }
)
$global:FixtureEntries += [pscustomobject]@{
    Name = 'large-last'
    FullPath = 'C:\fixture\large-last'
    RelativePath = 'large-last'
    SizeBytes = [long]1000
}

function Get-DatacenterNativeFileScan {
    param([string]$Root)
    $global:ScanInvocationCount++
    $omittedCount = 0
    if ($global:FixtureStatus -eq 'partial') {
        $omittedCount = 1
    }
    [pscustomobject]@{
        Root = $Root
        Entries = $global:FixtureEntries
        Status = $global:FixtureStatus
        OmittedCount = $omittedCount
        ErrorCount = 0
    }
}

. (Join-Path $PSScriptRoot '../../../powershell/utils/Validation.ps1')
function Test-DatacenterDirectory {
    param([string]$Path)
    return $global:DirectoryTestResult
}
. (Join-Path $PSScriptRoot '../../../powershell/modules/FileAnalyzer.ps1')
$result = Get-DatacenterFileScan -Root 'C:\fixture'

if ($global:ScanInvocationCount -ne 1) {
    throw 'The enumerator was not consumed exactly once.'
}
if ($result.Entries.Count -ne 10) {
    throw "Expected ten files; got $($result.Entries.Count)."
}
if ($result.Entries[0].Name -ne 'large-last' -or $result.Entries[0].SizeBytes -ne 1000) {
    throw 'Largest file emitted last was omitted.'
}
if ($result.Entries[1].Name -ne 'file-11' -or $result.Entries[-1].Name -ne 'file-3') {
    throw 'The ten largest files were not selected in descending order.'
}
if (@($result.Entries | Where-Object { $_.Name -in @('file-1', 'file-2') }).Count -ne 0) {
    throw 'Files outside the ten largest were selected.'
}
if ($result.Status -ne 'partial' -or $result.OmittedCount -ne 1) {
    throw 'Partial status and omitted-link count were not preserved.'
}

$global:FixtureEntries = @($global:FixtureEntries | Select-Object -First 5)
$global:FixtureStatus = 'complete'
$smallResult = Get-DatacenterFileScan -Root 'C:\fixture'
if ($smallResult.Entries.Count -ne 5) {
    throw 'A scan with fewer than ten files did not return every file.'
}

$global:FixtureEntries = @()
$global:FixtureStatus = 'empty'
$emptyResult = Get-DatacenterFileScan -Root 'C:\fixture'
if ($emptyResult.Status -ne 'empty' -or $emptyResult.Entries.Count -ne 0) {
    throw 'An empty scan was not distinguished from a failure.'
}

$global:DirectoryTestResult = $false
$invalidResult = Get-DatacenterFileScan -Root 'C:\missing'
if ($invalidResult.Status -ne 'failed') {
    throw 'An invalid scan path was not rejected.'
}
$global:DirectoryTestResult = $true

. (Join-Path $PSScriptRoot '../../../powershell/os/FileAnalyzer.ps1')
$nativeFixture = Join-Path ([IO.Path]::GetTempPath()) ("datacenter-file-scan-" + [guid]::NewGuid().ToString('N'))
$realDirectory = Join-Path $nativeFixture 'real'
$junction = Join-Path $nativeFixture 'junction'
New-Item -ItemType Directory -Path $realDirectory -Force | Out-Null
[IO.File]::WriteAllBytes((Join-Path $realDirectory '.hidden'), (New-Object byte[] 1500))
[IO.File]::WriteAllBytes((Join-Path $realDirectory 'inner.bin'), (New-Object byte[] 9))
try {
    New-Item -ItemType Junction -Path $junction -Target $realDirectory -ErrorAction Stop | Out-Null
    $nativeResult = Get-DatacenterNativeFileScan -Root $nativeFixture
    if (@($nativeResult.Entries | Where-Object Name -eq '.hidden').Count -ne 1) {
        throw 'Native traversal did not include a hidden file.'
    }
    if (@($nativeResult.Entries | Where-Object Name -eq 'inner.bin').Count -ne 1) {
        throw 'Native traversal followed a reparse point and duplicated files.'
    }
    if ($nativeResult.Status -ne 'partial' -or $nativeResult.OmittedCount -ne 1) {
        throw 'Native traversal did not count the omitted reparse point.'
    }
}
finally {
    if (Test-Path -LiteralPath $junction) {
        [IO.Directory]::Delete($junction, $false)
    }
    if (Test-Path -LiteralPath $nativeFixture) {
        Remove-Item -LiteralPath $nativeFixture -Recurse -Force
    }
}

Write-Output 'File analyzer traversal fixtures passed.'
