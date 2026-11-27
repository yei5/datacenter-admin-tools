function Get-DatacenterNativeUsers {
    $users = @(Get-LocalUser -ErrorAction Stop)
    $profilesAvailable = $true
    try {
        $profiles = @(Get-CimInstance -ClassName Win32_NetworkLoginProfile -ErrorAction Stop)
    }
    catch {
        $profilesAvailable = $false
        $profiles = @()
    }

    foreach ($user in $users) {
        $escapedName = [regex]::Escape($user.Name)
        $profile = $profiles |
            Where-Object { $_.Name -match "(?i)(^|\\)$escapedName$" } |
            Select-Object -First 1

        if ($null -eq $profile) {
            [pscustomobject]@{
                Name = $user.Name
                State = 'unavailable'
                LastLogin = $null
            }
            continue
        }

        $lastLogin = $null
        if ($profile.LastLogon -is [DateTime]) {
            $lastLogin = $profile.LastLogon
        }
        elseif ($profile.LastLogon) {
            try {
                $lastLogin = [Management.ManagementDateTimeConverter]::ToDateTime([string]$profile.LastLogon)
            }
            catch {
                $lastLogin = $null
            }
        }

        if ($null -eq $lastLogin -or $lastLogin.Year -le 1601) {
            [pscustomobject]@{
                Name = $user.Name
                State = 'never'
                LastLogin = $null
            }
        }
        else {
            [pscustomobject]@{
                Name = $user.Name
                State = 'known'
                LastLogin = $lastLogin
            }
        }
    }
}
