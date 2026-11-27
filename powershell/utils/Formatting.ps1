function Format-DatacenterBytes {
    param([Parameter(Mandatory = $true)][long]$Value)

    if ($Value -lt 0) {
        throw 'El valor en bytes no puede ser negativo.'
    }
    return $Value.ToString([Globalization.CultureInfo]::InvariantCulture)
}

function Format-DatacenterPercent {
    param([Parameter(Mandatory = $true)][double]$Value)

    if ($Value -lt 0 -or $Value -gt 100) {
        throw 'El porcentaje debe estar entre 0 y 100.'
    }
    return $Value.ToString('F2', [Globalization.CultureInfo]::InvariantCulture)
}

function Format-DatacenterUtc {
    param([Parameter(Mandatory = $true)][DateTime]$Value)

    return $Value.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", [Globalization.CultureInfo]::InvariantCulture)
}

function Write-DatacenterStatus {
    param(
        [Parameter(Mandatory = $true)][string]$Status,
        [Parameter(Mandatory = $true)][string]$Message
    )

    Write-Output "[$Status] $Message"
}
