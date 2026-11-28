$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot '../../../powershell/main.ps1')

$script:MenuInputs = @('invalid', '1', '1', '6')
$script:MenuInputIndex = 0
$script:UserActionCount = 0
function Read-Host {
    param([string]$Prompt)
    if ($script:MenuInputIndex -ge $script:MenuInputs.Count) {
        throw 'Menu requested more input than expected.'
    }
    $selection = $script:MenuInputs[$script:MenuInputIndex]
    $script:MenuInputIndex++
    return $selection
}

function Invoke-DatacenterUsers {
    $script:UserActionCount++
    if ($script:UserActionCount -eq 1) {
        throw 'Simulated operation failure.'
    }
    Write-Output 'Simulated operation success.'
}

$originalConsoleError = [Console]::Error
$capturedError = New-Object IO.StringWriter
[Console]::SetError($capturedError)
try {
    $menuOutput = Start-DataCenterMenu | Out-String
}
finally {
    [Console]::SetError($originalConsoleError)
}

foreach ($option in @(
    'Consultar usuarios y último inicio de sesión',
    'Consultar almacenamiento',
    'Buscar los diez archivos más grandes',
    'Consultar memoria y swap',
    'Respaldar un directorio en USB'
)) {
    if ($menuOutput -notmatch [regex]::Escape($option)) {
        throw "Menu omitted a required option: $option"
    }
}
if ($capturedError.ToString() -notmatch 'Seleccione un número entre 1 y 6' -or
    $capturedError.ToString() -notmatch 'Simulated operation failure') {
    throw 'Invalid selection or operation failure was not reported.'
}
if ($menuOutput -notmatch 'Simulated operation success' -or
    $menuOutput -notmatch 'Aplicación finalizada' -or
    $script:UserActionCount -ne 2) {
    throw 'The menu did not return after success/error and exit explicitly.'
}

Write-Output 'PowerShell menu integration fixtures passed.'
