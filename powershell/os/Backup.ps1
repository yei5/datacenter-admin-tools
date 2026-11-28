function Get-DatacenterNativeUsbVolumes {
    $disks = @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop)
    foreach ($disk in $disks) {
        $pnpId = [string]$disk.PNPDeviceID
        $removableMedia = [string]$disk.MediaType -match 'Removable'
        if ([string]$disk.InterfaceType -ne 'USB' -and
            $pnpId -notmatch '^(USBSTOR|USB)\\' -and
            -not $removableMedia) {
            continue
        }

        $partitions = @(Get-CimAssociatedInstance -InputObject $disk -Association Win32_DiskDriveToDiskPartition -ErrorAction Stop)
        foreach ($partition in $partitions) {
            $volumes = @(Get-CimAssociatedInstance -InputObject $partition -Association Win32_LogicalDiskToPartition -ErrorAction Stop)
            foreach ($volume in $volumes) {
                $deviceId = [string]$volume.DeviceID
                if ([string]::IsNullOrWhiteSpace($deviceId)) {
                    continue
                }

                $freeBytes = $null
                $parsedFreeBytes = 0L
                if ($null -ne $volume.FreeSpace -and
                    [long]::TryParse([string]$volume.FreeSpace, [ref]$parsedFreeBytes) -and
                    $parsedFreeBytes -ge 0) {
                    $freeBytes = $parsedFreeBytes
                }

                [pscustomobject]@{
                    VolumeRoot = $deviceId.TrimEnd('\') + '\'
                    Confirmed = $true
                    DeviceId = $pnpId
                    FreeBytes = $freeBytes
                }
            }
        }
    }
}

function Copy-DatacenterFile {
    param(
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][string]$DestinationPath
    )

    [IO.File]::Copy($SourcePath, $DestinationPath, $false)
}

function Get-DatacenterFileHash {
    param([Parameter(Mandatory = $true)][string]$Path)

    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash
}
