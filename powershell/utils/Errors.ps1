function Write-DatacenterError {
    param([Parameter(Mandatory = $true)][string]$Message)
    [Console]::Error.WriteLine("Error: $Message")
}

function Write-DatacenterUnavailable {
    param([Parameter(Mandatory = $true)][string]$Message)
    Write-Output "No disponible: $Message"
}

function Write-DatacenterPartial {
    param([Parameter(Mandatory = $true)][string]$Message)
    Write-Output "Resultado parcial: $Message"
}
