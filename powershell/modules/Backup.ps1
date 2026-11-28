function ConvertTo-DatacenterCsvField {
    param([AllowNull()][string]$Value)

    if ($null -eq $Value) {
        $Value = ''
    }
    if ($Value.Contains(',') -or $Value.Contains('"') -or $Value.Contains("`r") -or $Value.Contains("`n")) {
        return '"' + $Value.Replace('"', '""') + '"'
    }
    return $Value
}

function ConvertTo-DatacenterCatalogCsv {
    param([Parameter(Mandatory = $true)][object[]]$Entries)

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add('relative_path,name,last_modified_utc')
    foreach ($entry in $Entries) {
        $relativePath = ConvertTo-DatacenterCsvField -Value ([string]$entry.RelativePath)
        $name = ConvertTo-DatacenterCsvField -Value ([string]$entry.Name)
        $modifiedUtc = Format-DatacenterUtc -Value ([DateTime]$entry.LastModifiedUtc)
        $lines.Add("$relativePath,$name,$modifiedUtc")
    }
    return ($lines -join "`r`n") + "`r`n"
}

function New-DatacenterBackupResult {
    param(
        [string]$Status,
        [int]$CopiedCount,
        [int]$FailedCount,
        [int]$OmittedCount,
        [string]$CatalogPath,
        [object[]]$Errors
    )

    [pscustomobject]@{
        Status = $Status
        CopiedCount = $CopiedCount
        FailedCount = $FailedCount
        OmittedCount = $OmittedCount
        CatalogPath = $CatalogPath
        Errors = @($Errors)
    }
}

