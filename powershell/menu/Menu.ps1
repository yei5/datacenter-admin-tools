function Invoke-DatacenterAction {
    param([Parameter(Mandatory = $true)][string]$Name)

    $commandName = "Invoke-Datacenter$Name"
    $command = Get-Command -Name $commandName -CommandType Function -ErrorAction SilentlyContinue
    if ($null -eq $command) {
        Write-DatacenterError "La funcionalidad seleccionada no está disponible."
        return
    }

    try {
        & $commandName
    }
    catch {
        Write-DatacenterError $_.Exception.Message
    }
}

function Start-DataCenterMenu {
    while ($true) {
        Write-Output ''
        Write-Output 'Administración de Data Center'
        Write-Output '1. Consultar usuarios y último inicio de sesión'
        Write-Output '2. Consultar almacenamiento'
        Write-Output '3. Buscar los diez archivos más grandes'
        Write-Output '4. Consultar memoria y swap'
        Write-Output '5. Respaldar un directorio en USB'
        Write-Output '6. Salir'

        $selection = Read-Host 'Seleccione una opción'
        if (-not (Test-DatacenterMenuSelection -Selection $selection)) {
            Write-DatacenterError 'Seleccione un número entre 1 y 6.'
            continue
        }
        if ($selection -eq '6') {
            Write-Output 'Aplicación finalizada.'
            return
        }

        switch ($selection) {
            '1' { Invoke-DatacenterAction -Name 'Users' }
            '2' { Invoke-DatacenterAction -Name 'Storage' }
            '3' { Invoke-DatacenterAction -Name 'FileAnalyzer' }
            '4' { Invoke-DatacenterAction -Name 'Memory' }
            '5' { Invoke-DatacenterAction -Name 'Backup' }
        }
    }
}
