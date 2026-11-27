$ErrorActionPreference = 'Stop'

$testRoot = $PSScriptRoot
$testFiles = @(
    Get-ChildItem -LiteralPath (Join-Path $testRoot 'unit') -Filter 'Test-*.ps1' -File -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath (Join-Path $testRoot 'integration') -Filter 'Test-*.ps1' -File -ErrorAction SilentlyContinue
) | Sort-Object FullName

if ($testFiles.Count -eq 0) {
    Write-Error 'No se encontraron pruebas PowerShell.' -ErrorAction Continue
    exit 1
}

$failures = 0
foreach ($testFile in $testFiles) {
    Write-Output "Ejecutando $($testFile.Name)"
    try {
        . $testFile.FullName
    }
    catch {
        $failures++
        [Console]::Error.WriteLine("Error: $($_.Exception.Message)")
    }
}

Write-Output "Pruebas PowerShell ejecutadas: $($testFiles.Count); fallos: $failures"
if ($failures -gt 0) {
    exit 1
}
