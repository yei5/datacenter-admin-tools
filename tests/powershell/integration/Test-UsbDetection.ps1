$ErrorActionPreference = 'Stop'

try {
    $disks = @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop)
}
catch {
    Write-Output "USB gate=BLOCKED; physical disk metadata unavailable: $($_.Exception.Message)"
    return
}

$confirmedVolumes = @()
foreach ($disk in $disks) {
    $usbEvidence = ($disk.PNPDeviceID -match '^(USBSTOR|USB)\\') -or
        ($disk.InterfaceType -eq 'USB') -or
        ($disk.MediaType -match 'Removable')
    if (-not $usbEvidence) {
        continue
    }

    try {
        $partitions = @(Get-CimAssociatedInstance -InputObject $disk -Association Win32_DiskDriveToDiskPartition -ErrorAction Stop)
        foreach ($partition in $partitions) {
            $volumes = @(Get-CimAssociatedInstance -InputObject $partition -Association Win32_LogicalDiskToPartition -ErrorAction Stop)
            foreach ($volume in $volumes) {
                if ($volume.DeviceID) {
                    $confirmedVolumes += $volume.DeviceID
                }
            }
        }
    }
    catch {
        Write-Output "USB candidate relation=unverifiable; $($_.Exception.Message)"
    }
}

if ($confirmedVolumes.Count -gt 0) {
    Write-Output "USB gate=POSITIVE; verified removable device-volume relationships=$($confirmedVolumes.Count)"
    . (Join-Path $PSScriptRoot '../../../powershell/os/Backup.ps1')
    $applicationVolumes = @(Get-DatacenterNativeUsbVolumes -ErrorAction Stop)
    $probeRoots = @($confirmedVolumes | ForEach-Object { ([string]$_).TrimEnd('\') })
    $matchingApplicationVolumes = @(
        $applicationVolumes | Where-Object {
            $probeRoots -contains ([string]$_.VolumeRoot).TrimEnd('\')
        }
    )
    if ($matchingApplicationVolumes.Count -eq 0) {
        throw 'F05 adapter did not expose a USB volume confirmed by the native probe.'
    }
}
else {
    Write-Output 'USB gate=BLOCKED; no dedicated removable USB with a verifiable volume relation is available'
}
