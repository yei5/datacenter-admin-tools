$ErrorActionPreference = 'Stop'

function Get-DatacenterNativeUsers {
    return @(
        [pscustomobject]@{ Name = 'alice'; State = 'known'; LastLogin = [DateTime]::SpecifyKind([DateTime]'1970-01-01T00:00:00', [DateTimeKind]::Utc) }
        [pscustomobject]@{ Name = 'bob'; State = 'never'; LastLogin = $null }
        [pscustomobject]@{ Name = 'carol'; State = 'unavailable'; LastLogin = $null }
        [pscustomobject]@{ Name = 'dave'; State = 'unavailable'; LastLogin = $null }
    )
}

. (Join-Path $PSScriptRoot '../../../powershell/utils/Formatting.ps1')
. (Join-Path $PSScriptRoot '../../../powershell/modules/Users.ps1')

$results = @(Get-DatacenterUsers)
if ($results.Count -ne 4) {
    throw "Expected four user results; got $($results.Count)."
}
if ($results[0].Name -ne 'alice' -or $results[0].LastLogin -ne '1970-01-01T00:00:00Z') {
    throw 'Known login was not normalized to UTC.'
}
if ($results[1].LastLoginState -ne 'never' -or $null -ne $results[1].LastLogin) {
    throw 'Never-login state was not preserved.'
}
if ($results[2].LastLoginState -ne 'unavailable' -or $null -ne $results[2].LastLogin) {
    throw 'Unavailable state was not preserved.'
}
if ($results[3].Name -ne 'dave') {
    throw 'A failed account read suppressed another account.'
}

Write-Output 'Users module fixtures passed.'
