function Get-DatacenterUsers {
    $nativeUsers = @(Get-DatacenterNativeUsers -ErrorAction Stop)
    foreach ($user in $nativeUsers) {
        $timestamp = $null
        if ($user.State -eq 'known' -and $user.LastLogin) {
            $timestamp = Format-DatacenterUtc -Value ([DateTime]$user.LastLogin)
        }

        [pscustomobject]@{
            Name = [string]$user.Name
            LastLoginState = [string]$user.State
            LastLogin = $timestamp
        }
    }
}

function Invoke-DatacenterUsers {
    try {
        $users = @(Get-DatacenterUsers)
    }
    catch {
        Write-DatacenterError "No se pudo consultar la lista de cuentas locales: $($_.Exception.Message)"
        return
    }

    if ($users.Count -eq 0) {
        Write-DatacenterUnavailable 'No se encontraron cuentas locales.'
        return
    }

    Write-Output "Cuenta`tÚltimo inicio de sesión"
    foreach ($user in $users) {
        switch ($user.LastLoginState) {
            'known' { Write-Output "$($user.Name)`t$($user.LastLogin)" }
            'never' { Write-Output "$($user.Name)`tNunca inició sesión" }
            default { Write-Output "$($user.Name)`tNo disponible" }
        }
    }
}
