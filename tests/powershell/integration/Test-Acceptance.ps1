$ErrorActionPreference = 'Stop'

$unitRoot = Join-Path $PSScriptRoot '..\unit'
$unitTests = @(
    'Test-Users.ps1',
    'Test-Storage.ps1',
    'Test-FileAnalyzer.ps1',
    'Test-Memory.ps1',
    'Test-Backup.ps1',
    'Test-UsbValidation.ps1'
)
foreach ($testName in $unitTests) {
    & (Join-Path $unitRoot $testName)
}

$probeOutput = & (Join-Path $PSScriptRoot 'Test-UsbDetection.ps1') | Out-String
Write-Output $probeOutput.Trim()
if ($probeOutput -match 'USB gate=POSITIVE') {
    Write-Output 'F05 physical acceptance BLOCKED: a real-device write was not authorized.'
}
else {
    Write-Output 'F05 physical acceptance BLOCKED: no verified USB volume is available to Windows.'
}

Write-Output 'Windows acceptance fixtures passed; physical F05 acceptance remains blocked.'
