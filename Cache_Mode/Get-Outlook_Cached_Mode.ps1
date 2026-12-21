<#
.SYNOPSIS
    Reports whether Outlook Cached Exchange Mode is on or off for every user profile.

.DESCRIPTION
    Reads the Outlook profile registry data (value 00036601) from each user's hive.
    Hives of users who are not logged on are loaded temporarily from NTUSER.DAT.
    Run from an elevated PowerShell prompt.

.EXAMPLE
    .\Get-Outlook_Cached_Mode.ps1
    .\Get-Outlook_Cached_Mode.ps1 -CsvPath C:\Temp\CachedMode.csv
#>
[CmdletBinding()]
param(
    [string]$CsvPath
)

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { throw "Please run this script as Administrator." }

# Registry key that holds the Exchange account settings in an Outlook profile
$exchangeGuid = '13dbb0c8aa05101a9bb000aa002fc45a'
$officeVersions = '16.0', '15.0', '14.0'

$profiles = Get-CimInstance -ClassName Win32_UserProfile |
    Where-Object { -not $_.Special -and $_.LocalPath -and (Test-Path $_.LocalPath) }

$results = foreach ($p in $profiles) {
    $user    = Split-Path $p.LocalPath -Leaf
    $sid     = $p.SID
    $hiveKey = "Registry::HKEY_USERS\$sid"
    $loaded  = $false
    $tempName = $null

    # If the user isn't logged on, load their hive temporarily
    if (-not (Test-Path $hiveKey)) {
        $ntuser = Join-Path $p.LocalPath 'NTUSER.DAT'
        if (-not (Test-Path -LiteralPath $ntuser)) { continue }
        $tempName = "TempOST_$sid"
        & reg.exe load "HKU\$tempName" $ntuser *> $null
        if ($LASTEXITCODE -ne 0) {
            [PSCustomObject]@{ User=$user; OfficeVersion=''; OutlookProfile=''; CachedMode='Could not load hive'; RawValue=''; RegistryKey='' }
            continue
        }
        $hiveKey = "Registry::HKEY_USERS\$tempName"
        $loaded  = $true
    }

    $found = $false
    $hasProfile = $false
    foreach ($ver in $officeVersions) {
        $profRoot = "$hiveKey\Software\Microsoft\Office\$ver\Outlook\Profiles"
        if (-not (Test-Path $profRoot)) { continue }

        $hasProfile = $true

        foreach ($op in Get-ChildItem $profRoot -ErrorAction SilentlyContinue) {
            # Outlook 2016+/365 stores the Exchange account under a random GUID subkey,
            # so search every subkey of the profile for the 00036601 value.
            $keys = @($op) + @(Get-ChildItem $op.PSPath -Recurse -ErrorAction SilentlyContinue)
            foreach ($k in $keys) {
                $val = (Get-ItemProperty -Path $k.PSPath -Name '00036601' -ErrorAction SilentlyContinue).'00036601'
                if ($null -eq $val -or $val -isnot [byte[]]) { continue }
                if ($k.PSChildName -eq 'GroupsStore') { continue }   # M365 Groups cache, not the mailbox

                $found = $true
                [PSCustomObject]@{
                    User           = $user
                    OfficeVersion  = $ver
                    OutlookProfile = $op.PSChildName
                    CachedMode     = if ($val[0] -band 0x80) { 'ON' } else { 'OFF' }
                    RawValue       = (($val | Select-Object -First 4 | ForEach-Object { $_.ToString('X2') }) -join ' ')
                    RegistryKey    = $k.PSChildName
                }
            }
        }
    }

    if (-not $found) {
        $msg = if ($hasProfile) { 'Outlook profile found, no Exchange cached-mode value' } else { 'No Outlook profile in registry' }
        [PSCustomObject]@{ User=$user; OfficeVersion=''; OutlookProfile=''; CachedMode=$msg; RawValue=''; RegistryKey='' }
    }

    # Unload the temporary hive
    if ($loaded) {
        [gc]::Collect(); [gc]::WaitForPendingFinalizers()
        & reg.exe unload "HKU\$tempName" *> $null
    }
}

$results | Sort-Object User | Format-Table -AutoSize

if ($CsvPath) {
    $results | Sort-Object User | Export-Csv -Path $CsvPath -NoTypeInformation -Encoding UTF8
    Write-Host "Results exported to $CsvPath" -ForegroundColor Green
}
