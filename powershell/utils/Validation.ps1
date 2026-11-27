function Test-DatacenterMenuSelection {
    param([AllowNull()][string]$Selection)
    return $Selection -match '^[1-6]$'
}

function Test-DatacenterDirectory {
    param([AllowNull()][string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $false
    }

    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        return $item.PSIsContainer
    }
    catch {
        return $false
    }
}

function Test-DatacenterBackupPaths {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )

    if (-not (Test-DatacenterDirectory -Path $Source)) {
        Write-Error 'El directorio de origen no existe o no es accesible.' -ErrorAction Continue
        return $false
    }
    if (-not (Test-DatacenterDirectory -Path $Destination)) {
        Write-Error 'El destino no existe o no es un directorio accesible.' -ErrorAction Continue
        return $false
    }

    $sourceFull = [IO.Path]::GetFullPath((Get-Item -LiteralPath $Source).FullName).TrimEnd('\')
    $destinationFull = [IO.Path]::GetFullPath((Get-Item -LiteralPath $Destination).FullName).TrimEnd('\')
    $sourcePrefix = $sourceFull + '\'
    if ($destinationFull.Equals($sourceFull, [StringComparison]::OrdinalIgnoreCase) -or
        $destinationFull.StartsWith($sourcePrefix, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Error 'El destino del respaldo no puede estar dentro del origen.' -ErrorAction Continue
        return $false
    }

    return $true
}
