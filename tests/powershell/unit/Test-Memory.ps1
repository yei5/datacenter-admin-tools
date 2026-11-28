$ErrorActionPreference = 'Stop'
$global:MemoryFixture = $null

function Get-DatacenterNativeMemory {
    return $global:MemoryFixture
}

. (Join-Path $PSScriptRoot '../../../powershell/utils/Formatting.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/modules/Memory.ps1')

$global:MemoryFixture = [pscustomobject]@{
    PhysicalAvailableBytes = [long]1048576
    SwapTotalBytes = [long]1000
    SwapUsedBytes = [long]250
    Status = 'complete'
}
$known = Get-DatacenterMemory
if ($known.SwapUsedPercent -ne 25.00 -or $known.Status -ne 'complete') {
    throw 'Known memory values or percentage were incorrect.'
}

$global:MemoryFixture = [pscustomobject]@{
    PhysicalAvailableBytes = [long]1048576
    SwapTotalBytes = [long]0
    SwapUsedBytes = [long]0
    Status = 'complete'
}
$withoutSwap = Get-DatacenterMemory
if ($null -ne $withoutSwap.SwapUsedPercent -or $withoutSwap.Status -ne 'complete') {
    throw 'Zero-capacity pagefile was not represented as not applicable.'
}

$global:MemoryFixture = [pscustomobject]@{
    PhysicalAvailableBytes = $null
    SwapTotalBytes = $null
    SwapUsedBytes = $null
    Status = 'unavailable'
}
$unavailable = Get-DatacenterMemory
if ($null -ne $unavailable.PhysicalAvailableBytes -or $unavailable.Status -ne 'unavailable') {
    throw 'Unavailable memory data was replaced with a value.'
}

$global:MemoryFixture = [pscustomobject]@{
    PhysicalAvailableBytes = [long]1048576
    SwapTotalBytes = [long]100
    SwapUsedBytes = [long]150
    Status = 'complete'
}
$inconsistent = Get-DatacenterMemory
if ($null -ne $inconsistent.SwapUsedPercent -or $inconsistent.Status -ne 'partial') {
    throw 'Inconsistent pagefile values were not rejected.'
}

Write-Output 'Memory module fixtures passed.'
