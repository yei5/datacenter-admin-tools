function Get-DatacenterNativeFileScan {
    param([Parameter(Mandatory = $true)][string]$Root)

    $entries = New-Object 'System.Collections.Generic.List[object]'
    $directories = New-Object 'System.Collections.Generic.List[string]'
    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $omittedCount = 0
    $errorCount = 0

    try {
        $rootItem = Get-Item -LiteralPath $Root -Force -ErrorAction Stop
        if (-not $rootItem.PSIsContainer -or
            ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            return [pscustomobject]@{
                Root = $Root
                Entries = @()
                Directories = @()
                Status = 'failed'
                OmittedCount = 0
                ErrorCount = 1
            }
        }
        $pending.Push($rootItem.FullName)
    }
    catch {
        return [pscustomobject]@{
            Root = $Root
            Entries = @()
            Directories = @()
            Status = 'failed'
            OmittedCount = 0
            ErrorCount = 1
        }
    }

    while ($pending.Count -gt 0) {
        $currentPath = $pending.Pop()
        try {
            $children = @(Get-ChildItem -LiteralPath $currentPath -Force -ErrorAction Stop)
        }
        catch {
            $errorCount++
            continue
        }

        foreach ($child in $children) {
            if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                $omittedCount++
                continue
            }
            if ($child.PSIsContainer) {
                $directories.Add($child.FullName.Substring($rootItem.FullName.TrimEnd('\').Length).TrimStart('\'))
                $pending.Push($child.FullName)
                continue
            }

            try {
                $file = Get-Item -LiteralPath $child.FullName -Force -ErrorAction Stop
                if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    $omittedCount++
                    continue
                }
                $entries.Add([pscustomobject]@{
                    Name = $file.Name
                    FullPath = $file.FullName
                    RelativePath = $file.FullName.Substring($rootItem.FullName.TrimEnd('\').Length).TrimStart('\')
                    SizeBytes = [long]$file.Length
                    LastModifiedUtc = $file.LastWriteTimeUtc
                })
            }
            catch {
                $errorCount++
            }
        }
    }

    $status = 'complete'
    if ($errorCount -gt 0 -or $omittedCount -gt 0) {
        $status = 'partial'
    }
    elseif ($entries.Count -eq 0) {
        $status = 'empty'
    }

    [pscustomobject]@{
        Root = $rootItem.FullName
        Entries = $entries.ToArray()
        Directories = $directories.ToArray()
        Status = $status
        OmittedCount = $omittedCount
        ErrorCount = $errorCount
    }
}