function Get-DatacenterBackupTargetPath {
    param(
        [Parameter(Mandatory = $true)][string]$Destination,
        [Parameter(Mandatory = $true)][string]$RelativePath
    )

    if ([IO.Path]::IsPathRooted($RelativePath)) {
        throw 'La ruta relativa del respaldo no es válida.'
    }
    $destinationFull = [IO.Path]::GetFullPath($Destination)
    $targetFull = [IO.Path]::GetFullPath([IO.Path]::Combine($destinationFull, $RelativePath))
    $destinationPrefix = $destinationFull + '\'
    if (-not $targetFull.StartsWith($destinationPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'La ruta relativa del respaldo sale del destino seleccionado.'
    }
    return $targetFull
}

function Test-DatacenterBackupDestinationPath {
    param(
        [Parameter(Mandatory = $true)][string]$Destination,
        [Parameter(Mandatory = $true)][string]$VolumeRoot
    )

    $currentPath = [IO.Path]::GetFullPath($Destination)
    $volumeFull = [IO.Path]::GetFullPath($VolumeRoot)
    while ($true) {
        $item = Get-Item -LiteralPath $currentPath -Force -ErrorAction Stop
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            return $false
        }
        if ($item.FullName.TrimEnd('\').Equals($volumeFull.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) {
            return $true
        }
        $parentPath = [IO.Directory]::GetParent($currentPath)
        if ($null -eq $parentPath) {
            return $false
        }
        $currentPath = $parentPath.FullName
    }
}

function Start-DatacenterBackup {
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][string]$Destination
    )

    $errors = New-Object 'System.Collections.Generic.List[string]'
    if (-not (Test-DatacenterDirectory -Path $Source)) {
        $errors.Add('El directorio de origen no existe o no es accesible.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }
    if (-not (Test-DatacenterDirectory -Path $Destination)) {
        $errors.Add('El destino no existe o no es un directorio accesible.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }
    if (-not (Test-DatacenterBackupPaths -Source $Source -Destination $Destination 2>$null)) {
        $errors.Add('El destino del respaldo no puede estar dentro del origen.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }

    $destinationItem = Get-Item -LiteralPath $Destination -Force -ErrorAction Stop
    $destinationFull = [IO.Path]::GetFullPath($destinationItem.FullName)
    $volumeRoot = [IO.Path]::GetPathRoot($destinationFull)
    $matchingVolumes = @(
        Get-DatacenterNativeUsbVolumes -ErrorAction Stop |
            Where-Object {
                [string]$_.VolumeRoot -and
                [string]::Equals(
                    ([IO.Path]::GetFullPath([string]$_.VolumeRoot)).TrimEnd('\'),
                    $volumeRoot.TrimEnd('\'),
                    [StringComparison]::OrdinalIgnoreCase
                )
            }
    )
    if ($matchingVolumes.Count -ne 1 -or -not [bool]$matchingVolumes[0].Confirmed) {
        $errors.Add('No se pudo confirmar una identidad USB/extraíble única para el destino.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }
    if ($null -eq $matchingVolumes[0].FreeBytes -or [long]$matchingVolumes[0].FreeBytes -lt 0) {
        $errors.Add('No se pudo consultar el espacio libre del volumen extraíble.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }
    try {
        if (-not (Test-DatacenterBackupDestinationPath -Destination $destinationFull -VolumeRoot $volumeRoot)) {
            $errors.Add('La ruta de destino atraviesa un punto de reanálisis y no es segura.')
            return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
        }
    }
    catch {
        $errors.Add("No se pudo validar la ruta de destino: $($_.Exception.Message)")
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }

    try {
        $scan = Get-DatacenterNativeFileScan -Root $Source -ErrorAction Stop
    }
    catch {
        $errors.Add("No se pudo recorrer el origen: $($_.Exception.Message)")
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }
    if ($scan.Status -eq 'failed') {
        $errors.Add('No se pudo recorrer el directorio de origen.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount 0 -CatalogPath '' -Errors $errors.ToArray()
    }

    $catalogPath = Join-Path $destinationFull 'catalog.csv'
    $conflicts = New-Object 'System.Collections.Generic.List[string]'
    foreach ($relativeDirectory in @($scan.Directories)) {
        try {
            $directoryTarget = Get-DatacenterBackupTargetPath -Destination $destinationFull -RelativePath ([string]$relativeDirectory)
            if (Test-Path -LiteralPath $directoryTarget -PathType Leaf) {
                $conflicts.Add($directoryTarget)
            }
        }
        catch {
            $errors.Add($_.Exception.Message)
        }
    }
    foreach ($entry in @($scan.Entries)) {
        try {
            $fileTarget = Get-DatacenterBackupTargetPath -Destination $destinationFull -RelativePath ([string]$entry.RelativePath)
            if (Test-Path -LiteralPath $fileTarget) {
                $conflicts.Add($fileTarget)
            }
            if ([string]::Equals($fileTarget, $catalogPath, [StringComparison]::OrdinalIgnoreCase)) {
                $conflicts.Add($catalogPath)
            }
        }
        catch {
            $errors.Add($_.Exception.Message)
        }
    }
    if (Test-Path -LiteralPath $catalogPath) {
        $conflicts.Add($catalogPath)
    }
    if ($errors.Count -gt 0) {
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount ([int]$scan.OmittedCount) -CatalogPath '' -Errors $errors.ToArray()
    }
    if ($conflicts.Count -gt 0) {
        $errors.Add('Se detectaron archivos existentes que entrarían en conflicto; no se inició la copia.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount ([int]$scan.OmittedCount) -CatalogPath '' -Errors $errors.ToArray()
    }

    $requiredBytes = [decimal]0
    foreach ($entry in @($scan.Entries)) {
        if ([long]$entry.SizeBytes -lt 0) {
            $errors.Add("El tamaño del archivo no es válido: $($entry.RelativePath)")
            return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount ([int]$scan.OmittedCount) -CatalogPath '' -Errors $errors.ToArray()
        }
        $requiredBytes += [decimal][long]$entry.SizeBytes
    }
    if ($requiredBytes -gt [decimal][long]$matchingVolumes[0].FreeBytes) {
        $errors.Add('El volumen extraíble no tiene espacio libre suficiente para el respaldo.')
        return New-DatacenterBackupResult -Status 'failed' -CopiedCount 0 -FailedCount 0 -OmittedCount ([int]$scan.OmittedCount) -CatalogPath '' -Errors $errors.ToArray()
    }

    $failedCount = 0
    foreach ($relativeDirectory in @($scan.Directories | Sort-Object { ([string]$_).Length })) {
        try {
            $directoryTarget = Get-DatacenterBackupTargetPath -Destination $destinationFull -RelativePath ([string]$relativeDirectory)
            [IO.Directory]::CreateDirectory($directoryTarget) | Out-Null
        }
        catch {
            $failedCount++
            $errors.Add("No se pudo crear el directorio $relativeDirectory : $($_.Exception.Message)")
        }
    }

    $successfulEntries = New-Object 'System.Collections.Generic.List[object]'
    foreach ($entry in @($scan.Entries)) {
        try {
            $sourcePath = [string]$entry.FullPath
            $targetPath = Get-DatacenterBackupTargetPath -Destination $destinationFull -RelativePath ([string]$entry.RelativePath)
            $targetParent = [IO.Path]::GetDirectoryName($targetPath)
            if (-not (Test-Path -LiteralPath $targetParent -PathType Container)) {
                [IO.Directory]::CreateDirectory($targetParent) | Out-Null
            }
            Copy-DatacenterFile -SourcePath $sourcePath -DestinationPath $targetPath -ErrorAction Stop
            $sourceHash = Get-DatacenterFileHash -Path $sourcePath -ErrorAction Stop
            $targetHash = Get-DatacenterFileHash -Path $targetPath -ErrorAction Stop
            if (-not [string]::Equals($sourceHash, $targetHash, [StringComparison]::OrdinalIgnoreCase)) {
                throw 'La verificación SHA-256 no coincide con el origen.'
            }
            $successfulEntries.Add([pscustomobject]@{
                RelativePath = [string]$entry.RelativePath
                Name = [string]$entry.Name
                LastModifiedUtc = [DateTime]$entry.LastModifiedUtc
            })
        }
        catch {
            $failedCount++
            $errors.Add("No se pudo copiar o verificar $($entry.RelativePath): $($_.Exception.Message)")
        }
    }

    $catalogCreated = $false
    $temporaryCatalog = Join-Path $destinationFull ('.catalog.csv.' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        $catalogText = ConvertTo-DatacenterCatalogCsv -Entries $successfulEntries.ToArray()
        $encoding = [System.Text.UTF8Encoding]::new($false)
        $catalogBytes = $encoding.GetBytes($catalogText)
        $stream = [System.IO.FileStream]::new(
            $temporaryCatalog,
            [IO.FileMode]::CreateNew,
            [IO.FileAccess]::Write,
            [IO.FileShare]::None
        )
        try {
            $stream.Write($catalogBytes, 0, $catalogBytes.Length)
            $stream.Flush($true)
        }
        finally {
            $stream.Dispose()
        }
        [IO.File]::Move($temporaryCatalog, $catalogPath)
        $catalogCreated = $true
    }
    catch {
        $errors.Add("No se pudo generar el catálogo CSV: $($_.Exception.Message)")
    }
    finally {
        if (Test-Path -LiteralPath $temporaryCatalog -PathType Leaf) {
            Remove-Item -LiteralPath $temporaryCatalog -Force -ErrorAction SilentlyContinue
        }
    }

    $omittedCount = [int]$scan.OmittedCount
    $failedCount += [int]$scan.ErrorCount
    if ([int]$scan.ErrorCount -gt 0) {
        $errors.Add("No se pudieron leer $($scan.ErrorCount) elementos del origen.")
    }
    if (-not $catalogCreated) {
        $failedCount++
    }
    $status = 'complete'
    if ($failedCount -gt 0 -or $omittedCount -gt 0) {
        $status = 'partial'
        if ($successfulEntries.Count -eq 0 -and $failedCount -gt 0) {
            $status = 'failed'
        }
    }
    New-DatacenterBackupResult -Status $status `
        -CopiedCount $successfulEntries.Count `
        -FailedCount $failedCount `
        -OmittedCount $omittedCount `
        -CatalogPath $(if ($catalogCreated) { $catalogPath } else { '' }) `
        -Errors $errors.ToArray()
}

function Invoke-DatacenterBackup {
    $source = Read-Host 'Ingrese el directorio de origen'
    $destination = Read-Host 'Ingrese el directorio de destino en la memoria USB'
    $result = Start-DatacenterBackup -Source $source -Destination $destination

    Write-Output "Estado del respaldo: $($result.Status)"
    Write-Output "Archivos copiados: $($result.CopiedCount)"
    Write-Output "Archivos fallidos: $($result.FailedCount)"
    Write-Output "Enlaces omitidos: $($result.OmittedCount)"
    if (-not [string]::IsNullOrWhiteSpace($result.CatalogPath)) {
        Write-Output "Catálogo: $($result.CatalogPath)"
    }
    foreach ($message in $result.Errors) {
        Write-DatacenterError -Message $message
    }
}
