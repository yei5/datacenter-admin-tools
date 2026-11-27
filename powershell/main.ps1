$ErrorActionPreference = 'Stop'

$script:ApplicationRoot = $PSScriptRoot
$modulePaths = @(
    'utils/Validation.ps1',
    'utils/Formatting.ps1',
    'utils/Errors.ps1',
    'os/Users.ps1',
    'os/Storage.ps1',
    'os/FileAnalyzer.ps1',
    'os/Memory.ps1',
    'os/Backup.ps1',
    'modules/Users.ps1',
    'modules/Storage.ps1',
    'modules/FileAnalyzer.ps1',
    'modules/Memory.ps1',
    'modules/Backup.ps1',
    'menu/Menu.ps1'
)

foreach ($modulePath in $modulePaths) {
    $resolvedPath = Join-Path $script:ApplicationRoot $modulePath
    if (-not (Test-Path -LiteralPath $resolvedPath -PathType Leaf)) {
        throw "No se puede cargar el módulo requerido: $resolvedPath"
    }

    . $resolvedPath
}

if ($MyInvocation.InvocationName -ne '.') {
    Start-DataCenterMenu
}
